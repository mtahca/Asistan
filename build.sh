#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
BUILD_CACHE="${ASISTAN_BUILD_CACHE:-${TMPDIR:-/tmp}/asistan-swift-cache}"
mkdir -p "$BUILD_CACHE"
export CLANG_MODULE_CACHE_PATH="$BUILD_CACHE"
export SWIFT_MODULECACHE_PATH="$BUILD_CACHE"
APP="${ASISTAN_BUILD_OUTPUT:-Asistan.app}"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -module-cache-path "$BUILD_CACHE" -o "$APP/Contents/MacOS/Asistan" app/*.swift
# Apple dictation helper for the agent (Speech framework, macOS 26+; older systems get a clear error).
swiftc -O -parse-as-library -module-cache-path "$BUILD_CACHE" -o "$APP/Contents/MacOS/asistan-speech" helper/SpeechHelper.swift
cp app/Info.plist "$APP/Contents/Info.plist"
iconutil -c icns app/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
cp samples/*.m4a "$APP/Contents/Resources/"
cp agent.py llm.py live.py speech.py gemini_live.py local_models.py setup.sh requirements.txt requirements.lock requirements-online.lock "$APP/Contents/Resources/"
# Sanal ses sürücüsü (Asistan Sanal Çıkış / Asistan Sanal Mikrofon); Ses ayarlarından kurulur.
ASISTAN_DRIVER_WORK="$BUILD_CACHE/driver" bash audio/build_driver.sh "$APP/Contents/Resources"
rm -rf "$APP/Contents/Resources/vendor"
cp -R vendor "$APP/Contents/Resources/vendor"
if [ -n "${ASISTAN_SIGN_IDENTITY:-}" ]; then
  # Dağıtım imzası (paketle.sh Developer ID bulursa bunu ayarlar): hardened runtime ve izin dosyası ile.
  bash sign_app.sh "$APP" "$ASISTAN_SIGN_IDENTITY"
  echo "Asistan derlendi: $(cd "$(dirname "$APP")" && pwd)/$(basename "$APP")"
  exit 0
fi
# Use the stable local signing identity (make_cert.sh) when present, so permissions survive rebuilds.
IDENT=$(/usr/bin/security find-identity -p codesigning 2>/dev/null | /usr/bin/awk '/AsistanLocal/ {print $2; exit}')
if [ -z "$IDENT" ]; then IDENT="-"; echo "Uyarı: AsistanLocal kimliği yok; geçici imza kullanılıyor (bash make_cert.sh ile oluşturabilirsiniz)."; fi
codesign --force --sign "$IDENT" "$APP/Contents/MacOS/asistan-speech"
codesign --force --sign "$IDENT" "$APP"
codesign --verify --strict "$APP"
echo "Asistan derlendi: $(cd "$(dirname "$APP")" && pwd)/$(basename "$APP")"
