"""Parlo Tracker über Bluetooth testen, ohne App.

    python ble_tool.py info                 # Version und 5 s Status
    python ble_tool.py update firmware.bin  # Firmware per Bluetooth schicken
    python ble_tool.py course platz.json    # Platz schicken (JSON wie von der App)
    python ble_tool.py rounds [--sent]      # fertige Runden holen (wie die App),
                                            # mit --sent als übertragen melden

Braucht das Paket "bleak" (pip install bleak). Macht dasselbe wie später
die App, siehe main/tracker_ble.h für die Kanäle.
"""

import asyncio
import json
import struct
import sys
import time

from bleak import BleakClient, BleakScanner

SERVICE = "9f3c0001-2b6d-4e1a-9c55-7061726c6f00"
INFO = "9f3c0002-2b6d-4e1a-9c55-7061726c6f00"
STATUS = "9f3c0003-2b6d-4e1a-9c55-7061726c6f00"
OTA_CONTROL = "9f3c0004-2b6d-4e1a-9c55-7061726c6f00"
OTA_DATA = "9f3c0005-2b6d-4e1a-9c55-7061726c6f00"
WINDOW = 32768   # so weit darf der Sender den Quittungen ("ack") voraus sein


async def find_tracker():
    print("Suche Parlo Tracker ...")
    device = await BleakScanner.find_device_by_filter(
        lambda d, adv: SERVICE in [u.lower() for u in adv.service_uuids],
        timeout=15)
    if device is None:
        sys.exit("Kein Tracker gefunden")
    print(f"Gefunden: {device.name} ({device.address})")
    return device


async def info():
    async with BleakClient(await find_tracker()) as client:
        print("Info:", (await client.read_gatt_char(INFO)).decode())
        print("Status:", (await client.read_gatt_char(STATUS)).decode())
        await client.start_notify(
            STATUS, lambda _, data: print("Meldung:", data.decode()))
        await asyncio.sleep(5)


async def update(path, command="begin"):
    firmware = open(path, "rb").read()
    async with BleakClient(await find_tracker()) as client:
        before = json.loads(await client.read_gatt_char(INFO))["fw"]
        print(f"Version auf dem Tracker: {before}, schicke {len(firmware)} Bytes")

        answers = asyncio.Queue()
        acked = 0
        resend_from = None
        resends = 0
        ack_event = asyncio.Event()

        def on_control(_, data):
            nonlocal acked, resend_from, resends
            text = data.decode()
            if text.startswith("ack "):
                acked = int(text[4:])
                ack_event.set()
            elif text.startswith("resend "):
                resend_from = int(text[7:])
                resends += 1
                ack_event.set()
            else:
                answers.put_nowait(text)

        await client.start_notify(OTA_CONTROL, on_control)

        await client.write_gatt_char(OTA_CONTROL, f"{command} {len(firmware)}".encode(),
                                     response=True)
        answer = await asyncio.wait_for(answers.get(), 10)
        if answer != "ready":
            sys.exit(f"Tracker sagt: {answer}")

        # Stückgrösse: ausgehandelte MTU minus 3 Bytes Kopf minus 4 Bytes Position
        chunk = min(client.mtu_size - 3, 512) - 4
        print(f"  Stückgrösse {chunk} Bytes")
        start = time.time()
        offset = 0
        last_print = 0
        # Bis der Tracker alles quittiert hat (auch das letzte Stück kann
        # verloren gehen, dann kommt "resend" oder nichts mehr)
        while acked < len(firmware):
            if resend_from is not None:
                offset, resend_from = resend_from, None
                acked = max(acked, offset)
            # Höchstens WINDOW Bytes den Quittungen voraus; am Ende auf die
            # Schlussquittung warten
            if offset - acked > WINDOW or offset >= len(firmware):
                ack_event.clear()
                try:
                    await asyncio.wait_for(ack_event.wait(), 2)
                except asyncio.TimeoutError:
                    offset = acked   # nichts mehr gehört: ab letzter Quittung neu
                continue
            piece = firmware[offset:offset + chunk]
            await client.write_gatt_char(OTA_DATA, struct.pack("<I", offset) + piece,
                                         response=False)
            offset += len(piece)
            if time.time() - last_print > 10:
                last_print = time.time()
                speed = offset / max(time.time() - start, 0.001) / 1024
                print(f"  {offset * 100 // len(firmware)} %  ({speed:.1f} KB/s)")
            if not answers.empty():
                sys.exit(f"Tracker sagt: {answers.get_nowait()}")
        print(f"  Wiederholungen: {resends}")

        await client.write_gatt_char(OTA_CONTROL, b"end", response=True)
        answer = await asyncio.wait_for(answers.get(), 20)
        print(f"Antwort: {answer}, Dauer {time.time() - start:.0f} s")
        if answer != "ok":
            sys.exit(1)
    if command == "course":
        return   # Platz: kein Neustart

    print("Tracker startet neu, prüfe Version ...")
    await asyncio.sleep(8)
    async with BleakClient(await find_tracker()) as client:
        print("Neue Version:", json.loads(await client.read_gatt_char(INFO))["fw"])


async def rounds(mark_sent):
    async with BleakClient(await find_tracker()) as client:
        answers = asyncio.Queue()
        await client.start_notify(OTA_CONTROL, lambda _, d: answers.put_nowait(d.decode()))

        async def ask(command, prefix):
            await client.write_gatt_char(OTA_CONTROL, command.encode(), response=True)
            while True:
                text = await asyncio.wait_for(answers.get(), 5)
                if text.startswith(prefix) or text.startswith("error"):
                    return text

        names = (await ask("rounds", "rounds")).split()[1:]
        print("Runden:", names or "keine")
        for name in names:
            text, offset = "", 0
            while True:
                prefix = f"part {name} {offset} "
                answer = await ask(f"get {name} {offset}", prefix)
                total, _, part = answer[len(prefix):].partition(" ")
                text += part
                offset += len(part)
                if offset >= int(total) or not part:
                    break
            print(f"--- {name} ({len(text)} Bytes) ---")
            print(text)
            if mark_sent:
                print(await ask(f"sent {name}", "sent"))


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "info":
        asyncio.run(info())
    elif len(sys.argv) >= 2 and sys.argv[1] == "rounds":
        asyncio.run(rounds("--sent" in sys.argv))
    elif len(sys.argv) == 3 and sys.argv[1] == "course":
        asyncio.run(update(sys.argv[2], "course"))
    elif len(sys.argv) == 3 and sys.argv[1] == "update":
        asyncio.run(update(sys.argv[2]))
    else:
        print(__doc__)
