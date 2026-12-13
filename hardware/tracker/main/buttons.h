// Die beiden Seitentasten BOOT und PWR.
#pragma once

typedef enum {
    BUTTON_BOOT,
    BUTTON_PWR,
} button_t;

// Startet eine Task, die die Tasten abfragt. on_press wird bei jedem
// Drücken aufgerufen (in der Tasten-Task!).
void buttons_start(void (*on_press)(button_t button));
