#!/usr/bin/env bash
# Fails if a layer imports a module it must not depend on.
# Package.swift already enforces this when each target is built on its own, but building the
# app scheme can hide a forbidden import (see README). This grep needs no macOS runner, so it
# fails fast before any macOS minutes are spent.
set -euo pipefail

sources="$(cd "$(dirname "$0")/../../Packages/Sources" && pwd)"
status=0

# check_layer <layer> <forbidden modules as an extended regex alternation>
check_layer() {
    local layer="$1" forbidden="$2" matches
    # Matches `import X`, `@testable import X` and kind forms such as `import struct X.Y`.
    matches="$(grep -rnE "^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]+((struct|class|enum|protocol|typealias|func|let|var)[[:space:]]+)?(${forbidden})([.[:space:]]|$)" \
        "$sources/$layer" --include='*.swift' || true)"
    if [[ -n "$matches" ]]; then
        echo "error: $layer imports a forbidden module (${forbidden}):"
        echo "$matches"
        status=1
    fi
}

check_layer Domain 'Data|Presentation|DesignSystem|SwiftUI|UIKit'
check_layer Data 'Presentation|DesignSystem|SwiftUI|UIKit'
check_layer DesignSystem 'Domain|Data|Presentation'
check_layer Presentation 'Data'

if [[ $status -eq 0 ]]; then
    echo "Layer imports OK"
fi
exit $status
