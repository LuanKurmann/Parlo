// Töne über den Lautsprecher (Audio-Chip ES8311 und Verstärker).
#pragma once

// Bereitet Audio vor. Einmal beim Start aufrufen.
void sound_init(void);

// Spielt einen Sinuston mit frequency_hz für duration_ms.
// Blockiert, bis der Ton fertig ist.
void sound_beep(int frequency_hz, int duration_ms);
