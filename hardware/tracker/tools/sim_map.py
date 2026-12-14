"""Karte im Browser, um den Tracker am Laptop zu testen (Diagnose-Version).

    python sim_map.py /dev/cu.usbmodem1101        dann http://localhost:8765 öffnen

Die Seite zeigt den aktiven Platz des Trackers auf dem swisstopo-Luftbild.
Ein Klick auf die Karte stellt den Tracker dorthin (Befehl "pos"); mit
"Gehen" läuft er in Schrittgeschwindigkeit hin, wie ein Golfer. Knöpfe für
BOOT, PWR und Wischen; die Schläge des Lochs erscheinen als Punkte.
Bildschirm zeigt ein Bildschirmfoto des Trackers.

Nur Python-Bordmittel plus pyserial. Leaflet (Karte) lädt der Browser von
unpkg.com, die Kacheln von swisstopo.
"""

import base64
import json
import math
import os
import sys
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import serial

from screenshot import png, rgb565_to_rgb

WALK_SPEED = 1.4  # m/s, gemütliches Gehen
HTTP_PORT = 8765


class Tracker:
    """Ein Befehl nach dem anderen über USB; Antworten bis "OK <Befehl>"."""

    def __init__(self, port):
        self.port = port
        self.serial = serial.Serial(port, 115200, timeout=0.5)
        self.lock = threading.Lock()
        self.position = None  # zuletzt gesetzte (lat, lon)
        self.target = None  # Ziel beim Gehen
        threading.Thread(target=self._walk, daemon=True).start()

    def _reconnect(self):
        """Tracker neu gestartet oder Kabel kurz weg: Port neu öffnen."""
        try:
            self.serial.close()
        except Exception:
            pass
        deadline = time.time() + 30
        while time.time() < deadline:
            try:
                self.serial = serial.Serial(self.port, 115200, timeout=0.5)
                print("USB wieder verbunden")
                time.sleep(2)
                # Nach einem Neustart weiss der Tracker nichts mehr von der
                # vorgetäuschten Position: wieder setzen
                if self.position:
                    lat, lon = self.position
                    self.serial.write(f"pos {lat:.7f} {lon:.7f}\n".encode())
                return
            except (serial.SerialException, OSError):
                time.sleep(1)

    def command(self, text, prefix=None, timeout=5):
        for _ in range(2):
            try:
                return self._command(text, prefix, timeout)
            except (serial.SerialException, OSError):
                with self.lock:
                    self._reconnect()
        return []

    def _command(self, text, prefix=None, timeout=5):
        with self.lock:
            self.serial.reset_input_buffer()
            self.serial.write((text + "\n").encode())
            found, deadline = [], time.time() + timeout
            while time.time() < deadline:
                line = self.serial.readline().decode(errors="replace").strip()
                if line == f"OK {text}":
                    break
                if prefix and line.startswith(prefix):
                    found.append(line[len(prefix):])
            return found

    def set_position(self, lat, lon):
        self.position = (lat, lon)
        self.command(f"pos {lat:.7f} {lon:.7f}")

    def _walk(self):
        # Jede Sekunde ein Stück Richtung Ziel, wie das echte GPS
        while True:
            time.sleep(1)
            target, here = self.target, self.position
            if not target or not here:
                continue
            dist = distance(here, target)
            if dist <= WALK_SPEED:
                self.target = None
                self.set_position(*target)
            else:
                f = WALK_SPEED / dist
                self.set_position(here[0] + f * (target[0] - here[0]),
                                  here[1] + f * (target[1] - here[1]))

    def screenshot_png(self):
        try:
            return self._screenshot_png()
        except (serial.SerialException, OSError):
            with self.lock:
                self._reconnect()
            return None

    def _screenshot_png(self):
        with self.lock:
            self.serial.reset_input_buffer()
            self.serial.write(b"shot\n")
            size, rows, deadline = None, {}, time.time() + 30
            while time.time() < deadline:
                line = self.serial.readline().decode(errors="replace").strip()
                if line.startswith("SHOT END"):
                    break
                if line.startswith("SHOT ") and not line.startswith("SHOT ERROR"):
                    size = tuple(int(x) for x in line.split()[1:3])
                elif line.startswith("R") and size:
                    y, _, hexdata = line[1:].partition(" ")
                    if y.isdigit() and len(hexdata) == size[0] * 4:
                        rows[int(y)] = rgb565_to_rgb(bytes.fromhex(hexdata))
        if not size or len(rows) != size[1]:
            return None
        # png() schreibt in eine Datei: kurz über eine temporäre Datei
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "shot.png")
            png(path, size[0], size[1], rows)
            with open(path, "rb") as f:
                return f.read()


def distance(a, b):
    """Haversine in Metern."""
    r = 6371000
    p1, p2 = math.radians(a[0]), math.radians(b[0])
    dp, dl = p2 - p1, math.radians(b[1] - a[1])
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(h))


PAGE = """<!DOCTYPE html>
<html lang="de"><head><meta charset="utf-8"><title>Parlo Tracker Simulator</title>
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
<style>
 body{margin:0;font-family:-apple-system,sans-serif;display:flex;height:100vh;background:#F3F6F2;color:#0F1F17}
 #map{flex:1}
 #side{width:300px;padding:16px;box-sizing:border-box;overflow:auto}
 button{display:block;width:100%;margin:6px 0;padding:10px;border:0;border-radius:10px;
        background:#15803D;color:#fff;font-size:15px;cursor:pointer}
 button.alt{background:#0B5D2E} .row{display:flex;gap:6px} .row button{flex:1}
 label{display:block;margin:10px 0} #state{font-size:14px;color:#5B665F;white-space:pre-line}
 #screen{width:100%;border-radius:50%;background:#000;margin-top:10px}
</style></head><body>
<div id="map"></div>
<div id="side">
 <b>Parlo Tracker</b>
 <label><input type="checkbox" id="walk" checked> Gehen (1,4 m/s) statt springen</label>
 <button onclick="cmd('boot')">BOOT: Schlag / Ball / Putt</button>
 <button class="alt" onclick="cmd('pwr')">PWR: löschen</button>
 <div class="row"><button class="alt" onclick="cmd('noputt')">Nicht putten</button>
 <button class="alt" onclick="cmd('putten')">Putten</button></div>
 <div class="row"><button class="alt" onclick="cmd('swiper')">◀ Loch</button>
 <button class="alt" onclick="cmd('swipel')">Loch ▶</button></div>
 <button class="alt" onclick="toTee()">Zum Abschlag</button>
 <button class="alt" onclick="cmd('live')">Echtes GPS</button>
 <div id="state"></div>
 <button onclick="shot()">Bildschirm</button>
 <img id="screen" alt="">
</div>
<script>
const map = L.map('map');
L.tileLayer('https://wmts.geo.admin.ch/1.0.0/ch.swisstopo.swissimage/default/current/3857/{z}/{x}/{y}.jpeg',
  {maxZoom: 20, maxNativeZoom: 19, attribution: '© swisstopo · © OpenStreetMap-Mitwirkende'}).addTo(map);
let course = null, courseFile = null, hole = 0, me = null, shots = L.layerGroup().addTo(map);
const post = (path, body) => fetch(path, {method: 'POST', body: JSON.stringify(body || {})}).then(r => r.json());

async function load() {
  course = await (await fetch('/course')).json();
  courseFile = (await (await fetch('/state')).json()).file || null;
  if (!course.holes) { map.setView([46.8, 8.2], 8); return; }
  for (const h of course.holes) {
    if (h.o) L.polygon(h.o, {color: '#C6F26B', weight: 2}).addTo(map);
    if (h.t && h.g) L.polyline([h.t, h.g], {color: '#fff', weight: 1, dashArray: '4 6'}).addTo(map);
    if (h.t) L.circleMarker(h.t, {radius: 5, color: '#fff'}).bindTooltip('Abschlag ' + h.n).addTo(map);
  }
  poll();
}
function holeData() { return course && course.holes ? course.holes.find(h => h.n === hole) : null; }
map.on('click', e => post('/pos', {lat: e.latlng.lat, lon: e.latlng.lng, walk: walk.checked}));
function cmd(c) { post('/cmd', {cmd: c}).then(poll); }
function toTee() { const h = holeData(); if (h && h.t) post('/pos', {lat: h.t[0], lon: h.t[1], walk: false}); }
async function shot() { const r = await (await fetch('/screen')).json(); if (r.png) screen.src = 'data:image/png;base64,' + r.png; }
let lastHole = -1;
async function poll() {
  const s = await (await fetch('/state')).json();
  // Runde erst später gestartet oder anderer Platz: Platz neu laden
  if (s.active && s.file !== courseFile) { courseFile = s.file; location.reload(); return; }
  hole = s.hole;
  if (s.position) {
    if (!me) me = L.circleMarker(s.position, {radius: 8, color: '#0F1F17', fillColor: '#C6F26B', fillOpacity: 1}).addTo(map);
    me.setLatLng(s.position);
  }
  shots.clearLayers();
  s.shots.forEach((p, i) => L.circleMarker(p, {radius: 6, color: '#E0684F', fillOpacity: .9})
      .bindTooltip(String(i + 1), {permanent: true, direction: 'top'}).addTo(shots));
  const h = holeData();
  if (h && hole !== lastHole) {
    lastHole = hole;
    const pts = [h.t, h.g].filter(Boolean).concat(h.o || []);
    if (pts.length) map.fitBounds(pts, {padding: [40, 40]});
  }
  const green = ['', 'auf dem Grün', 'Grün weggeklickt'][s.green] || '';
  state.textContent = s.active ? `Loch ${hole}${h && h.p ? ' · Par ' + h.p : ''}\\n${s.shots.length} Schläge · ${s.ball ? 'Ball markiert · ' : ''}${s.putts} Putts\\n${green}` : 'Keine Runde (am Tracker starten)';
}
setInterval(poll, 1500);
load();
</script></body></html>
"""


def make_handler(tracker):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def reply(self, body, kind="application/json"):
            data = body.encode() if isinstance(body, str) else body
            self.send_response(200)
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self):
            if self.path == "/":
                self.reply(PAGE, "text/html; charset=utf-8")
            elif self.path == "/course":
                lines = tracker.command("coursejson", "C ")
                self.reply(lines[0] if lines else "{}")
            elif self.path == "/state":
                lines = tracker.command("state", "S ")
                state = json.loads(lines[0]) if lines else {"active": False, "hole": 0, "shots": []}
                state["position"] = tracker.position
                self.reply(json.dumps(state))
            elif self.path == "/screen":
                data = tracker.screenshot_png()
                self.reply(json.dumps({"png": base64.b64encode(data).decode() if data else None}))
            else:
                self.send_error(404)

        def do_POST(self):
            body = json.loads(self.rfile.read(int(self.headers["Content-Length"])) or "{}")
            if self.path == "/pos":
                target = (body["lat"], body["lon"])
                if body.get("walk") and tracker.position:
                    tracker.target = target
                else:
                    tracker.target = None
                    tracker.set_position(*target)
            elif self.path == "/cmd" and body.get("cmd") in ("boot", "pwr", "swipel", "swiper", "live", "noputt", "putten"):
                if body["cmd"] == "live":
                    tracker.position = tracker.target = None
                tracker.command(body["cmd"])
            self.reply("{}")

    return Handler


if __name__ == "__main__":
    tracker = Tracker(sys.argv[1])
    server = ThreadingHTTPServer(("127.0.0.1", HTTP_PORT), make_handler(tracker))
    print(f"Simulator läuft: http://localhost:{HTTP_PORT}  (Ctrl-C beendet)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        tracker.command("live")
