#!/usr/bin/env bash
# Fails if the String Catalog is not valid JSON or if any key lacks a finished translation.
# Xcode only warns about missing translations, and at runtime a missing one silently falls back
# to English, so nothing else would catch it.
# Usage: check-string-catalog.sh [language...]   (default: es)
set -euo pipefail

catalog="$(cd "$(dirname "$0")/../.." && pwd)/Packages/Sources/Presentation/Resources/Localizable.xcstrings"
languages=("${@:-es}")

# jq exits non-zero on invalid JSON, which `set -e` turns into a failure.
jq empty "$catalog"

status=0
for language in "${languages[@]}"; do
    # A key passes when it has a localization for the language and every string unit inside it
    # (one, or one per plural/device variation) is "translated". Keys marked
    # `shouldTranslate: false` are skipped. `..` walks the variations at any depth.
    problems="$(jq -r --arg lang "$language" '
        .strings
        | to_entries[]
        | select(.value.shouldTranslate != false)
        | .key as $key
        | .value.localizations[$lang] as $localization
        | if $localization == null then
            "missing: \($key)"
          else
            [$localization | .. | objects | select(has("stringUnit")) | .stringUnit.state]
            | if length == 0 or any(. != "translated") then "not translated: \($key)" else empty end
          end
    ' "$catalog")"

    if [[ -n "$problems" ]]; then
        echo "error: String Catalog is incomplete for \"$language\":"
        echo "$problems"
        status=1
    fi
done

if [[ $status -eq 0 ]]; then
    echo "String Catalog OK (${languages[*]})"
fi
exit $status
