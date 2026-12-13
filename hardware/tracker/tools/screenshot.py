"""Bildschirmfoto vom Tracker (Diagnose-Version, idf.py -DSCREENSHOT=1 build).

    python screenshot.py /dev/cu.usbmodem1101 bild.png

Schickt "shot" über USB; der Tracker antwortet mit dem Bildschirm als
Hex-Zeilen (RGB565). Daraus wird ein PNG, nur mit Pythons Bordmitteln.
"""

import struct
import sys
import time
import zlib

import serial  # pyserial (bei esptool dabei)


def png(path, width, height, rows):
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    raw = b"".join(b"\0" + rows[y] for y in range(height))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 6)))
        f.write(chunk(b"IEND", b""))


def rgb565_to_rgb(data):
    out = bytearray()
    for i in range(0, len(data), 2):
        v = data[i] | data[i + 1] << 8  # niedrigstes Byte zuerst
        r, g, b = v >> 11, (v >> 5) & 0x3F, v & 0x1F
        out += bytes((r << 3 | r >> 2, g << 2 | g >> 4, b << 3 | b >> 2))
    return bytes(out)


def main(port, path):
    s = serial.Serial(port, 115200, timeout=1)
    s.reset_input_buffer()
    s.write(b"shot\n")
    size, rows, deadline = None, {}, time.time() + 30
    while time.time() < deadline:
        line = s.readline().decode(errors="replace").strip()
        if line.startswith("SHOT ERROR"):
            sys.exit(line)
        if line.startswith("SHOT END"):
            break
        if line.startswith("SHOT "):
            size = tuple(int(x) for x in line.split()[1:3])
        elif line.startswith("R") and size:
            y, _, hexdata = line[1:].partition(" ")
            if y.isdigit() and len(hexdata) == size[0] * 4:
                rows[int(y)] = rgb565_to_rgb(bytes.fromhex(hexdata))
    if not size or len(rows) != size[1]:
        sys.exit(f"Unvollständig: {len(rows)} Zeilen")
    png(path, size[0], size[1], rows)
    print("Gespeichert:", path)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
