#!/bin/bash
# Nimmt die Szenen für das App-Store-Vorschauvideo auf dem Simulator
# "Parlo Store" auf, eine Datei pro Szene.
#
#   tool/marketing/record_video.sh
#
# Startet integration_test/store_video_test.dart und reagiert auf:
#   PARLO_REC_START:<name>  -> Aufnahme starten; sobald das erste Bild
#                              läuft, <name>.ready anlegen (der Test wartet
#                              darauf, erst dann spielt er die Szene)
#   PARLO_REC_STOP          -> Aufnahme beenden, <name>.done anlegen
#
# Ergebnis: branding/video/raw/<name>.mov
# Danach: tool/marketing/build_video.sh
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
xcrun simctl status_bar "$UDID" override --time "9:41" \
  --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3

OUT="$PWD/branding/video/raw"
rm -rf "$OUT"
mkdir -p "$OUT"

REC_PID=""
NAME=""

flutter test integration_test/store_video_test.dart -d "$UDID" \
  --dart-define=STORE_VIDEO=true \
  --dart-define=VIDEO_DIR="$OUT" \
  --dart-define=MOOSSEE_FIXTURE="$PWD/test/fixtures/moossee_overpass.json" 2>&1 |
while IFS= read -r line; do
  echo "$line"
  case "$line" in
    *PARLO_REC_START:*)
      NAME=${line##*PARLO_REC_START:}
      xcrun simctl io "$UDID" recordVideo --codec h264 --force \
        "$OUT/$NAME.mov" 2>"$OUT/$NAME.log" &
      REC_PID=$!
      for _ in $(seq 200); do
        grep -q "Recording started" "$OUT/$NAME.log" 2>/dev/null && break
        sleep 0.05
      done
      touch "$OUT/$NAME.ready"
      echo ">>> Aufnahme $NAME läuft"
      ;;
    *PARLO_REC_STOP*)
      kill -INT "$REC_PID"
      wait "$REC_PID" || true
      touch "$OUT/$NAME.done"
      echo ">>> Clip gespeichert: $OUT/$NAME.mov"
      ;;
  esac
done
rm -f "$OUT"/*.ready "$OUT"/*.done "$OUT"/*.log
