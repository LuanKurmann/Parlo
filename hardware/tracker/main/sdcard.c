// microSD-Karte testen.
//
// Die Karte hängt im "1-Bit-SDMMC"-Modus am Chip (eine Datenleitung).
// ESP-IDF bindet sie als Ordner ein (hier /sdcard), danach geht alles
// mit den normalen C-Dateifunktionen fopen, fprintf, fgets ...

#include "sdcard.h"

#include <stdio.h>
#include <string.h>

#include "bsp/esp-bsp.h"
#include "esp_log.h"
#include "sdmmc_cmd.h"

static const char *TAG = "sdcard";

#define TEST_FILE BSP_SD_MOUNT_POINT "/parlo.txt"

void sdcard_test(char *summary, size_t size)
{
    esp_err_t err = bsp_sdcard_mount();
    if (err != ESP_OK) {
        ESP_LOGE(TAG, "Einbinden fehlgeschlagen: %s", esp_err_to_name(err));
        snprintf(summary, size, "SD: Fehler");
        return;
    }

    // Name, Typ, Grösse, Geschwindigkeit ins Protokoll
    sdmmc_card_print_info(stdout, bsp_sdcard);
    uint64_t megabytes = (uint64_t)bsp_sdcard->csd.capacity *
                         bsp_sdcard->csd.sector_size / (1024 * 1024);

    // Schreiben ...
    FILE *file = fopen(TEST_FILE, "w");
    if (file == NULL) {
        ESP_LOGE(TAG, "Datei konnte nicht angelegt werden");
        snprintf(summary, size, "SD %llu MB, schreiben geht nicht", megabytes);
        return;
    }
    fprintf(file, "Hoi vom Parlo Tracker\n");
    fclose(file);

    // ... und wieder lesen
    char line[64] = "";
    file = fopen(TEST_FILE, "r");
    if (file != NULL) {
        fgets(line, sizeof line, file);
        fclose(file);
    }
    bool ok = strcmp(line, "Hoi vom Parlo Tracker\n") == 0;
    ESP_LOGI(TAG, "Testdatei gelesen: %s", ok ? "stimmt" : "falsch");

    snprintf(summary, size, "SD %llu GB  %s", megabytes / 1024, ok ? "ok" : "Fehler");
}
