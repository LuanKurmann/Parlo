"""Befehl an die Diagnose-Version schicken: python tracker_cmd.py <port> demo|live|home|next"""
import sys
import time

import serial

s = serial.Serial(sys.argv[1], 115200, timeout=1)
s.write((sys.argv[2] + "\n").encode())
deadline = time.time() + 3
while time.time() < deadline:
    if s.readline().decode(errors="replace").strip() == f"OK {sys.argv[2]}":
        print("ok")
        break
