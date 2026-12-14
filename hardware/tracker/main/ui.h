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
#include "buttons.h"
#include "course.h"
#include "gps.h"

void ui_init(void);
void ui_update(const gps_state_t *gps, const course_view_t *course);
void ui_set_battery(const battery_state_t *battery);

// Liste der Plätze im Home (aus course_list).
void ui_set_courses(const course_entry_t *entries, int count);

// Taste gedrückt. In der Runde: BOOT = Schlag hier, PWR = letzten Schlag
// löschen (auf dem Grün: Putt / Putt löschen) (bei offener Rückfrage: weiter/beenden). Loch wechseln: wischen. Im Home: BOOT = nächster Platz,
// PWR = Runde starten.
void ui_button(button_t button, const gps_state_t *gps, const course_view_t *view);

// Akku-Warnung über allem (Prozent gross, darunter text). Geht nach 10 s
// oder mit einer Taste weg.
void ui_show_battery_warning(int percent, const char *text);

// Rückfrage "Runde beenden?" zeigen.
void ui_ask_end_round(void);

// Kurze Meldung unten ("Verbunden", "Update 42 %" ...). Verschwindet nach
// ein paar Sekunden von selbst, ausser während einer Übertragung.
void ui_set_message(const char *text);

// SD-Karte nicht lesbar: Hinweis auf dem Startbildschirm.
void ui_set_storage_ok(bool ok);

#ifdef SCREENSHOT
// Diagnose: wartet auf "shot" über USB und schickt dann ein Bildschirmfoto
// (tools/screenshot.py).
void ui_start_screenshot_service(void);

// Befehle "demo" (Position auf dem Fairway vortäuschen), "pos <lat> <lon>",
// "live" (echtes GPS), "state", "coursejson", "swipel"/"swiper", "noputt", "putten", "home"
// (Startbildschirm erzwingen), "next" (nächstes Loch), "boot"/"pwr"
// (Taste), "end" (Rückfrage Runde beenden).
bool ui_force_home(void);
#endif
