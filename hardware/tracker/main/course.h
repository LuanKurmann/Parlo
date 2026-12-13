// Golfplätze auf dem Tracker: von der App per Bluetooth geschickt, auf der
// SD-Karte gespeichert (/sdcard/courses/). Einer davon ist "aktiv": für
// den zeigt der Tracker Loch, Par und Distanzen zum Grün.
//
// Format (JSON, von der App erzeugt, lib/tracker/tracker_course.dart):
//   {"v":1, "id":"…", "name":"Golfpark Moossee", "layout":"Championship",
//    "holes":[{"n":1, "p":4, "t":[lat,lon], "g":[lat,lon],
//              "o":[[lat,lon], …]}, …]}
//   t = Abschlag, g = Grün-Mitte, o = Grün-Umriss (vereinfacht). Fehlt
//   g, kennt man für das Loch keine Distanz.
#pragma once

#include <stdbool.h>
#include <stddef.h>

// Liest den zuletzt aktiven Platz von der SD-Karte (falls vorhanden).
// on_change wird nach jedem Wechsel von Platz oder Loch aufgerufen (aus
// der Task, die den Wechsel auslöst).
void course_init(void (*on_change)(void));

// Prüft einen empfangenen Platz, speichert ihn und macht ihn aktiv (Loch 1).
// NULL = gut, sonst ein kurzer Fehlertext ("json", "sd" ...).
const char *course_store(const char *json, size_t length);

// Nächstes (+1) oder vorheriges (-1) Loch, rundherum.
void course_step_hole(int delta);

// Was die Anzeige braucht.
typedef struct {
    bool active;           // gibt es einen aktiven Platz?
    char name[64];
    int hole_number;       // 1..18
    int hole_count;
    int par;               // 0 = unbekannt
    bool has_green;        // Distanz berechenbar?
    bool has_distance;     // has_green und GPS-Fix
    int front, center, back;   // Meter; front/back = -1 ohne Umriss
} course_view_t;

#ifdef SCREENSHOT
// Diagnose: Punkt auf der Spiellinie des aktuellen Lochs (Demo-Modus).
bool course_demo_position(double *lat, double *lon);
#endif

// Stand für die Position lat/lon (fix = GPS hat eine Position).
void course_view(double lat, double lon, bool fix, course_view_t *out);
