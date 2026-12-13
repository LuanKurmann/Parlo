"""Erzeugt die Musik für das Vorschauvideo: fröhlich, kurz, lizenzfrei.

    python3 tool/marketing/make_music.py <dauer_in_s> <ausgabe.wav>

Alles wird hier per Formel erzeugt (kein Sample, keine fremde Musik), es
gibt also keine Lizenzfragen. Nur Python-Standardbibliothek.

Aufbau, 120 Schläge pro Minute, Akkorde C – G – Am – F:
- Beat: Bassdrum (abfallender Sinus), Klatscher und Hi-Hat (Rauschen)
- Bass: Grundton der Akkorde
- Arpeggio: Akkordtöne in Achteln, kurz ausklingend wie eine Marimba
- Melodie gepfiffen (passend zu Pfiff): Sinus mit leichtem Vibrato
"""

import math
import random
import struct
import sys
import wave
from array import array

RATE = 44100
BPM = 120
BEAT = 60 / BPM
BAR = 4 * BEAT

random.seed(3)  # Rauschen jedes Mal gleich: gleiches Ergebnis bei jedem Lauf


def midi(note):
    """MIDI-Notennummer -> Frequenz in Hz (69 = A4 = 440 Hz)."""
    return 440 * 2 ** ((note - 69) / 12)


# Akkorde als MIDI-Noten (C4 = 60): Grundton für den Bass, Töne fürs Arpeggio.
CHORDS = [
    (48, [60, 64, 67, 72]),  # C
    (43, [59, 62, 67, 71]),  # G
    (45, [57, 60, 64, 69]),  # Am
    (41, [57, 60, 65, 69]),  # F
]

# Gepfiffene Melodie: (Takt-Position in Schlägen, Note, Länge in Schlägen)
# über 4 Takte (16 Schläge), danach wiederholt mit Abschluss.
MELODY = [
    (0, 76, 1), (1, 79, 1), (2, 84, 1.5), (3.5, 83, 0.5),
    (4, 79, 1), (5, 74, 1), (6, 79, 2),
    (8, 76, 1), (9, 72, 1), (10, 76, 1), (11, 81, 1),
    (12, 77, 1), (13, 76, 0.5), (13.5, 74, 0.5), (14, 72, 2),
]


def main():
    seconds = float(sys.argv[1])
    out = sys.argv[2]
    n = int(seconds * RATE)
    left = array("d", [0.0]) * n
    right = array("d", [0.0]) * n

    def add(start, samples, pan=0.0, gain=1.0):
        """Mischt [samples] ab Sekunde [start] ein. pan: -1 links, 1 rechts."""
        i0 = int(start * RATE)
        gl = gain * math.cos((pan + 1) * math.pi / 4) * 1.414
        gr = gain * math.sin((pan + 1) * math.pi / 4) * 1.414
        for k, v in enumerate(samples):
            i = i0 + k
            if i >= n:
                break
            left[i] += v * gl
            right[i] += v * gr

    def kick():
        length = int(0.28 * RATE)
        phase = 0.0
        out = []
        for k in range(length):
            t = k / RATE
            f = 45 + 80 * math.exp(-t * 30)  # Tonhöhe fällt schnell
            phase += 2 * math.pi * f / RATE
            out.append(math.sin(phase) * math.exp(-t * 12))
        return out

    def noise(length_s, decay, brightness):
        """Gefiltertes Rauschen. brightness 0..1: 1 = hell (Hi-Hat)."""
        out = []
        prev = 0.0
        for k in range(int(length_s * RATE)):
            t = k / RATE
            x = random.uniform(-1, 1)
            # Einfacher Hochpass: Differenz zum vorigen Wert macht es heller.
            y = x - prev * (1 - brightness)
            prev = x
            out.append(y * math.exp(-t * decay))
        return out

    def tone(freq, length_s, decay, harmonics=((1, 1.0),), attack=0.004):
        out = []
        for k in range(int(length_s * RATE)):
            t = k / RATE
            env = min(1.0, t / attack) * math.exp(-t * decay)
            v = sum(a * math.sin(2 * math.pi * freq * h * t) for h, a in harmonics)
            out.append(v * env)
        return out

    def whistle(freq, length_s):
        """Pfeifton: reiner Sinus, weicher Einsatz, Vibrato, etwas Luft."""
        out = []
        phase = 0.0
        for k in range(int(length_s * RATE)):
            t = k / RATE
            vib = 1 + 0.006 * math.sin(2 * math.pi * 5.5 * t) * min(1, t * 4)
            # Kleiner Gleiter von unten zum Ton, wie beim echten Pfeifen.
            glide = 1 - 0.03 * math.exp(-t * 40)
            phase += 2 * math.pi * freq * vib * glide / RATE
            env = min(1.0, t / 0.03) * min(1.0, (length_s - t) / 0.06)
            breath = random.uniform(-1, 1) * 0.03
            out.append((math.sin(phase) + breath) * max(env, 0.0))
        return out

    kick_s = kick()
    bars = int(seconds / BAR) + 1
    for bar in range(bars):
        t0 = bar * BAR
        root, notes = CHORDS[bar % 4]
        last = t0 + BAR > seconds - 0.5
        for beat in range(4):
            tb = t0 + beat * BEAT
            if beat in (0, 2):
                add(tb, kick_s, gain=0.9)
            if beat in (1, 3) and bar >= 1:
                add(tb, noise(0.18, 22, 0.55), pan=0.1, gain=0.22)  # Klatscher
            if bar >= 1:
                for half in (0, 0.5):  # Hi-Hat in Achteln
                    add(tb + half * BEAT, noise(0.04, 90, 1.0), pan=0.4, gain=0.08)
            # Bass: Grundton, auf "und" eine Oktave höher (hüpfend).
            add(tb, tone(midi(root), BEAT * 0.9, 5, ((1, 1.0), (2, 0.25))),
                gain=0.32)
            add(tb + BEAT / 2,
                tone(midi(root + 12), BEAT * 0.45, 9, ((1, 1.0), (2, 0.2))),
                gain=0.16)
        # Arpeggio in Achteln (Marimba: Grundton plus vierfacher Oberton).
        for step in range(8):
            note = notes[[0, 1, 2, 3, 2, 1, 2, 3][step]] + 12
            add(t0 + step * BEAT / 2,
                tone(midi(note), 0.45, 9, ((1, 1.0), (4, 0.25))),
                pan=-0.35, gain=0.13)
        if last:
            break

    # Melodie ab Takt 2 (nach einem Takt nur Beat und Begleitung).
    start = BAR
    loop = 16 * BEAT
    t = start
    while t < seconds:
        for pos, note, length in MELODY:
            ts = t + pos * BEAT
            if ts + length * BEAT > seconds - 0.3:
                break
            add(ts, whistle(midi(note), length * BEAT * 0.92), pan=0.25,
                gain=0.22)
        t += loop

    # Ein- und Ausblenden, dann sanft begrenzen und normalisieren.
    fade_in, fade_out = int(0.05 * RATE), int(1.6 * RATE)
    for i in range(n):
        g = 1.0
        if i < fade_in:
            g = i / fade_in
        if i > n - fade_out:
            g = min(g, (n - i) / fade_out)
        left[i] = math.tanh(left[i] * 1.1) * g
        right[i] = math.tanh(right[i] * 1.1) * g
    peak = max(max(abs(v) for v in left), max(abs(v) for v in right))
    scale = 0.89 / peak  # etwa -1 dBFS

    with wave.open(out, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for a, b in zip(left, right):
            frames += struct.pack("<hh", int(a * scale * 32767),
                                  int(b * scale * 32767))
        w.writeframes(bytes(frames))


if __name__ == "__main__":
    main()
