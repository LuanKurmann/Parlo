#pragma once

// Bluetooth Low Energy: Der Tracker meldet sich als "Parlo Tracker".
// Das Handy (Parlo-App) verbindet sich, liest Version und Status und
// kann eine neue Firmware schicken (Update "over the air", OTA).
//
// Dienst und Kanäle (UUIDs, gleich wie in der App):
//   Dienst        9f3c0001-2b6d-4e1a-9c55-7061726c6f00
//   Info          9f3c0002-...  lesen: {"fw":"0.1.0"}
//   Status        9f3c0003-...  lesen + jede Sekunde melden (JSON: GPS, Akku,
//                               aktiver Platz "course" und Loch "hole")
//   Update-Steuer 9f3c0004-...  schreiben "begin <Bytes>" (Firmware) oder
//                               "course <Bytes>" (Platz, siehe course.h),
//                               dann "end" oder "abort";
//                               Antworten als Meldung: "ready", "ack <Bytes>"
//                               (alle 16 KB), "resend <Bytes>" (Lücke, ab da
//                               neu schicken), "ok", "error ..."
//   Update-Daten  9f3c0005-...  schreiben ohne Antwort: 4 Bytes Position
//                               (little endian) + Stück der Firmware

#include <stdbool.h>

#include "battery.h"

// Bluetooth starten. on_status bekommt kurze Texte für die Anzeige
// ("Bluetooth bereit", "Verbunden", "Update 42 %" ...).
void tracker_ble_start(void (*on_status)(const char *text));

// Letzten Akku-Stand für die Status-Meldung hinterlegen.
void tracker_ble_set_battery(const battery_state_t *battery);
