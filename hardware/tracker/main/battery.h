// Akku-Zustand vom Power-Chip AXP2101.
#pragma once

#include <stdbool.h>

typedef struct {
    bool present;      // Akku erkannt
    bool usb_power;    // USB-Strom vorhanden
    bool charging;     // wird gerade geladen
    int millivolts;    // Akkuspannung
    int percent;       // Ladestand laut Power-Chip (0–100)
} battery_state_t;

// Verbindet sich mit dem AXP2101. Einmal beim Start aufrufen.
void battery_init(void);

// Prüft Ladestrom und Ladeschlussspannung und stellt sie sicher ein:
// höchstens max_charge_ma Ladestrom, höchstens 4,2 V.
void battery_setup_charging(int max_charge_ma);

// Liest den aktuellen Zustand. Gibt false zurück, wenn das Lesen scheitert.
bool battery_read(battery_state_t *state);
