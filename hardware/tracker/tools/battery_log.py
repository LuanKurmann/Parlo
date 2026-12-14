"""Akku-Protokoll vom Tracker lesen (Diagnose-Version, USB).

python battery_log.py <port> [ausgabe.csv]   liest BATLOG.CSV und fasst zusammen
python battery_log.py <port> --clear         löscht das Protokoll
"""
import sys
import time

import serial

port = sys.argv[1]
s = serial.Serial(port, 115200, timeout=1)
if len(sys.argv) > 2 and sys.argv[2] == "--clear":
    s.write(b"batclear\n")
    print("gelöscht")
    sys.exit()

s.write(b"batlog\n")
lines = []
deadline = time.time() + 10
while time.time() < deadline:
    raw = s.readline().decode(errors="replace").strip()
    if raw == "OK batlog":
        break
    if raw.startswith("L "):
        lines.append(raw[2:])

if len(sys.argv) > 2:
    with open(sys.argv[2], "w") as f:
        f.write("sekunden,millivolt,prozent,fix,satelliten\n")
        f.write("\n".join(l for l in lines if not l.startswith("#")) + "\n")

# Zusammenfassung pro Lauf
runs, current = [], None
for line in lines:
    if line.startswith("#"):
        current = {"title": line[2:], "rows": []}
        runs.append(current)
    elif current is not None:
        sec, mv, pct, fix, sats = (int(x) for x in line.split(","))
        current["rows"].append((sec, mv, pct))
for run in runs:
    rows = run["rows"]
    if not rows:
        continue
    first, last = rows[0], rows[-1]
    hours = last[0] / 3600
    print(f"{run['title']}: {len(rows)} Minuten protokolliert, Laufzeit {hours:.2f} h")
    print(f"  Anfang {first[1]} mV / {first[2]} %   Ende {last[1]} mV / {last[2]} %")
if not runs:
    print("Kein Protokoll gefunden.")
