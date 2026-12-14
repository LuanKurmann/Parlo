// GPS-Modul LC76G (Quectel) am I2C-Bus des Boards.
#pragma once

#include <stdbool.h>

// Letzter bekannter Stand des GPS.
typedef struct {
    bool fix;          // true, sobald eine gültige Position vorliegt
    int satellites;    // Anzahl genutzter Satelliten
    int in_view;       // Anzahl sichtbarer Satelliten (alle Systeme)
    double latitude;   // Breite in Grad (Norden positiv)
    double longitude;  // Länge in Grad (Osten positiv)
    bool responding;   // true, sobald das Modul überhaupt Daten liefert
    char utc[21];      // Datum und Zeit (UTC) "2026-12-14T09:30:00Z", "" = unbekannt
} gps_state_t;

// Startet eine Task, die das GPS jede Sekunde abfragt.
// on_update wird nach jeder Abfrage aufgerufen (in der GPS-Task!).
// Ganz am Anfang von app_main aufrufen, vor allem anderen am I2C-Bus:
// Bringt eine vom letzten Lauf angefangene Übertragung des GPS zu Ende.
void gps_flush_bus(void);

// GPS starten (eigene Task, fragt alle 500 ms ab).
void gps_start(void);

// Aktuellen Stand kopieren (z. B. für Bluetooth).
void gps_get_state(gps_state_t *out);

#ifdef SCREENSHOT
// Diagnose: Position vortäuschen (on) bzw. wieder echtes GPS (off).
void gps_simulate(bool on, double lat, double lon);
#endif

// Wer bei jeder neuen Meldung informiert werden will (z. B. die Anzeige).
void gps_set_callback(void (*on_update)(const gps_state_t *state));
