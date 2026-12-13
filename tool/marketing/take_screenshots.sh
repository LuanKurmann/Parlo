#!/bin/bash
# Nimmt die Store-Screenshots auf dem Simulator "Parlo Store" auf.
#
#   tool/marketing/take_screenshots.sh
#
# Startet integration_test/store_screenshots_test.dart und reagiert auf
# dessen Ausgabe:
#   PARLO_SHOT:<name>  -> Bildschirmfoto nach branding/screenshots/raw/
#
# Achtung: Löscht alle Daten der App auf diesem Simulator.
set -euo pipefail
cd "$(dirname "$0")/../.."

DEVICE="Parlo Store"
UDID=$(xcrun simctl list devices | grep "$DEVICE (" | head -1 | grep -oE '[0-9A-F-]{36}')
if [ -z "$UDID" ]; then
  echo "Simulator \"$DEVICE\" fehlt (iPhone 17 Pro Max, 1320x2868)." >&2
  exit 1
fi
xcrun simctl boot "$UDID" 2>/dev/null || true
# Saubere Statusleiste wie in Apples eigenen Bildern.
xcrun simctl status_bar "$UDID" override --time "9:41" \
  --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3

OUT=branding/screenshots/raw
mkdir -p "$OUT"

flutter test integration_test/store_screenshots_test.dart -d "$UDID" \
  --dart-define=STORE_SCREENSHOTS=true \
  --dart-define=MOOSSEE_FIXTURE="$PWD/test/fixtures/moossee_overpass.json" 2>&1 |
while IFS= read -r line; do
  echo "$line"
  case "$line" in
    *PARLO_SHOT:*)
      name=${line##*PARLO_SHOT:}
      sleep 1
      xcrun simctl io "$UDID" screenshot "$OUT/$name.png" >/dev/null
      echo ">>> Bild gespeichert: $OUT/$name.png"
      ;;
  esac
done
