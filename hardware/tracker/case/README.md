# Gehäuse Parlo Tracker

Parametrisches 3D-Modell, erzeugt mit Python (manifold3d). Alle Masse stehen
oben in `case.py` und lassen sich dort anpassen.

```sh
python3 -m venv .venv && .venv/bin/pip install manifold3d numpy matplotlib
.venv/bin/python case.py
```

Ergebnis: `stl/` (zum Drucken) und `renders/` (Vorschau).

## Teile

| Datei | Was |
|---|---|
| `passprobe_display.stl` | nur der Display-Ring plus die zwei Tasten-Stössel, schon umgedreht und druckfertig: zuerst drucken, Passung von Display, Tasten und USB-C prüfen (ca. 15 min) |
| `tasten_stoessel.stl` | die zwei Tasten-Stössel allein (für die ganze Schale), stehend, Spitze unten |
| `schale_*.stl` | Oberteil, **verkehrt herum** drucken (Display-Seite aufs Bett), ohne Stützen |
| `deckel_*.stl` | Unterteil, Innenseite nach oben drucken |

Je 4 Schrauben M2×6 (Lautsprecher-Variante: 6), direkt in die 1.7-mm-Löcher
der Dome geschraubt.

## Druck

PETG oder ASA (PLA wird im Auto in der Sonne weich), 0.2 mm Schicht,
4 Wände, 20 % Füllung. Über der GPS-Antenne nur 1.2 mm Kunststoff und
**kein Metall/keine Carbon-Füllung**, sonst leidet der Empfang.

## Zusammenbau

1. Antenne (Keramik nach oben) durch den Display-Raum seitlich in die Nase schieben.
2. Die zwei Tasten-Stössel von innen in die Löcher stecken (Kragen innen).
3. Display-Modul einsetzen, Glas nach unten, es hält Antenne und Stössel.
4. Akku (mit dünnem Schaumstoff oder Klebepad) auf die Board-Rückseite.
5. Lautsprecher-Variante: Lautsprecher unter die Antenne in die Nase.
6. Deckel aufschrauben, Klettband (20 mm) durch den Kanal fädeln.

## Vor dem Drucken nachmessen

`ANGLE_PWR`, `ANGLE_BOOT`, `ANGLE_USB` (Lage am Rand), `BTN_Z_…`/`USB_Z_…`
(Höhe ab Board-Rückseite), `MODULE_H` (Glas bis höchstes Bauteil hinten,
inkl. Stiftleiste). Stössel zu locker oder drückt dauernd: `PLG_TIP_R`
(wie weit die Spitze nach innen reicht) anpassen.
