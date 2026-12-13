#!/bin/bash
# Baut die Tracker-Firmware und legt sie in die App (assets/tracker/).
# Die App bietet sie dann jedem Tracker mit älterer Version als Update an.
# Vorher in hardware/tracker/CMakeLists.txt PROJECT_VER erhöhen.
set -euo pipefail
cd "$(dirname "$0")/.."
source "${IDF_PATH:-$HOME/esp/esp-idf}/export.sh" > /dev/null 2>&1
idf.py -DGPS_PROBE=0 -DSCREENSHOT=0 build > /dev/null
version=$(sed -n 's/^set(PROJECT_VER "\(.*\)")/\1/p' CMakeLists.txt)
target=../../assets/tracker
cp build/parlo_tracker.bin "$target/parlo_tracker.bin"
printf '{"version": "%s"}\n' "$version" > "$target/firmware.json"
echo "Firmware $version in die App gelegt ($(wc -c < build/parlo_tracker.bin | tr -d ' ') Bytes)"
