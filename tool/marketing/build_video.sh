#!/bin/bash
# Schneidet das App-Store-Vorschauvideo aus den Clips von record_video.sh.
#
#   tool/marketing/build_video.sh
#
# Vorher:
#   tool/marketing/record_video.sh                          (Clips)
#   flutter test tool/marketing/render_video_captions_test.dart  (Texte)
#
# Ergebnis: branding/store/upload/appstore/preview.mp4
# Apple (iPhone 6.9"): 886×1920, 30 fps, H.264, AAC Stereo, 15–30 s.
set -euo pipefail
cd "$(dirname "$0")/../.."

RAW=branding/video/raw
CAP=branding/video/captions
OUT=branding/store/upload/appstore/preview.mp4
X=0.35  # Dauer jeder Überblendung in Sekunden

# Szene und wie viele Sekunden vom Anfang des Clips wir nehmen.
SCENES=(home:2.2 scorecard:3.3 map:2.9 aerial:2.8 finish:4.0 stats:2.8 profile:2.6 courses:2.4)

inputs=()
filter=""
offset=0
total=0
i=0
for spec in "${SCENES[@]}"; do
  name=${spec%%:*}
  d=${spec##*:}
  inputs+=(-i "$RAW/$name.mov" -loop 1 -t "$d" -i "$CAP/$name.png")
  v=$((2 * i))
  c=$((2 * i + 1))
  # Clip: Länge, gleichmässig 30 Bilder/s, auf 886 breit, oben/unten
  # 3 Pixel weg (1926 -> 1920). Darüber das Textband (ohne eigenes
  # Ein-/Ausblenden: Die Überblendung zur nächsten Szene wechselt den Text).
  filter+="[$v:v]trim=0:$d,setpts=PTS-STARTPTS,fps=30,scale=886:1926:flags=lanczos,crop=886:1920:0:3,format=yuv420p[v$i];"
  filter+="[v$i][$c:v]overlay=0:0:shortest=1,format=yuv420p[s$i];"
  if [ $i -eq 0 ]; then
    prev="s0"
    total=$d
  else
    offset=$(python3 -c "print(round($total - $X, 3))")
    filter+="[$prev][s$i]xfade=transition=fade:duration=$X:offset=$offset[x$i];"
    prev="x$i"
    total=$(python3 -c "print(round($offset + $d, 3))")
  fi
  i=$((i + 1))
done

echo "Länge: $total s"
python3 -I tool/marketing/make_music.py "$total" branding/video/music.wav
mkdir -p "$(dirname "$OUT")"

ffmpeg -v error -y "${inputs[@]}" -i branding/video/music.wav \
  -filter_complex "${filter%;}" -map "[$prev]" -map "$((2 * i)):a" \
  -c:v libx264 -profile:v high -level 4.2 -preset slow -crf 16 \
  -pix_fmt yuv420p -r 30 \
  -c:a aac -b:a 256k -ar 48000 -ac 2 \
  -t "$total" -movflags +faststart "$OUT"

ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,channels \
  -show_entries format=duration -of compact "$OUT"
