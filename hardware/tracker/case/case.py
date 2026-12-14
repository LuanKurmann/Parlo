"""Parlo Tracker: 3D-druckbares Gehäuse.

Form "Kiesel": rundes Display, daneben eine Ausbuchtung für die
GPS-Antenne. Die Antenne liegt so neben dem Display, mit der Oberseite
zum Himmel, und weder Akku noch Board (Metall) schatten sie ab.

Zwei Varianten:
  - ohne Lautsprecher: die Ausbuchtung ist unten abgeschrägt (flacher)
  - mit Lautsprecher: der Lautsprecher liegt unter der Antenne,
    Schall geht durch Löcher im Deckel und Schlitze an der Spitze

Teile pro Variante: Schale (oben, mit Display-Fenster) und Deckel
(unten, mit Bandkanal für ein 20-mm-Klettband). 4 Schrauben M2x6.

Aufruf:  .venv/bin/python case.py
Ergebnis: stl/*.stl (zum Drucken) und renders/*.png (Vorschau)

Alle Masse in Millimetern. Koordinaten: Blick von oben aufs Display,
x nach rechts, y nach oben, z aus dem Display heraus. z = 0 ist die
Unterseite des Deckels. Die Ausbuchtung liegt links (-x).
"""

import math
from pathlib import Path

import numpy as np
from manifold3d import CrossSection, JoinType, Manifold, OpType

JOIN_ROUND = JoinType.Round
BOOL_ADD = OpType.Add

HERE = Path(__file__).parent
Q = 96  # Segmente pro Kreis (Glätte)

# ---------------------------------------------------------------------------
# Bauteile (gemessen bzw. vom Nutzer angegeben). Bitte nachmessen!
# ---------------------------------------------------------------------------
DISP_D = 48.0        # Display-Modul Durchmesser
MODULE_H = 9.0       # Display + Board, Glas bis Rückseite der Bauteile
BAT = (30.0, 42.0, 10.0)   # Akku 1500 mAh (Breite x, Länge y, Dicke z)
ANT = (27.0, 27.0, 10.0)   # GPS-Antenne
SPK = (20.0, 30.0, 6.0)    # Lautsprecher (x, y, Dicke)

# Lage der Seitentasten und USB-C, Winkel von +x gegen den Uhrzeigersinn,
# Blick von oben aufs Display (90 = oben, 270 = unten).
# Nach der ersten Passprobe: beide Tasten je 5 mm (am Board-Rand gemessen)
# weiter nach aussen als ursprünglich (115 / 65 Grad).
BTN_SHIFT = 5.0
_BTN_SHIFT_DEG = math.degrees(BTN_SHIFT / (DISP_D / 2))
ANGLE_PWR = 115.0 + _BTN_SHIFT_DEG     # ca. 126.9
ANGLE_BOOT = 65.0 - _BTN_SHIFT_DEG     # ca. 53.1
ANGLE_USB = 270.0
# USB-C und Tasten sitzen auf der Rückseite der Platine, also innerhalb
# der MODULE_H. Angegeben: Mitte über der Modul-Unterkante (Rückseite).
BTN_Z_ABOVE_MODULE_BOTTOM = 2.2
USB_Z_ABOVE_MODULE_BOTTOM = 1.7

# ---------------------------------------------------------------------------
# Gehäuse
# ---------------------------------------------------------------------------
CLEAR = 0.3          # Spiel um Bauteile
WALL = 2.0           # Wandstärke
LID_T = 2.0          # Deckel
BACK_GAP = 1.5       # Platz zwischen Akku und Board (Schaumstoff, Kabel)
LIP_T = 1.0          # Rand über dem Display-Glas (schützt beim Hinlegen)
WINDOW_D = 45.6      # sichtbare Öffnung über dem Display
ROOF_T = 1.2         # Kunststoff über der Antenne (funkdurchlässig)
LOBE_FLOOR_T = 1.6   # Boden unter der Antenne (Variante ohne Lautsprecher)
CHAMFER = 1.0        # Fase an der Oberkante

R_MODULE = DISP_D / 2 + 0.5                  # Hohlraum fürs Display-Modul (Ø49)
R_BATTERY_ZONE = 26.0                        # Hohlraum in Akku-Höhe (Akku-Diagonale!)
R_OUT = R_BATTERY_ZONE + WALL                # Aussenradius (Ø 56)

Z_BAT_BOT = LID_T
Z_MOD_BOT = LID_T + BAT[2] + BACK_GAP        # 13.5
Z_GLASS = Z_MOD_BOT + MODULE_H               # 22.5
H = Z_GLASS + LIP_T                          # 23.5 Gesamthöhe

# Antenne: so nah wie möglich ans Display, aber ausserhalb seines Kreises
RING_T = 1.2          # Abstand Antenne - Display-Modul
ANT_X_NEAR = -(R_MODULE + RING_T)
ANT_X_FAR = ANT_X_NEAR - (ANT[0] + 2 * CLEAR)
LOBE_CX = (ANT_X_NEAR + ANT_X_FAR) / 2
Z_ANT_TOP = H - ROOF_T
Z_ANT_BOT = Z_ANT_TOP - ANT[2] - 0.4

SCREWS = [(19.0, 15.0), (19.0, -15.0), (-19.0, 15.0), (-19.0, -15.0)]
BOSS_TOP = 9.0       # Schraubdome enden unter Steckern und Stiftleiste
STRAP_W = 21.0       # Klettband 20 mm
STRAP_H = 2.6


# ---------------------------------------------------------------------------
# Hilfsfunktionen
# ---------------------------------------------------------------------------
def cyl(r, z0, z1, x=0.0, y=0.0):
    return Manifold.cylinder(z1 - z0, r, quality=Q).translate((x, y, z0))


def box(x0, x1, y0, y1, z0, z1):
    return Manifold.cube((x1 - x0, y1 - y0, z1 - z0)).translate((x0, y0, z0))


def rrect(w, h, r, cx=0.0, cy=0.0):
    """Rechteck mit runden Ecken (2D)."""
    pts = [(cx + sx * (w / 2 - r), cy + sy * (h / 2 - r))
           for sx in (-1, 1) for sy in (-1, 1)]
    return CrossSection.batch_hull(
        [CrossSection.circle(r, Q // 4).translate(p) for p in pts])


def extrude(cs, z0, z1):
    return Manifold.extrude(cs, z1 - z0).translate((0, 0, z0))


def at_angle(part, angle):
    """Teil, das entlang +x gebaut wurde, an seinen Winkel drehen."""
    return part.rotate((0, 0, angle))


# ---------------------------------------------------------------------------
# Gehäuse aufbauen
# ---------------------------------------------------------------------------
def lobe_inner_cs(speaker):
    width_y = (SPK[1] if speaker else ANT[1]) + 2 * CLEAR
    return rrect(ANT_X_NEAR - ANT_X_FAR, width_y, 0.5, cx=LOBE_CX)


def lobe_outer_cs(speaker):
    width_y = (SPK[1] if speaker else ANT[1]) + 2 * CLEAR + 2 * WALL
    return rrect(ANT_X_NEAR - ANT_X_FAR + 2 * WALL, width_y, 5.0, cx=LOBE_CX)


def fillet(cs, r):
    """Innenecken runden: erst aufblasen, dann wieder schrumpfen."""
    return cs.offset(r, join_type=JOIN_ROUND).offset(-r, join_type=JOIN_ROUND)


def outline(speaker, grow=0.0):
    """Umriss von oben: Kreis plus Nase, Übergänge gerundet."""
    shape = CrossSection.circle(R_OUT, Q) + lobe_outer_cs(speaker)
    return fillet(shape, 6.0).offset(grow, join_type=JOIN_ROUND)


def lobe_bottom_z(speaker):
    return 0.0 if speaker else Z_ANT_BOT - LOBE_FLOOR_T


def stepped(cs_fn, z0, z1, chamfer_bottom=0.6, chamfer_top=CHAMFER, steps=4):
    """Extrusion mit angenäherten Fasen oben und unten."""
    parts = [extrude(cs_fn(0.0), z0 + chamfer_bottom, z1 - chamfer_top)]
    for i in range(steps):
        t0, t1 = i / steps, (i + 1) / steps
        g = -chamfer_top * (i + 0.5) / steps
        parts.append(extrude(cs_fn(g), z1 - chamfer_top + chamfer_top * t0,
                             z1 - chamfer_top + chamfer_top * t1 + 0.001))
        g = -chamfer_bottom * (steps - i - 0.5) / steps
        parts.append(extrude(cs_fn(g), z0 + chamfer_bottom * t0 - 0.001,
                             z0 + chamfer_bottom * t1))
    return Manifold.batch_boolean(parts, BOOL_ADD)


def outer_body(speaker):
    main = stepped(lambda g: CrossSection.circle(R_OUT + g, Q), 0, H)
    zb = lobe_bottom_z(speaker)
    lobe = stepped(lambda g: outline(speaker, g), zb, H)
    return main + lobe


def inner_cavity(speaker):
    battery_zone = cyl(R_BATTERY_ZONE, -1, Z_MOD_BOT)
    module_zone = cyl(R_MODULE, Z_MOD_BOT - 0.01, Z_GLASS)
    window = cyl(WINDOW_D / 2, Z_GLASS - 0.01, H + 1)
    # Nase innen: offen zum Display-Raum. So schiebt man die Antenne
    # zuerst durch den (noch leeren) Display-Raum seitlich hinein, dann
    # kommt das Display und hält sie fest.
    lobe_cs = outline(speaker, -WALL)
    lobe_z0 = -1 if speaker else Z_ANT_BOT
    lobe_upper = extrude(lobe_cs, max(lobe_z0, Z_MOD_BOT - 0.01), Z_ANT_TOP)
    # Tasche mit fast eckigen Ecken, damit die Antenne ganz hineinpasst
    lobe_upper = lobe_upper + extrude(lobe_inner_cs(speaker), lobe_z0, Z_ANT_TOP)
    lobe_lower = extrude(outline(speaker, -WALL), lobe_z0, Z_MOD_BOT)
    cavity = battery_zone + module_zone + window + lobe_upper + lobe_lower
    return cavity


# Tasten-Stössel: eigenes kleines Teil, steckt radial in der Wand und
# drückt innen auf die Taste am Board. Ein Kragen innen verhindert, dass
# er nach aussen herausfällt; nach innen hält ihn das Board.
#
#   innen  |Spitze|--Kragen--|====== Schaft durch die Wand ======|  aussen
#   r:     23.95   24.5  25.7                               28.6
PLG_TIP_R = DISP_D / 2 - 0.05   # Spitze berührt den Board-Rand (Taste)
PLG_SHAFT_R = 1.5               # Schaft Ø3
PLG_HOLE_R = PLG_SHAFT_R + 0.2  # Loch in der Wand Ø3.4
PLG_COLLAR = 2.5                # Kragen 5 x 5 mm
PLG_COLLAR_IN = R_MODULE        # Kragen liegt ganz in einer Tasche der Wand
PLG_COLLAR_OUT = R_MODULE + 1.2
PLG_OUT_R = R_OUT + 0.6         # steht aussen 0.6 mm vor = Tastenweg
PLG_POCKET = PLG_COLLAR + 0.3   # Spiel um den Kragen


def plunger_upright():
    """Stössel in Druckrichtung: Spitze (innen) auf dem Bett bei z = 0,
    aussen oben. Der Kragen ist unten 45 Grad angeschrägt, damit er
    ohne Stützen druckbar ist; oben ist er flach (Anschlag)."""
    def z(r):
        return r - PLG_TIP_R
    shaft = cyl(PLG_SHAFT_R, 0, z(PLG_OUT_R))
    c = PLG_COLLAR
    chamfer = c - PLG_SHAFT_R
    collar = Manifold.batch_hull([
        box(-PLG_SHAFT_R, PLG_SHAFT_R, -PLG_SHAFT_R, PLG_SHAFT_R,
            z(PLG_COLLAR_IN), z(PLG_COLLAR_IN) + 0.01),
        box(-c, c, -c, c, z(PLG_COLLAR_IN) + chamfer, z(PLG_COLLAR_OUT))])
    return shaft + collar


def plunger(angle):
    """Stössel an seinem Platz im Gehäuse (nur für Vorschau)."""
    zc = Z_MOD_BOT + BTN_Z_ABOVE_MODULE_BOTTOM
    part = plunger_upright().rotate((0, 90, 0)).translate((PLG_TIP_R, 0, zc))
    return at_angle(part, angle)


def button(angle):
    """Loch für den Stössel plus Tasche für den Kragen (von innen offen,
    damit man den Stössel vor dem Display von innen einsetzen kann)."""
    zc = Z_MOD_BOT + BTN_Z_ABOVE_MODULE_BOTTOM
    hole = (Manifold.cylinder(10, PLG_HOLE_R, quality=32).rotate((0, 90, 0))
            .translate((R_MODULE - 2, 0, zc)))
    p = PLG_POCKET
    pocket = box(R_MODULE - 2, PLG_COLLAR_OUT, -p, p, zc - p, zc + p)
    return at_angle(hole + pocket, angle)


def usb_cutout():
    zc = Z_MOD_BOT + USB_Z_ABOVE_MODULE_BOTTOM
    inner = Manifold.batch_hull([
        Manifold.cylinder(10, 2.6, quality=32).rotate((0, 90, 0))
        .translate((R_MODULE - 3, s * 3.0, zc)) for s in (-1, 1)])
    plug = Manifold.batch_hull([
        Manifold.cylinder(10, 3.6, quality=32).rotate((0, 90, 0))
        .translate((R_OUT - 1.2, s * 3.2, zc)) for s in (-1, 1)])
    return at_angle(inner + plug, ANGLE_USB)


def gusset(x, y, r, z1):
    """Dom plus 45-Grad-Stütze zur Wand, damit er beim Drucken
    (Schale verkehrt herum) nicht in der Luft beginnt."""
    a = math.atan2(y, x)
    wx, wy = (R_BATTERY_ZONE + 0.8) * math.cos(a), (R_BATTERY_ZONE + 0.8) * math.sin(a)
    reach = math.hypot(wx - x, wy - y) + r
    return Manifold.batch_hull([cyl(r, LID_T, z1, x, y),
                                cyl(0.4, LID_T, z1 + reach, wx, wy)])


def screw_bosses():
    bosses = [gusset(x, y, 2.6, BOSS_TOP) for x, y in SCREWS]
    holes = [cyl(0.85, LID_T - 0.1, BOSS_TOP + 0.1, x, y) for x, y in SCREWS]
    return bosses, holes


def lobe_screws(speaker):
    if not speaker:
        return []
    x = ANT_X_FAR + 1.6
    return [(x, 13.3), (x, -13.3)]


def speaker_slots():
    """Schlitze an der Spitze der Ausbuchtung (Lautsprecher-Variante)."""
    slots = []
    for y in (-12.5, -8.5, 8.5, 12.5):
        slots.append(Manifold.batch_hull([
            cyl(0.9, LID_T + 1.0, LID_T + 6.5, ANT_X_FAR - WALL - 1, y),
            cyl(0.9, LID_T + 1.0, LID_T + 6.5, ANT_X_FAR + 1, y)]))
    return slots


def eyelet(speaker):
    """Öse an der Spitze für Karabiner oder Schlüsselband."""
    zb = lobe_bottom_z(speaker)
    x_tip = ANT_X_FAR - WALL
    ring = Manifold.batch_hull([cyl(4.5, zb, zb + 5, x_tip - 3.5, 0),
                                box(x_tip - 1, x_tip + 6, -6, 6, zb, zb + 5)])
    hole = cyl(2.3, zb - 1, zb + 6, x_tip - 3.5, 0)
    return ring, hole


def shell(speaker):
    body = outer_body(speaker)
    ring, ring_hole = eyelet(speaker)
    body = body + ring
    bosses, holes = screw_bosses()
    for x, y in lobe_screws(speaker):
        bosses.append(cyl(2.0, LID_T, LID_T + 7.0, x, y))
        holes.append(cyl(0.85, LID_T - 0.1, LID_T + 7.1, x, y))

    result = body - inner_cavity(speaker) - ring_hole
    result = result + Manifold.batch_boolean(bosses, BOOL_ADD)
    for angle in (ANGLE_PWR, ANGLE_BOOT):
        result = result - button(angle)
    result = result - usb_cutout()
    for h in holes:
        result = result - h
    if speaker:
        for s in speaker_slots():
            result = result - s
    return result


def plungers_on_bed(x=35.0):
    """Beide Stössel stehend nebeneinander, bereit zum Drucken."""
    return (plunger_upright().translate((x, -4.5, 0))
            + plunger_upright().translate((x, 4.5, 0)))


def fit_test():
    """Nur der obere Ring der Schale: Display, Tasten, USB-C prüfen.

    Schon druckfertig: umgedreht (Display-Seite auf dem Bett, wie die
    Schale) und mit den zwei Tasten-Stösseln daneben."""
    ring = shell(False) ^ box(-30, 30, -30, 30, Z_MOD_BOT - 3.0, H + 1)
    ring = ring.rotate((180, 0, 0)).translate((0, 0, H))
    return ring + plungers_on_bed()


def lid_outline(speaker):
    if speaker:
        return outline(True, -WALL - 0.2)
    return CrossSection.circle(R_BATTERY_ZONE - 0.2, Q)


def golf_flag():
    """Kleine Fahne als Gravur im Deckel."""
    pole = rrect(0.9, 12, 0.4, cx=0, cy=0)
    flag = CrossSection([[(0.4, 6.0), (6.5, 3.8), (0.4, 1.6)]])
    hole = CrossSection.circle(1.4, 24).translate((2.5, -6.4))
    return pole + flag + hole


def lid(speaker):
    plate = extrude(lid_outline(speaker), 0, LID_T)

    # Bandkanal unten: Klettband (20 mm) quer durch, fürs Handgelenk,
    # den Bag-Gurt oder den Trolley-Griff.
    bx, by = STRAP_W / 2 + 2.5, 21.0
    keel = Manifold.batch_hull([
        extrude(rrect(2 * bx, 2 * by, 3.0), -0.5, 0.01),
        extrude(rrect(2 * bx - 2, 2 * by - 2, 2.0), -STRAP_H - 1.0, -0.5)])
    channel = box(-STRAP_W / 2, STRAP_W / 2, -by - 1, by + 1, -STRAP_H, 0.01)
    part = plate + keel - channel

    for x, y in SCREWS + lobe_screws(speaker):
        part = part - cyl(1.2, -5, LID_T + 1, x, y)       # Durchgang M2
        part = part - cyl(2.2, -5, 0.9, x, y)             # Kopfsenkung

    if speaker:  # Schallöcher unter dem Lautsprecher
        holes = []
        for i, x in enumerate(np.arange(LOBE_CX - 7, LOBE_CX + 7.1, 2.6)):
            off = 1.3 if i % 2 else 0
            for y in np.arange(-11 + off, 11.1, 2.6):
                holes.append(cyl(0.8, -1, LID_T + 1, x, y))
        part = part - Manifold.batch_boolean(holes, BOOL_ADD)

    # Gravur 0.6 mm tief in die Deckel-Unterseite, neben dem Bandkanal
    if not speaker:
        part = part - extrude(golf_flag(), -1, 0.6).translate((17.0, 0, 0))
    return part


# ---------------------------------------------------------------------------
# Platzhalter für die Vorschau (nicht drucken)
# ---------------------------------------------------------------------------
def dummies(speaker):
    d = {
        "Display + Board": cyl(DISP_D / 2, Z_MOD_BOT, Z_GLASS),
        "Akku 1500 mAh": box(-BAT[0] / 2, BAT[0] / 2, -BAT[1] / 2, BAT[1] / 2,
                             Z_BAT_BOT, Z_BAT_BOT + BAT[2]),
        "GPS-Antenne": box(ANT_X_FAR + CLEAR, ANT_X_NEAR - CLEAR, -ANT[1] / 2,
                           ANT[1] / 2, Z_ANT_TOP - ANT[2], Z_ANT_TOP),
    }
    if speaker:
        d["Lautsprecher"] = box(LOBE_CX - SPK[0] / 2, LOBE_CX + SPK[0] / 2,
                                -SPK[1] / 2, SPK[1] / 2,
                                LID_T + 0.5, LID_T + 0.5 + SPK[2])
    return d


# ---------------------------------------------------------------------------
# Ausgabe: STL und Bilder
# ---------------------------------------------------------------------------
def mesh_arrays(m):
    mesh = m.to_mesh()
    verts = np.asarray(mesh.vert_properties)[:, :3]
    tris = np.asarray(mesh.tri_verts)
    return verts, tris


def write_stl(m, path):
    verts, tris = mesh_arrays(m)
    v = verts[tris]
    normals = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
    lengths = np.linalg.norm(normals, axis=1, keepdims=True)
    normals = np.divide(normals, lengths, out=np.zeros_like(normals),
                        where=lengths > 0)
    data = np.zeros(len(tris), dtype=[("n", "<f4", 3), ("v", "<f4", (3, 3)),
                                      ("a", "<u2")])
    data["n"], data["v"] = normals, v
    with open(path, "wb") as f:
        f.write(b"Parlo Tracker case".ljust(80, b" "))
        f.write(np.uint32(len(tris)).tobytes())
        f.write(data.tobytes())


def render(parts, path, elev=28, azim=-60, title=None, px=900):
    """Einfacher Renderer mit Tiefenpuffer (z-Buffer).

    parts: Liste von (Manifold, Farbe, Versatz z). Für jeden Bildpunkt
    gewinnt das Dreieck, das am nächsten beim Betrachter liegt. Kanten
    werden dort dunkel gezeichnet, wo die Tiefe oder die Flächenrichtung
    springt.
    """
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    a, e = math.radians(azim), math.radians(elev)
    # Kamera: Blickrichtung aus Azimut/Elevation (wie matplotlib)
    view = np.array([math.cos(e) * math.cos(a), math.cos(e) * math.sin(a),
                     math.sin(e)])
    right = np.array([-math.sin(a), math.cos(a), 0.0])
    up = np.cross(view, right)
    rot = np.vstack([right, up, view])          # Welt -> Kamera
    light = np.array([-0.3, 0.6, 0.75])
    light /= np.linalg.norm(light)

    meshes = []
    for m, color, dz in parts:
        verts, tris = mesh_arrays(m.translate((0, 0, dz)))
        meshes.append((verts @ rot.T, tris, np.array(
            matplotlib.colors.to_rgb(color))))
    pts = np.vstack([v for v, _, _ in meshes])
    lo, hi = pts[:, :2].min(axis=0), pts[:, :2].max(axis=0)
    scale = (px * 0.9) / (hi - lo).max()
    offset = (np.array([px, px]) - (hi - lo) * scale) / 2

    zbuf = np.full((px, px), -np.inf)
    img = np.ones((px, px, 3))
    nbuf = np.zeros((px, px, 3))
    for verts, tris, base in meshes:
        sv = np.empty_like(verts)
        sv[:, :2] = (verts[:, :2] - lo) * scale + offset
        sv[:, 2] = verts[:, 2]
        tri = verts[tris]
        n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        shade = 0.35 + 0.65 * np.clip(n @ light, 0, 1)
        for t, s, nn in zip(sv[tris], shade, n):
            if nn[2] <= 0:          # Rückseite: nicht sichtbar
                continue
            x0, y0 = np.floor(t[:, :2].min(axis=0)).astype(int)
            x1, y1 = np.ceil(t[:, :2].max(axis=0)).astype(int)
            x0, y0 = max(x0, 0), max(y0, 0)
            x1, y1 = min(x1, px - 1), min(y1, px - 1)
            if x1 < x0 or y1 < y0:
                continue
            xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5,
                                 np.arange(y0, y1 + 1) + 0.5)
            (ax_, ay), (bx, by), (cx, cy) = t[:, :2]
            det = (by - cy) * (ax_ - cx) + (cx - bx) * (ay - cy)
            if abs(det) < 1e-12:
                continue
            l1 = ((by - cy) * (xs - cx) + (cx - bx) * (ys - cy)) / det
            l2 = ((cy - ay) * (xs - cx) + (ax_ - cx) * (ys - cy)) / det
            l3 = 1 - l1 - l2
            inside = (l1 >= -1e-6) & (l2 >= -1e-6) & (l3 >= -1e-6)
            if not inside.any():
                continue
            depth = l1 * t[0, 2] + l2 * t[1, 2] + l3 * t[2, 2]
            region = zbuf[y0:y1 + 1, x0:x1 + 1]
            win = inside & (depth > region)
            region[win] = depth[win]
            img[y0:y1 + 1, x0:x1 + 1][win] = np.clip(base * s, 0, 1)
            nbuf[y0:y1 + 1, x0:x1 + 1][win] = nn

    # Kanten: Sprünge in Tiefe oder Normalen
    filled = np.isfinite(zbuf)
    z = np.where(filled, zbuf, zbuf[filled].min() - 50)
    edge = np.zeros((px, px), bool)
    for axis in (0, 1):
        dz_ = np.abs(np.diff(z, axis=axis))
        dn = 1 - np.sum(nbuf * np.roll(nbuf, -1, axis=axis), axis=2)
        dn = np.delete(dn, -1, axis=axis)
        both = np.delete(filled & np.roll(filled, -1, axis=axis), -1, axis=axis)
        either = np.delete(filled | np.roll(filled, -1, axis=axis), -1, axis=axis)
        jump = (both & ((dz_ > 0.6) | (dn > 0.25))) | (either & ~both)
        pad = [(0, 0), (0, 0)]
        pad[axis] = (0, 1)
        edge |= np.pad(jump, pad)
    img[edge] = img[edge] * 0.35

    fig = plt.figure(figsize=(6, 6), dpi=150)
    ax = fig.add_axes([0, 0, 1, 0.94])
    ax.imshow(img[::-1])
    ax.set_axis_off()
    if title:
        fig.suptitle(title, fontsize=11)
    fig.savefig(path, bbox_inches="tight")
    plt.close(fig)


def plan(speaker, path):
    """Draufsicht mit Bauteilen und Massen."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Circle, Rectangle

    fig, ax = plt.subplots(figsize=(9, 6.5), dpi=150)
    outline = outer_body(speaker).slice(H - 2).to_polygons()
    for poly in outline:
        p = np.vstack([poly, poly[:1]])
        ax.plot(p[:, 0], p[:, 1], color="#0F1F17", lw=2)
    ring, _ = eyelet(speaker)
    for poly in ring.slice(lobe_bottom_z(speaker) + 2).to_polygons():
        p = np.vstack([poly, poly[:1]])
        ax.plot(p[:, 0], p[:, 1], color="#0F1F17", lw=1)
    ax.add_patch(Circle((0, 0), DISP_D / 2, fc="#C6F26B", ec="#15803D",
                        alpha=0.6, label="Display Ø48"))
    ax.add_patch(Rectangle((-BAT[0] / 2, -BAT[1] / 2), BAT[0], BAT[1],
                           fc="none", ec="#5B665F", ls="--",
                           label="Akku darunter 30×42×10"))
    ax.add_patch(Rectangle((ANT_X_FAR + CLEAR, -ANT[1] / 2), ANT[0], ANT[1],
                           fc="#E5E7E6", ec="#15803D",
                           label="GPS-Antenne 27×27×10"))
    if speaker:
        ax.add_patch(Rectangle((LOBE_CX - SPK[0] / 2, -SPK[1] / 2), SPK[0],
                               SPK[1], fc="none", ec="black", ls=":",
                               label="Lautsprecher darunter 20×30×6"))
    for name, angle in (("PWR", ANGLE_PWR), ("BOOT", ANGLE_BOOT),
                        ("USB-C", ANGLE_USB)):
        a = math.radians(angle)
        x, y = (R_OUT + 4) * math.cos(a), (R_OUT + 4) * math.sin(a)
        ax.annotate(name, (R_OUT * math.cos(a), R_OUT * math.sin(a)),
                    (x, y), ha="center", va="center", fontsize=9,
                    arrowprops=dict(arrowstyle="-", color="#5B665F"))
    for x, y in SCREWS + lobe_screws(speaker):
        ax.plot(x, y, "x", color="#0B5D2E")
    ax.annotate("", (ANT_X_FAR - WALL, -R_OUT - 4), (R_OUT, -R_OUT - 4),
                arrowprops=dict(arrowstyle="<->"))
    length = R_OUT - (ANT_X_FAR - WALL)
    ax.text((R_OUT + ANT_X_FAR - WALL) / 2, -R_OUT - 6.5,
            f"{length:.0f} mm (ohne Öse)", ha="center")
    ax.annotate("", (R_OUT + 3, -R_OUT), (R_OUT + 3, R_OUT),
                arrowprops=dict(arrowstyle="<->"))
    ax.text(R_OUT + 4.5, 0, f"{2 * R_OUT:.0f} mm", rotation=90, va="center")
    ax.set_aspect("equal")
    ax.legend(loc="upper center", fontsize=8, ncol=2, bbox_to_anchor=(0.5, -0.06))
    variant = "mit Lautsprecher" if speaker else "ohne Lautsprecher"
    ax.set_title(f"Draufsicht {variant}, Höhe {H:.1f} mm "
                 f"(x = Schraube M2)", fontsize=10)
    ax.axis("off")
    fig.savefig(path, bbox_inches="tight")
    plt.close(fig)


def main():
    (HERE / "stl").mkdir(exist_ok=True)
    (HERE / "renders").mkdir(exist_ok=True)
    probe = fit_test()
    write_stl(probe, HERE / "stl" / "passprobe_display.stl")
    write_stl(plungers_on_bed(0), HERE / "stl" / "tasten_stoessel.stl")
    render([(probe, "#15803D", 0)], HERE / "renders" / "passprobe.png",
           title="Passprobe (Display, Tasten, USB-C), druckfertig")
    # Detail: Ring von innen mit eingesetzten Stösseln
    ring = shell(False) ^ box(-30, 30, -30, 30, Z_MOD_BOT - 3.0, H + 1)
    seated = [(ring, "#15803D", 0)] + [(plunger(a), "#C6F26B", 0)
                                       for a in (ANGLE_PWR, ANGLE_BOOT)]
    render(seated, HERE / "renders" / "tasten_eingesetzt.png",
           elev=-35, azim=-90, title="Stössel eingesetzt (von innen/unten)")
    for speaker in (False, True):
        tag = "mit_lautsprecher" if speaker else "ohne_lautsprecher"
        s, l = shell(speaker), lid(speaker)
        for name, part in (("schale", s), ("deckel", l)):
            assert part.status().name == "NoError", part.status()
            write_stl(part, HERE / "stl" / f"{name}_{tag}.stl")
            print(f"{name}_{tag}: {part.volume() / 1000:.1f} cm³, "
                  f"{part.num_tri()} Dreiecke")
        d = dummies(speaker)
        colors = {"Display + Board": "#1f2a24", "Akku 1500 mAh": "#c9ccd1",
                  "GPS-Antenne": "#7fb069", "Lautsprecher": "#333333"}
        render([(s, "#15803D", 0)], HERE / "renders" / f"{tag}_oben.png",
               title=f"Schale {tag.replace('_', ' ')}")
        render([(s, "#15803D", 0), (l, "#0B5D2E", 0)],
               HERE / "renders" / f"{tag}_unten.png", elev=-30, azim=-60,
               title="Unterseite mit Bandkanal")
        exploded = [(s, "#15803D", 30), (l, "#0B5D2E", -22)]
        exploded += [(m, colors[k], 4 if k == "Display + Board" else 0)
                     for k, m in d.items()]
        render(exploded, HERE / "renders" / f"{tag}_explosion.png",
               elev=22, azim=-55, title="Explosionsansicht")
        plan(speaker, HERE / "renders" / f"{tag}_draufsicht.png")


if __name__ == "__main__":
    main()
