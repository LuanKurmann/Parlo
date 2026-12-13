// Anzeige des Trackers (rundes AMOLED, 466 × 466 Pixel), im Stil der App:
// Schrift Plus Jakarta Sans, Parlo-Grün und Limette auf Schwarz (schwarze
// Pixel brauchen bei AMOLED keinen Strom).
//
// Zwei Ansichten:
// - Start: "Parlo", GPS-Zustand, Hinweis zum Platz übertragen.
// - Platz: Loch, Par, gross die Distanz zur Grün-Mitte, vorne/hinten,
//   aussen ein Ring, der zeigt, wie weit die Runde ist.
//
// Alle Funktionen sperren das Display selbst; aufrufbar aus jeder Task.
#pragma once

#include <stdbool.h>

#include "battery.h"
#include "course.h"
#include "gps.h"

void ui_init(void);
void ui_update(const gps_state_t *gps, const course_view_t *course);
void ui_set_battery(const battery_state_t *battery);

// Kurze Meldung unten ("Verbunden", "Update 42 %" ...). Verschwindet nach
// ein paar Sekunden von selbst, ausser während einer Übertragung.
void ui_set_message(const char *text);

// SD-Karte nicht lesbar: Hinweis auf dem Startbildschirm.
void ui_set_storage_ok(bool ok);

#ifdef SCREENSHOT
// Diagnose: wartet auf "shot" über USB und schickt dann ein Bildschirmfoto
// (tools/screenshot.py).
void ui_start_screenshot_service(void);

// Befehle "demo" (Position auf dem Fairway vortäuschen), "live", "home"
// (Startbildschirm erzwingen), "next" (nächstes Loch).
bool ui_demo_mode(void);
bool ui_force_home(void);
#endif
