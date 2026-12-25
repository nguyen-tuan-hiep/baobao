#!/bin/bash
# Draws the app icons of one or more mascots, for every event, and puts them in the asset catalog:
#   scripts/icons.sh miaomiao fengfeng      (a mascot's name in the code's `Mascot`: "pixel" is Xiangxiang)
# It needs a booted simulator. A sheet of the poses and one of the scenes are left in $OUT, to look over.
# DRAW_ONLY=1 leaves the asset catalog alone.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=${OUT:-${TMPDIR:-/tmp}/baobao-icons}; DEVICE=${DEVICE:-booted}; APP=app.baobao.hanyu; ASSETS=App/Assets.xcassets
mkdir -p "$OUT"
xcodebuild -scheme Baobao -configuration Debug -destination "generic/platform=iOS Simulator" -derivedDataPath "$OUT/build" ARCHS=arm64 build -quiet
xcrun simctl install "$DEVICE" "$OUT/build/Build/Products/Debug-iphonesimulator/Baobao.app"
for m in "$@"; do
  made="$(xcrun simctl get_app_container "$DEVICE" $APP data)/Documents/icons"; rm -rf "$made"
  # The first launch after an install can lose its arguments: asked again until it draws.
  for try in 1 2 3; do
    xcrun simctl launch --terminate-running-process "$DEVICE" $APP -icons YES -mascot "$m" >/dev/null
    for _ in $(seq 40); do [ -e "$made/done" ] && break 2; sleep 0.5; done
  done
  [ -e "$made/done" ] || { echo "No icons drawn for $m" >&2; exit 1; }
  rm -rf "${OUT:?}/$m"; mv "$made" "$OUT/$m"
  [ -z "${DRAW_ONLY:-}" ] || continue
  for png in "$OUT/$m/$m"-*.png; do
    key=$(basename "$png" .png)
    mkdir -p "$ASSETS/icon-$key.imageset"
    sips -Z 180 "$png" --out "$ASSETS/icon-$key.imageset/icon-$key.png" >/dev/null
    echo "{ \"images\" : [ { \"filename\" : \"icon-$key.png\", \"idiom\" : \"universal\" } ], \"info\" : { \"author\" : \"xcode\", \"version\" : 1 } }" > "$ASSETS/icon-$key.imageset/Contents.json"
    # Baobao's everyday one is the app's own icon.
    [ "$key" = baobao-none ] && continue
    mkdir -p "$ASSETS/AppIcon-$key.appiconset"
    cp "$png" "$ASSETS/AppIcon-$key.appiconset/icon.png"
    echo '{ "images" : [ { "filename" : "icon.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" } ], "info" : { "author" : "xcode", "version" : 1 } }' > "$ASSETS/AppIcon-$key.appiconset/Contents.json"
  done
done
echo "Sheets in $OUT"
