"""Layout auf dem Tracker prüfen (Diagnose-Version): alle Ansichten durchgehen
und melden, was ausserhalb des sicheren Kreises liegt (SAFE_RADIUS in ui.c).

    python check_layout.py /dev/cu.usbmodem1101 [ordner]

Mit Ordner werden zusätzlich Bildschirmfotos jeder Ansicht gespeichert.
Nach jeder Änderung an der Anzeige laufen lassen. Braucht eine gestartete
Runde mit Platz (sonst nur Home).
"""
import json
import os
import sys
import time

from screenshot import png, rgb565_to_rgb  # noqa: F401 (für Bilder)
from sim_map import Tracker

port = sys.argv[1]
folder = sys.argv[2] if len(sys.argv) > 2 else None
t = Tracker(port)


def state():
    lines = t.command("state", "S ")
    return json.loads(lines[0]) if lines else {"active": False}


def check(name):
    time.sleep(1.5)
    lines = t.command("layout", "L ", timeout=8)
    problems = [l for l in lines if not l.startswith("ENDE")]
    print(f"{'OK    ' if not problems else 'FEHLER'} {name}")
    for p in problems:
        print("         ", p)
    if folder:
        data = None
        for _ in range(3):
            data = t.screenshot_png()
            if data:
                break
        if data:
            with open(os.path.join(folder, name.replace(" ", "_") + ".png"), "wb") as f:
                f.write(data)
    return not problems


ok = True
t.command("live")
t.command("home")
ok &= check("Home")
t.command("lowbat")
ok &= check("Akku-Warnung")
t.command("boot")  # schliesst die Warnung
t.command("live")  # Home erzwingen aus
s = state()
if s.get("active"):
    course = json.loads(t.command("coursejson", "C ", timeout=8)[0])
    hole = next(h for h in course["holes"] if h["n"] == s["hole"])
    t.command("live")
    ok &= check("Runde ohne GPS")
    tee, green = hole["t"], hole["g"]
    t.set_position(tee[0] + 0.5 * (green[0] - tee[0]), tee[1] + 0.5 * (green[1] - tee[1]))
    ok &= check("Runde mit Distanz")
    t.command("boot")  # Schlag: Schlägerwahl erscheint (falls der Platz Schläger hat)
    ok &= check("Schlaeger waehlen")
    t.command("pwr")   # übernehmen
    t.command("pwr")   # Schlag wieder löschen
    t.command("end")
    ok &= check("Runde beenden")
    t.command("boot")  # weiter
    t.set_position(*green)
    ok &= check("Gruen Ball markieren")
    t.command("boot")
    t.command("boot")
    ok &= check("Gruen Putts")
    t.command("pwr")
    t.command("pwr")
    t.command("noputt")
    t.command("live")
else:
    print("Keine Runde aktiv: nur Home geprüft")
print("Alles innerhalb" if ok else "Es gibt Probleme")
sys.exit(0 if ok else 1)
