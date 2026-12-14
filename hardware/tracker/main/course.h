// Golfplätze auf dem Tracker: von der App per Bluetooth geschickt, auf der
// SD-Karte gespeichert (/sdcard/courses/). Im Home wählt man einen und
// startet eine Runde; dann zeigt der Tracker Loch, Par und Distanzen zum
// Grün. active.txt merkt sich die laufende Runde samt Loch.
//
// Format (JSON, von der App erzeugt, lib/tracker/tracker_course.dart):
//   {"v":1, "id":"…", "name":"Golfpark Moossee", "layout":"Championship",
//    "c":[["driver","Driver",210], …],   (Bag, vom längsten zum kürzesten)
//    "holes":[{"n":1, "p":4, "t":[lat,lon], "g":[lat,lon],
//              "o":[[lat,lon], …]}, …]}
//   t = Abschlag, g = Grün-Mitte, o = Grün-Umriss (vereinfacht). Fehlt
//   g, kennt man für das Loch keine Distanz.
#pragma once

#include <stdbool.h>
#include <stddef.h>

// Liest die Plätze auf der SD-Karte und setzt eine Runde fort, die beim
// Ausschalten lief. on_change wird nach jedem Wechsel (Liste, Runde, Loch)
// aufgerufen, aus der Task, die den Wechsel auslöst.
void course_init(void (*on_change)(void));

// Prüft einen empfangenen Platz und speichert ihn (erscheint in der Liste,
// startet aber keine Runde). NULL = gut, sonst ein kurzer Fehlertext
// ("json", "sd" ...).
const char *course_store(const char *json, size_t length);

// Schläger aus dem Bag der App, mit dem Platz geschickt ("c" im JSON)
#define COURSE_MAX_CLUBS 16

// Namen der Schläger der laufenden Runde (vom längsten zum kürzesten);
// Anzahl, 0 = der Platz kam ohne Schläger (dann keine Auswahl).
int course_clubs(char names[][24], int max);

// Vorschlag für einen Schlag von hier: Index des Schlägers, dessen
// Distanz am besten zum Rest bis zum Grün passt (-1 = keiner).
int course_suggest_club(double lat, double lon);

// Schläger für den letzten Schlag auf diesem Loch setzen (-1 = keiner).
void course_set_last_club(int club);

// Ein gespeicherter Platz, für die Liste im Home.
#define COURSE_MAX_ENTRIES 40
typedef struct {
    char file[16];   // Dateiname auf der SD-Karte, z. B. "C1A2B3C4.JSN"
    char name[64];
    int hole_count;
} course_entry_t;

// Kopiert die Liste nach out (höchstens max). version ändert sich bei jeder
// neuen Liste, damit die Anzeige nur dann neu aufbaut.
int course_list(course_entry_t *out, int max, int *version);

// Runde auf dem Platz in file starten (Loch 1) bzw. beenden (zurück ins Home).
bool course_start(const char *file);
void course_stop(void);

// Fertige Runden (R0001.TXT …) für die App: Namen der noch nicht
// übertragenen ("R0001"), ein Stück einer Datei ab offset (Länge, -1 =
// Fehler; total = ganze Grösse) und nach dem Empfang als übertragen
// markieren (wird S0001.TXT, bleibt als Sicherung liegen).
int course_unsent_rounds(char names[][8], int max);
int course_read_round(const char *name, long offset, char *out, int max, long *total);
bool course_round_sent(const char *name);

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
    int shots;             // Schläge auf diesem Loch
    int last_shot;         // Meter von der letzten Schlagstelle bis hier, -1 = keine
    int putts;             // Putts auf diesem Loch
    bool green_mode;       // auf dem Grün: Putts zählen statt Schläge
    bool green_dismissed;  // "Nicht putten" gewählt, noch nahe am Grün
    bool ball_marked;      // Ball auf dem Grün markiert: jetzt zählen Putts
} course_view_t;

// Schlag an dieser Stelle auf dem aktuellen Loch. Gibt die Zahl der
// Schläge auf dem Loch zurück, 0 = keine Runde oder voll.
int course_mark_shot(double lat, double lon);

// Letzten Schlag auf dem aktuellen Loch löschen. false = keiner da.
bool course_undo_shot(void);

// Auf dem Grün: zuerst die Lage des Balls markieren (= bis hier geschlagen,
// fix = false ohne GPS), danach zählt course_add_putt die Putts (neue Zahl,
// -1 = noch nicht markiert). course_undo_green löscht den letzten Putt (1)
// oder sonst die Markierung (2); 0 = nichts zu löschen.
bool course_mark_ball(double lat, double lon, bool fix);
int course_add_putt(void);
int course_undo_green(void);

// Putten von Hand, z. B. wenn das GPS das Grün nicht erkennt. Bleibt an,
// bis "Nicht putten" oder ein anderes Loch.
void course_enter_green(void);

// "Nicht putten": Grün-Modus aus, bis man das Grün verlassen hat.
void course_dismiss_green(void);

#ifdef SCREENSHOT
// Diagnose: Punkt auf der Spiellinie des aktuellen Lochs (Demo-Modus).
bool course_demo_position(double *lat, double *lon);
// Diagnose über USB: "S {json}" mit Loch und Schlägen, "C {json}" = Platz.
void course_print_state(void);
void course_print_active_json(void);
#endif

// Stand für die Position lat/lon (fix = GPS hat eine Position).
void course_view(double lat, double lon, bool fix, course_view_t *out);
