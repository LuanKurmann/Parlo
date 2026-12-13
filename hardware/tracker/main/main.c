// Parlo Tracker: GPS, Platz mit Distanzen zum Grün, Bluetooth zur App.
//
// main.c verbindet die Teile: Es startet alles in der richtigen
// Reihenfolge und leitet Ereignisse (neue GPS-Position, Taste, Platz)
// an die Anzeige (ui.c) weiter.

#include "bsp/esp-bsp.h"   // Board-Paket von Waveshare: Display, Touch, I2C ...
#include <string.h>

#include "esp_log.h"
#include "esp_ota_ops.h"
#include "nvs_flash.h"

#include "battery.h"
#include "buttons.h"
#include "course.h"
#include "gps.h"
#include "sdcard.h"
#include "sound.h"
#include "tracker_ble.h"
#include "ui.h"

#include "freertos/FreeRTOS.h"
#include "freertos/task.h"

static const char *TAG = "parlo";

// So lange fragt das GPS allein ab, bevor das Display startet.
#define GPS_HEAD_START_MS 2000

// Anzeige neu füllen: aktueller GPS-Stand plus Platz.
static void refresh(void)
{
    gps_state_t gps;
    gps_get_state(&gps);
    course_view_t view;
#ifdef SCREENSHOT
    // Diagnose: Position auf dem Fairway vortäuschen
    if (ui_demo_mode() && course_demo_position(&gps.latitude, &gps.longitude)) {
        gps.fix = gps.responding = true;
    }
#endif
    course_view(gps.latitude, gps.longitude, gps.fix, &view);
    ui_update(&gps, &view);
}

// Aus der GPS-Task, etwa jede Sekunde.
static void on_gps_update(const gps_state_t *gps)
{
    refresh();
}

// Aus der Bluetooth-Task.
static void on_ble_status(const char *text)
{
    ui_set_message(text);
}

// Aus der Tasten-Task: BOOT = nächstes Loch, PWR = vorheriges.
static void on_button(button_t button)
{
    sound_beep(button == BUTTON_BOOT ? 1320 : 660, 80);
    course_step_hole(button == BUTTON_BOOT ? 1 : -1);
}

void gps_probe_run(void);

void app_main(void)
{
#ifdef GPS_PROBE
    gps_probe_run();
    return;
#endif
    // NVS: kleiner Schlüssel-Wert-Speicher im Flash. Bluetooth legt dort
    // seine Funk-Kalibrierung ab. Ist er beschädigt oder neu aufgeteilt,
    // einmal leeren und neu anlegen.
    esp_err_t nvs = nvs_flash_init();
    if (nvs == ESP_ERR_NVS_NO_FREE_PAGES || nvs == ESP_ERR_NVS_NEW_VERSION_FOUND) {
        ESP_ERROR_CHECK(nvs_flash_erase());
        nvs = nvs_flash_init();
    }
    ESP_ERROR_CHECK(nvs);

    // Zuerst den I2C-Bus fürs GPS aufräumen (siehe gps.h), dann das GPS
    // starten. Es braucht einen Vorsprung: Startet das Display, während
    // das GPS gerade überträgt, gerät es aus dem Tritt.
    gps_flush_bus();
    gps_start();
    vTaskDelay(pdMS_TO_TICKS(GPS_HEAD_START_MS));

    if (bsp_display_start() == NULL) {
        ESP_LOGE(TAG, "Display konnte nicht gestartet werden");
        return;
    }
    ui_init();
    bsp_display_brightness_set(60);

    sound_init();
    sound_beep(880, 120);   // Startton
    buttons_start(on_button);
    battery_init();
    // Dein Akku hat 400 mAh: höchstens halb so viel Ladestrom (200 mA).
    battery_setup_charging(200);

    // Zuerst die SD-Karte (dort liegen die Plätze), dann Bluetooth, damit
    // ein empfangener Platz schon gespeichert werden kann.
    char sd_summary[48];
    sdcard_test(sd_summary, sizeof sd_summary);
    ESP_LOGI(TAG, "%s", sd_summary);
    ui_set_storage_ok(strstr(sd_summary, "ok") != NULL);
    course_init(refresh);

    tracker_ble_start(on_ble_status);
    gps_set_callback(on_gps_update);
    refresh();

#ifdef SCREENSHOT
    ui_start_screenshot_service();
#endif

    // Bis hier gekommen: Diese Firmware läuft. Nach einem Update über
    // Bluetooth bestätigt sie sich damit; sonst würde der ESP beim
    // nächsten Start zur vorherigen Firmware zurückkehren.
    esp_ota_mark_app_valid_cancel_rollback();

    // app_main läuft selbst als Task: Wir nutzen sie, um alle 5 s den Akku zu lesen.
    while (true) {
        battery_state_t bat;
        if (battery_read(&bat)) {
            tracker_ble_set_battery(&bat);
            ui_set_battery(&bat);
        }
        vTaskDelay(pdMS_TO_TICKS(5000));
    }
}
