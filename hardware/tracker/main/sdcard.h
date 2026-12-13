// Test der microSD-Karte.
#pragma once

#include <stddef.h>

// Bindet die Karte ein, schreibt und liest eine Testdatei.
// Schreibt eine kurze Zusammenfassung nach summary.
void sdcard_test(char *summary, size_t size);
