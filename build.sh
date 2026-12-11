#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
app="$PWD/build/Eye Break.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
cp Resources/EyeBreak.icns "$app/Contents/Resources/"

# Prefer the Command Line Tools' default SDK when multiple SDKs are installed.
sdk="${SDKROOT:-$(xcode-select -p)/SDKs/MacOSX.sdk}"
if [[ ! -d "$sdk" ]]; then
    sdk="$(xcrun --sdk macosx --show-sdk-path)"
fi

swiftc -swift-version 6 -parse-as-library -O \
    -target "$(uname -m)-apple-macosx14.0" \
    -sdk "$sdk" \
    -module-cache-path "$PWD/build/module-cache" \
    Sources/TimerSession.swift Sources/EyeBreak.swift \
    -o "$app/Contents/MacOS/EyeBreak"
codesign --force --sign - "$app"
# Let Launch Services detect updates to files inside an existing app bundle.
touch "$app"
printf '%s\n' "$app"
