# GitHubSearch

App de iOS para buscar repositorios en GitHub. Escribes en el buscador, sale la lista de resultados y al tocar uno ves su detalle.

## API

He usado la Search API de GitHub, en concreto `GET https://api.github.com/search/repositories?q=…`, sin autenticar.

La elegí porque no necesita registro ni API key, la documentación es buena y es una API que conozco. Además tiene un rate limit bastante bajo en modo anónimo (10 búsquedas por minuto), así que el cache y la cancelación tienen sentido de verdad y no están puestos por ponerlos.

## Cómo ejecutarla

Necesitas Xcode 27. La app es para iOS 18 o superior.

Abre `GitHubSearch.xcworkspace` (el workspace, no el `.xcodeproj`), elige el esquema `GitHubSearch` y un simulador, y dale a Run. Con `Cmd+U` se lanza el test plan con todos los tests.

Desde terminal:

```bash
xcodebuild test \
  -workspace GitHubSearch.xcworkspace \
  -scheme GitHubSearch \
  -testPlan GitHubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

Ojo: `swift test` no funciona. El paquete solo declara iOS, y SwiftPM desde terminal intenta compilarlo para macOS.

## Estructura

El código está dividido en un paquete SPM local (`Packages/`) con un target por capa, y la app solo hace de punto de entrada:

- **Domain**: el modelo `Repository`, el protocolo `RepositorySearching`, los errores (`RepositorySearchError`) y `SearchRepositoriesUseCase`. No depende de nada.
- **Data**: la llamada a GitHub con `URLSession`, los DTOs y el cache. Depende de Domain.
- **DesignSystem**: tokens de espaciado y tipografía y tres componentes (fila de repositorio, cargando y error). No depende de nada ni tiene textos propios.
- **Presentation**: el ViewModel y las vistas SwiftUI. Depende de Domain y DesignSystem, pero no de Data.

Que cada capa sea un target hace que las dependencias las controle `Package.swift`: si Presentation intenta importar Data, no compila (al menos con su propio esquema).

`CompositionRoot`, en la app, es el único sitio que conoce todas las capas y monta la cadena: `GitHubRepositorySearch` → `CachedRepositorySearch` → `SearchRepositoriesUseCase` → `SearchViewModel`. El ViewModel se guarda en un `@State` de la `App` para crearlo una vez y que el cache dure toda la sesión.

Todo está en Swift 6 con concurrencia estricta.

## CI

GitHub Actions (`.github/workflows/ci.yml`) se lanza en cada push y pull request, salvo si solo cambian archivos Markdown. Un push nuevo a la misma rama cancela la ejecución anterior.

Está repartido según las necesidades de cada comprobación, porque los minutos de macOS son los caros:

- **Linux, sin macOS**: un script (`scripts/ci/check-layer-imports.sh`) que falla si una capa importa un módulo que no le toca, que el String Catalog es JSON válido y tiene todas las claves traducidas al español (`scripts/ci/check-string-catalog.sh`), y `actionlint` sobre el workflow. Tarda segundos y, si falla, el job de macOS ni arranca.
- **macOS sin simulador**: compila el esquema `Presentation` solo, con destino genérico. Es lo que detecta de verdad un `import Data` en Presentation: con el esquema de la app compilaría, porque la app enlaza Data.
- **macOS con simulador**: `build-for-testing` y `test-without-building` del test plan, en un iPhone del runtime más reciente que tenga la imagen. (lo elige `scripts/ci/pick-simulator.sh`).

Los pasos de macOS van en un solo job: separarlos repetiría el checkout y la compilación, y cada job se factura por separado. Compilar en Linux no es posible: el paquete es solo para iOS.

Los UI tests son la excepción y van en un job aparte. Arrancan la app en el simulador y son lo más lento, así que solo se lanzan en pull requests, en los push a `main` y a mano; en un push a otra rama el CI termina en los tests unitarios. El job solo empieza si los unitarios pasan, y si un UI test falla de forma intermitente se puede relanzar solo ese job. El precio es repetir el checkout y la compilación.

## Decisiones

### iOS 18 como mínimo

El deployment target es iOS 18 por un motivo concreto: poder usar `Mutex`, del framework `Synchronization`. De momento solo lo uso en los tests, pero ahí se usa bastante. Los mocks y stubs (y también el `URLProtocol` stub y el reloj de los tests) tienen que ser `Sendable`, porque los llaman tareas distintas a la vez, y además tienen que guardar estado: las queries recibidas, las respuestas programadas, el número de peticiones…

Con `Mutex` eso es muy sencillo: el estado vive dentro del lock, solo se puede tocar desde `withLock` y el compilador acepta el tipo como `Sendable` sin tener que recurrir a `@unchecked Sendable`. Las alternativas que hay antes de iOS 18 son peores:

- `OSAllocatedUnfairLock` (iOS 16) funciona, pero obliga a que el estado sea `Sendable` o a usar las variantes `Unchecked`, y la API es más incómoda.
- Una cola serie de GCD, o un `NSLock` dentro de una clase, implica marcarla como `@unchecked Sendable`. Es decir, le dices al compilador "fíate de mí" y pierdes justo la comprobación que quieres tener con Swift 6.

Si no fuera por esto, habría puesto iOS 17 como mínimo, que es lo que realmente necesita el resto de la app. iOS 17 es la versión que trae el framework `Observation`, y con él el ViewModel es `@Observable` en vez de un `ObservableObject` con `@Published`. Ese modelo depende de Combine y hoy en día está bastante superado: con `@Observable` la vista solo se actualiza cuando cambian las propiedades que lee y no hacen falta `@StateObject` ni `@ObservedObject`.

### Red

No hay una capa de red genérica: no hay un cliente HTTP con endpoints, ni interceptores, ni nada parecido. `GitHubRepositorySearch` monta la petición, la lanza con `URLSession` y traduce la respuesta con `GitHubResponseMapper`, y ya está. Para una sola llamada me parecía que una capa así añadía más código del que resolvía.

Soy consciente de que en una app real esto no se sostiene. En cuanto hubiera más endpoints, autenticación o reintentos, lo lógico sería sacar un cliente común que se encargue de construir las peticiones, las cabeceras, el token y el mapeo de errores HTTP, y que cada repositorio solo describa su endpoint. Aquí he preferido mantenerlo simple a propósito. Aun así, la sesión, la URL base y el reloj se inyectan, así que el código se puede probar igual y extraer ese cliente más adelante no obligaría a tocar Domain ni Presentation.

### Cache

Está en Data, como un decorador: `CachedRepositorySearch` implementa `RepositorySearching`, envuelve al repositorio remoto y nadie más sabe que existe. Si hay una entrada válida para la query la devuelve sin tocar la red; si no, llama al remoto y guarda lo que vuelve.

- Es en memoria y el tiempo de vida es de 3 minutos aunque se podría configurar.
- La clave es la query. La normalización (quitar espacios y pasar a minúsculas) se hace una sola vez, en el caso de uso de Domain, así que `"Swift "` y `"swift"` acaban en la misma entrada.
- El almacenamiento es un `actor` (`SearchCache`). Sus métodos no tienen ningún `await` dentro, así que no hay problemas de reentrada. La llamada a la red se hace fuera del actor, para no bloquear el cache mientras esperamos a GitHub.
- Los errores no se cachean, solo los resultados buenos.
- Las entradas caducadas se borran cuando alguien las consulta. No hay límite de tamaño; para esta app no hace falta.
- Si llegan dos peticiones a la vez para la misma query, las dos van a la red. Agruparlas en una sola `Task` complica la cancelación (si uno de los dos cancela, afecta al otro) y en la práctica casi no pasa porque el ViewModel ya cancela la búsqueda anterior.
- El reloj se inyecta, así que los tests de expiración no tienen que esperar.

### Cancelación

La lleva el `SearchViewModel`, que es `@MainActor` y es dueño de la `Task` de búsqueda:

1. Cada vez que cambia el texto, cancela la `Task` anterior y crea una nueva.
2. La nueva espera 300 ms de debounce. Si mientras tanto llega otra letra, se cancela ahí mismo y no llega a hacer ninguna petición.
3. Cuando el caso de uso responde, se comprueba `Task.isCancelled` antes de tocar el estado.

El tercer paso es el importante para no ver resultados viejos. Cancelar la `Task` no garantiza que deje de devolver un valor: un acierto de cache, por ejemplo, responde aunque la tarea esté cancelada. Por eso no me fío solo de la cancelación y descarto cualquier resultado que llegue después de cancelar. Los `URLError.cancelled` se traducen a `.cancelled` y el ViewModel los ignora, porque no son un error para el usuario.

### Errores

El protocolo de Domain usa typed throws (`throws(RepositorySearchError)`), así que cada capa tiene que traducir sus errores y el ViewModel sabe exactamente qué le puede llegar: `rateLimited`, `invalidQuery`, `network`, `cancelled` o `unknown`.

Con el rate limit, GitHub responde con 429 o con 403, y el 403 también puede ser otra cosa. Solo lo trato como rate limit si `X-RateLimit-Remaining` es 0 o viene `Retry-After`. Otra cosa que me encontré: el `+` de la query hay que codificarlo a mano, porque `URLComponents` lo deja tal cual y GitHub lo lee como un espacio (`c++` acababa buscando `c`).

El ViewModel expone estados y errores, nunca textos. Los textos salen del String Catalog de Presentation, en inglés por ahora.

### Detalle

La pantalla de detalle usa los datos que ya vienen en la búsqueda (nombre, owner, descripción, estrellas, forks, issues abiertas, lenguaje, fecha de actualización y enlace a GitHub), así que no hace ninguna petición.

### Accesibilidad

Lo básico, sin ampliar el alcance:

- **Dynamic Type**: el DesignSystem usa los estilos de texto del sistema, así que todo escala con el tamaño de letra.
- **VoiceOver**: cada fila de la lista se lee como un solo elemento. Las estrellas se ven en notación compacta ("68K"), pero VoiceOver lee el número completo con su unidad ("68400 stars", con plural en el String Catalog). El icono del lenguaje no se lee y el nombre del repositorio en el detalle es una cabecera, para saltar a él con el rotor.
- **Identificadores**: las vistas tienen identificadores de accesibilidad fijos y sin traducir (`AccessibilityID`, en Presentation) para los UI tests. El texto visible cambia con el idioma; el identificador no.

Como DesignSystem no tiene textos propios, la etiqueta de las estrellas le llega ya localizada desde Presentation, igual que el resto de textos de sus componentes. La única excepción es el identificador del botón de reintentar de `ErrorView`: el botón es del componente y un identificador no es un texto que se traduzca.

### Otras cosas que he dejado simples

Hay algunas partes más que en una app de producción haría de otra forma, pero aquí no compensaban:

- **Sin paginación.** Solo se muestran los 30 primeros resultados. Paginar no es difícil, pero afecta a varias cosas a la vez: la clave del cache tendría que incluir la página, habría que evitar pedir la misma página dos veces y decidir qué se cancela cuando cambia la query. Prefería tener bien resuelto el caso de una sola página.
- **Inyección de dependencias a mano.** No hay contenedor ni librería de DI. `CompositionRoot` crea las cuatro piezas y las conecta por el `init`. Con un grafo tan pequeño un contenedor solo esconde lo que pasa, y si la app creciera se puede introducir sin cambiar las capas, porque todas reciben sus dependencias desde fuera.
- **Navegación directa.** `NavigationStack` con `navigationDestination(for:)` y nada más, sin coordinator ni router. Con dos pantallas no hay flujo que coordinar.
- **Rate limit básico.** Si GitHub corta, se muestra un error con la hora a la que se puede volver a probar y un botón de reintentar. No llevo la cuenta de la cuota restante ni reanudo la búsqueda sola cuando se libera. Para eso tendría más sentido añadir antes el token opcional, que sube bastante el límite.
- **Sin logs ni métricas.** En producción querría saber al menos cuántas veces salta el rate limit y cuántas búsquedas se sirven desde el cache, pero aquí sería ruido.

## Tests

Uso Swift Testing.

- **Domain**: el caso de uso con un repositorio mockeado. Normalización, query vacía (no llega a llamar al repositorio), resultados y propagación de errores.
- **Data**: el cache por separado y a través del decorador: acierto sin llamar al remoto, expiración y vuelta a la red, la misma query usa la misma entrada y los errores no se guardan. También hay un test con una `URLSession` real y un `URLProtocol` stub que cuenta las peticiones HTTP, para comprobar que un acierto de cache no hace ninguna. Aparte, el mapeo de respuestas y errores se prueba con fixtures capturados de la API real (incluido uno de rate limit).
- **Presentation**: el ViewModel. El caso principal es una búsqueda lenta seguida de una rápida, comprobando que solo se ve la segunda aunque la primera termine después. También el debounce, borrar la query, vacío, error y reintento.

DesignSystem no tiene tests: no tiene lógica, y probar vistas sin una librería externa no aporta mucho.

## Qué mejoraría

- CI con GitHub Actions que pase los tests y compile Presentation por separado, para pillar un `import Data` que no debería estar.
- Traducción al español y repasar la accesibilidad.
- Un UI test del flujo búsqueda → detalle con un repositorio mock.
- Paginación.
- Token personal opcional (guardado en el Keychain) para subir el límite de peticiones, y avisar al usuario cuando le queda poca cuota.
- Cache en disco, o un límite de tamaño para el de memoria.
