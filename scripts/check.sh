#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail
cd "$(dirname "$0")/.."
TOOLS="${DEVKIT_TOOLS:-$PWD/.tools}"
mkdir -p build
python3 scripts/audit.py
"$TOOLS/luau-analyze" src/Shared/Core/*.luau src/Shared/Config.luau tests/luau/run.luau
"$TOOLS/luau" tests/luau/run.luau
while IFS= read -r -d '' file; do
    "$TOOLS/luau-compile" "$file" >/dev/null
done < <(find src tests -type f -name '*.luau' -print0)
"$TOOLS/rojo" sourcemap default.project.json -o build/sourcemap.json
"$TOOLS/luau-lsp" analyze --platform roblox --sourcemap build/sourcemap.json --definitions "@roblox=$TOOLS/globalTypes.d.luau" src
"$TOOLS/rojo" sourcemap studio-tests.project.json -o build/studio-sourcemap.json
"$TOOLS/luau-lsp" analyze --platform roblox --sourcemap build/studio-sourcemap.json --definitions "@roblox=$TOOLS/globalTypes.d.luau" src/Server/Services src/Shared tests/studio
"$TOOLS/rojo" build default.project.json -o build/Roblox-DevKit-Demo.rbxl
"$TOOLS/rojo" build studio-tests.project.json -o build/Roblox-DevKit-Studio-Smoke.rbxl
echo "All CLI checks passed. Roblox Studio runtime smoke test remains manual."
