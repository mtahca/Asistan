#!/bin/bash
# Launch only the AppKit views with an isolated notes folder, without starting the agent.
set -euo pipefail
cd "$(dirname "$0")/.."
work="$(mktemp -d "${TMPDIR:-/tmp}/asistan-ui.XXXXXXXX")"
mkdir "$work/Preview"
sed '/^\/\/ Beta.s preferences/,$d' app/main.swift > "$work/main.swift"
if grep -q 'app.run()' "$work/main.swift"; then
    echo "Uygulama giriş noktası değişmiş. Test durduruldu." >&2
    exit 1
fi
cat tests/WindowChecks.swift >> "$work/main.swift"
sources=()
for file in app/*.swift; do
    if [[ "$file" != app/main.swift ]]; then sources+=("$file"); fi
done
swiftc -module-cache-path "${TMPDIR:-/tmp}/asistan-test-build/cache" "${sources[@]}" "$work/main.swift" -o "$work/ui-check"
cd "$work"
./ui-check
echo "Örnek ekranlar: $work/Preview"
