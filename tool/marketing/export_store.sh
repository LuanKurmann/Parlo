#!/bin/bash
# Macht die Store-Bilder hochladebereit (nach render_store_test.dart).
#
# - JPEG statt PNG: Die Stores verlangen Bilder ohne Transparenz-Kanal,
#   Flutter speichert PNGs aber immer mit Alpha.
# - Icon 512x512 für Google Play.
#
# Ergebnis: branding/store/upload/{appstore,play}/
set -euo pipefail
cd "$(dirname "$0")/../.."

OUT=branding/store/upload
rm -rf "$OUT"
mkdir -p "$OUT/appstore" "$OUT/play"

for store in appstore play; do
  for f in branding/store/$store/*.png; do
    name=$(basename "$f" .png)
    sips -s format jpeg -s formatOptions 92 "$f" \
      --out "$OUT/$store/$name.jpg" >/dev/null
  done
done
sips -z 512 512 -s format png branding/icon/icon.png \
  --out "$OUT/play/icon_512.png" >/dev/null

echo "Fertig: $OUT"
ls -1 "$OUT"/*
