// Parlo Tracker, Schritt 3–6: GPS, Tasten, Lautsprecher, Akku und SD-Karte testen.
// Zeigt, ob das GPS-Modul antwortet, wie viele Satelliten es nutzt
// und, sobald es einen Fix hat, die Position.

#include "bsp/esp-bsp.h"   // Board-Paket von Waveshare: Display, Touch, I2C ...
#include "esp_log.h"
#include "lvgl.h"          // Grafikbibliothek
#include "gps.h"
#include "sound.h"
#include "buttons.h"
#include "battery.h"
#include "sdcard.h"

#include "freertos/FreeRTOS.h"
#include "freertos/task.h"

static const char *TAG = "parlo";

// Farben aus der App (CLAUDE.md)
#define PARLO_GREEN 0x15803D
#define PARLO_LIME  0xC6F26B
#define PARLO_GREY  0x5B665F

// Für bsp_display_lock: so lange warten, bis die Sperre frei ist.
// (0 hiesse "gar nicht warten" und schlägt fehl, wenn LVGL gerade zeichnet.)
#define DISPLAY_WAIT_FOREVER ((uint32_t)-1)

// So lange fragt das GPS allein ab, bevor das Display startet.
#define GPS_HEAD_START_MS 2000

static lv_obj_t *status_label;
static lv_obj_t *sats_label;
static lv_obj_t *sats_caption;
static lv_obj_t *position_label;
static lv_obj_t *buttons_label;
static lv_obj_t *battery_label;
static lv_obj_t *sd_label;
static int boot_presses = 0;
static int pwr_presses = 0;

// Wird von der GPS-Task aufgerufen, nicht von LVGL. Darum hier selbst
// sperren, bevor wir Labels ändern.
static void on_gps_update(const gps_state_t *gps)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);

    if (!gps->responding) {
        lv_label_set_text(status_label, "Warte auf Modul");
        lv_obj_set_style_text_color(status_label, lv_color_hex(PARLO_GREY), 0);
    } else if (!gps->fix) {
        lv_label_set_text(status_label, "Suche Satelliten");
        lv_obj_set_style_text_color(status_label, lv_color_hex(PARLO_GREY), 0);
    } else {
        lv_label_set_text(status_label, "Position gefunden");
        lv_obj_set_style_text_color(status_label, lv_color_hex(PARLO_LIME), 0);
    }

    lv_label_set_text_fmt(sats_label, "%d", gps->in_view);
    lv_label_set_text_fmt(sats_caption, "in Sicht, %d genutzt", gps->satellites);

    if (gps->fix) {
        // LVGL formatiert ohne Kommazahlen (%f), darum selbst vorbereiten.
        char text[48];
        snprintf(text, sizeof text, "%.5f N\n%.5f E", gps->latitude, gps->longitude);
        lv_label_set_text(position_label, text);
    } else {
        lv_label_set_text(position_label, "-");
    }

    bsp_display_unlock();
}

// Wird von der Tasten-Task aufgerufen.
static void on_button(button_t button)
{
    if (button == BUTTON_BOOT) {
        boot_presses++;
    } else {
        pwr_presses++;
    }

    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_label_set_text_fmt(buttons_label, "BOOT %d   PWR %d", boot_presses, pwr_presses);
    bsp_display_unlock();

    // BOOT hoher Ton, PWR tiefer Ton
    sound_beep(button == BUTTON_BOOT ? 1320 : 660, 150);
}

void gps_probe_run(void);

void app_main(void)
{
#ifdef GPS_PROBE
    gps_probe_run();
    return;
#endif
    // Zuerst den I2C-Bus fürs GPS aufräumen (siehe gps.h), dann das GPS
    // starten. Es braucht einen Vorsprung: Startet das Display, während
    // das GPS gerade überträgt, gerät es aus dem Tritt.
    gps_flush_bus();
    gps_start();
    vTaskDelay(pdMS_TO_TICKS(GPS_HEAD_START_MS));

    lv_display_t *display = bsp_display_start();
    if (display == NULL) {
        ESP_LOGE(TAG, "Display konnte nicht gestartet werden");
        return;
    }

    bsp_display_lock(DISPLAY_WAIT_FOREVER);

    lv_obj_t *screen = lv_screen_active();
    lv_obj_set_style_bg_color(screen, lv_color_black(), 0);
    lv_obj_set_scrollable(screen, false);

    lv_obj_t *title = lv_label_create(screen);
    lv_label_set_text(title, "GPS");
    lv_obj_set_style_text_color(title, lv_color_hex(PARLO_GREEN), 0);
    lv_obj_align(title, LV_ALIGN_TOP_MID, 0, 70);

    status_label = lv_label_create(screen);
    lv_label_set_text(status_label, "Starte");
    lv_obj_set_style_text_color(status_label, lv_color_hex(PARLO_GREY), 0);
    lv_obj_align(status_label, LV_ALIGN_CENTER, 0, -80);

    sats_label = lv_label_create(screen);
    lv_label_set_text(sats_label, "0");
    lv_obj_set_style_text_font(sats_label, &lv_font_montserrat_48, 0);
    lv_obj_set_style_text_color(sats_label, lv_color_hex(PARLO_LIME), 0);
    lv_obj_align(sats_label, LV_ALIGN_CENTER, 0, -20);

    sats_caption = lv_label_create(screen);
    lv_label_set_text(sats_caption, "in Sicht");
    lv_obj_set_style_text_color(sats_caption, lv_color_hex(PARLO_GREY), 0);
    lv_obj_align(sats_caption, LV_ALIGN_CENTER, 0, 20);

    position_label = lv_label_create(screen);
    lv_label_set_text(position_label, "-");
    lv_obj_set_style_text_align(position_label, LV_TEXT_ALIGN_CENTER, 0);
    lv_obj_set_style_text_color(position_label, lv_color_white(), 0);
    lv_obj_align(position_label, LV_ALIGN_CENTER, 0, 80);

    battery_label = lv_label_create(screen);
    lv_label_set_text(battery_label, "Akku ?");
    lv_obj_set_style_text_color(battery_label, lv_color_hex(PARLO_GREY), 0);
    lv_obj_align(battery_label, LV_ALIGN_TOP_MID, 0, 100);

    sd_label = lv_label_create(screen);
    lv_label_set_text(sd_label, "SD ?");
    lv_obj_set_style_text_color(sd_label, lv_color_hex(PARLO_GREY), 0);
    lv_obj_align(sd_label, LV_ALIGN_BOTTOM_MID, 0, -100);

    buttons_label = lv_label_create(screen);
    lv_label_set_text(buttons_label, "BOOT 0   PWR 0");
    lv_obj_set_style_text_color(buttons_label, lv_color_hex(PARLO_GREEN), 0);
    lv_obj_align(buttons_label, LV_ALIGN_BOTTOM_MID, 0, -70);

    bsp_display_unlock();

    bsp_display_brightness_set(60);

    sound_init();
    sound_beep(880, 120);   // Startton
    gps_set_callback(on_gps_update);
    buttons_start(on_button);
    battery_init();
    // Dein Akku hat 400 mAh: höchstens halb so viel Ladestrom (200 mA).
    battery_setup_charging(200);

    char sd_summary[48];
    sdcard_test(sd_summary, sizeof sd_summary);
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_label_set_text(sd_label, sd_summary);
    bsp_display_unlock();

    // app_main läuft selbst als Task: Wir nutzen sie, um alle 5 s den Akku zu lesen.
    while (true) {
        battery_state_t bat;
        if (battery_read(&bat)) {
            ESP_LOGI(TAG, "Akku: %s, %d mV, %d %%, USB %s, %s",
                     bat.present ? "ja" : "nein", bat.millivolts, bat.percent,
                     bat.usb_power ? "ja" : "nein", bat.charging ? "laedt" : "laedt nicht");
            bsp_display_lock(DISPLAY_WAIT_FOREVER);
            if (!bat.present) {
                lv_label_set_text(battery_label, "Kein Akku");
            } else {
                lv_label_set_text_fmt(battery_label, "Akku %d %%  %d.%02d V%s", bat.percent,
                                      bat.millivolts / 1000, (bat.millivolts % 1000) / 10,
                                      bat.charging ? "  laedt" : "");
            }
            bsp_display_unlock();
        }
        vTaskDelay(pdMS_TO_TICKS(5000));
    }

}
