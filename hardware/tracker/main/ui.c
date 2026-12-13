// Anzeige, siehe ui.h.
//
// LVGL-Begriffe: Jedes Element ist ein "Objekt" (lv_obj_t) mit Eltern,
// Grösse, Position und "Styles" (Farbe, Schrift ...). Ein Behälter mit
// "Flex"-Layout ordnet seine Kinder in einer Zeile oder Spalte an, wie
// Row/Column in Flutter.

#include "ui.h"

#include <stdio.h>
#include <string.h>

#include "bsp/esp-bsp.h"
#include "esp_app_desc.h"
#include "esp_log.h"
#include "esp_timer.h"
#include "lvgl.h"

// Farben aus der App (lib/theme/app_colors.dart), dazu dunkle Töne für
// Schwarz als Hintergrund.
#define COLOR_GREEN 0x15803D
#define COLOR_LIME 0xC6F26B
#define COLOR_TEXT 0xF3F6F2        // App-Hintergrund, hier als Schriftfarbe
#define COLOR_MUTED 0x8E9A93       // Grautext, auf Schwarz etwas heller
#define COLOR_TRACK 0x16261C       // Ring- und Pillen-Hintergrund
#define COLOR_DANGER 0xE0684F

#define DISPLAY_WAIT_FOREVER ((uint32_t)-1)
#define MESSAGE_SHOW_US (4 * 1000 * 1000)

// Schriftdateien aus assets/fonts der App, in die Firmware eingebettet
// (main/CMakeLists.txt, EMBED_FILES). Der Linker legt Anfang und Ende als
// Symbole ab.
extern const uint8_t semibold_start[] asm("_binary_PlusJakartaSans_SemiBold_ttf_start");
extern const uint8_t semibold_end[] asm("_binary_PlusJakartaSans_SemiBold_ttf_end");
extern const uint8_t bold_start[] asm("_binary_PlusJakartaSans_Bold_ttf_start");
extern const uint8_t bold_end[] asm("_binary_PlusJakartaSans_Bold_ttf_end");
extern const uint8_t extrabold_start[] asm("_binary_PlusJakartaSans_ExtraBold_ttf_start");
extern const uint8_t extrabold_end[] asm("_binary_PlusJakartaSans_ExtraBold_ttf_end");

static lv_font_t *font_small;    // 22, SemiBold: Beschriftungen
static lv_font_t *font_medium;   // 32, Bold: Loch, Werte
static lv_font_t *font_large;    // 60, ExtraBold: "Parlo"
static lv_font_t *font_huge;     // 150, ExtraBold: Distanz

// Start
static lv_obj_t *home_view;
static lv_obj_t *gps_pill;
static lv_obj_t *gps_dot;
static lv_obj_t *gps_text;
static lv_obj_t *home_hint;

// Platz
static lv_obj_t *course_screen;
static lv_obj_t *progress_arc;
static lv_obj_t *course_name;
static lv_obj_t *hole_text;
static lv_obj_t *par_pill;
static lv_obj_t *par_text;
static lv_obj_t *distance_text;
static lv_obj_t *search_spinner;
static lv_obj_t *unit_text;
static lv_obj_t *split_row;
static lv_obj_t *front_value;
static lv_obj_t *back_value;
static lv_obj_t *course_status;

// Immer sichtbar
static lv_obj_t *battery_text;
static lv_obj_t *message_text;
static int64_t message_until;
static bool storage_ok = true;

static lv_font_t *load_font(const uint8_t *start, const uint8_t *end, int size)
{
    // Cache: so viele fertig gezeichnete Zeichen merkt sich LVGL
    lv_font_t *font = lv_tiny_ttf_create_data_ex(start, end - start, size,
                                                 LV_FONT_KERNING_NORMAL, 64);
    if (font == NULL) {
        ESP_LOGE("ui", "Schrift %d px nicht ladbar", size);
        return (lv_font_t *)LV_FONT_DEFAULT;
    }
    return font;
}

static lv_obj_t *label(lv_obj_t *parent, const lv_font_t *font, uint32_t color)
{
    lv_obj_t *obj = lv_label_create(parent);
    lv_obj_set_style_text_font(obj, font, 0);
    lv_obj_set_style_text_color(obj, lv_color_hex(color), 0);
    lv_obj_set_style_text_align(obj, LV_TEXT_ALIGN_CENTER, 0);
    lv_label_set_text(obj, "");
    return obj;
}

// Unsichtbarer Behälter (ohne Rahmen, Hintergrund, Abstände)
static lv_obj_t *box(lv_obj_t *parent)
{
    lv_obj_t *obj = lv_obj_create(parent);
    lv_obj_remove_style_all(obj);
    lv_obj_remove_flag(obj, LV_OBJ_FLAG_SCROLLABLE | LV_OBJ_FLAG_CLICKABLE);
    return obj;
}

// Zeile, die ihre Kinder nebeneinander zentriert (wie Flutters Row)
static lv_obj_t *row(lv_obj_t *parent, int gap, lv_flex_align_t cross)
{
    lv_obj_t *obj = box(parent);
    lv_obj_set_size(obj, LV_SIZE_CONTENT, LV_SIZE_CONTENT);
    lv_obj_set_flex_flow(obj, LV_FLEX_FLOW_ROW);
    lv_obj_set_flex_align(obj, LV_FLEX_ALIGN_CENTER, cross, cross);
    lv_obj_set_style_pad_column(obj, gap, 0);
    return obj;
}

// Abgerundete Fläche mit Innenabstand, z. B. "Par 4"
static lv_obj_t *pill(lv_obj_t *parent, uint32_t color, int pad_x, int pad_y)
{
    lv_obj_t *obj = row(parent, 10, LV_FLEX_ALIGN_CENTER);
    lv_obj_set_style_bg_color(obj, lv_color_hex(color), 0);
    lv_obj_set_style_bg_opa(obj, LV_OPA_COVER, 0);
    lv_obj_set_style_radius(obj, LV_RADIUS_CIRCLE, 0);
    lv_obj_set_style_pad_hor(obj, pad_x, 0);
    lv_obj_set_style_pad_ver(obj, pad_y, 0);
    return obj;
}

// Ring am Rand. LVGL zählt Winkel ab "3 Uhr" im Uhrzeigersinn; mit
// Rotation 270 beginnt er oben.
static lv_obj_t *ring(lv_obj_t *parent)
{
    lv_obj_t *arc = lv_arc_create(parent);
    lv_obj_set_size(arc, BSP_LCD_H_RES - 16, BSP_LCD_V_RES - 16);
    lv_obj_center(arc);
    lv_obj_remove_style(arc, NULL, LV_PART_KNOB);
    lv_obj_remove_flag(arc, LV_OBJ_FLAG_CLICKABLE);
    lv_arc_set_rotation(arc, 270);
    lv_arc_set_bg_angles(arc, 0, 360);
    lv_arc_set_range(arc, 0, 1000);
    lv_arc_set_value(arc, 0);
    lv_obj_set_style_arc_width(arc, 10, LV_PART_MAIN);
    lv_obj_set_style_arc_width(arc, 10, LV_PART_INDICATOR);
    lv_obj_set_style_arc_color(arc, lv_color_hex(COLOR_TRACK), LV_PART_MAIN);
    lv_obj_set_style_arc_color(arc, lv_color_hex(COLOR_GREEN), LV_PART_INDICATOR);
    lv_obj_set_style_arc_rounded(arc, true, LV_PART_INDICATOR);
    return arc;
}

static lv_obj_t *full_screen(lv_obj_t *parent)
{
    lv_obj_t *obj = box(parent);
    lv_obj_set_size(obj, LV_PCT(100), LV_PCT(100));
    return obj;
}

static void build_home(lv_obj_t *screen)
{
    home_view = full_screen(screen);
    ring(home_view);

    lv_obj_t *logo = label(home_view, font_large, COLOR_TEXT);
    lv_label_set_text(logo, "Parlo");
    lv_obj_align(logo, LV_ALIGN_CENTER, 0, -50);

    // Kleiner Punkt in Limette rechts oben am Schriftzug, wie ein Ball
    lv_obj_t *dot = box(home_view);
    lv_obj_set_size(dot, 14, 14);
    lv_obj_set_style_radius(dot, LV_RADIUS_CIRCLE, 0);
    lv_obj_set_style_bg_color(dot, lv_color_hex(COLOR_LIME), 0);
    lv_obj_set_style_bg_opa(dot, LV_OPA_COVER, 0);
    lv_obj_align_to(dot, logo, LV_ALIGN_OUT_RIGHT_TOP, 4, 12);

    gps_pill = pill(home_view, COLOR_TRACK, 20, 10);
    lv_obj_align(gps_pill, LV_ALIGN_CENTER, 0, 30);
    gps_dot = box(gps_pill);
    lv_obj_set_size(gps_dot, 12, 12);
    lv_obj_set_style_radius(gps_dot, LV_RADIUS_CIRCLE, 0);
    lv_obj_set_style_bg_opa(gps_dot, LV_OPA_COVER, 0);
    gps_text = label(gps_pill, font_small, COLOR_TEXT);

    home_hint = label(home_view, font_small, COLOR_MUTED);
    lv_obj_set_width(home_hint, 280);
    lv_label_set_long_mode(home_hint, LV_LABEL_LONG_WRAP);
    lv_obj_align(home_hint, LV_ALIGN_CENTER, 0, 105);
}

static void build_course(lv_obj_t *screen)
{
    course_screen = full_screen(screen);
    progress_arc = ring(course_screen);

    course_name = label(course_screen, font_small, COLOR_MUTED);
    lv_obj_set_width(course_name, 300);
    lv_label_set_long_mode(course_name, LV_LABEL_LONG_DOT);
    lv_obj_align(course_name, LV_ALIGN_TOP_MID, 0, 92);

    lv_obj_t *hole_row = row(course_screen, 14, LV_FLEX_ALIGN_CENTER);
    lv_obj_align(hole_row, LV_ALIGN_TOP_MID, 0, 128);
    hole_text = label(hole_row, font_medium, COLOR_TEXT);
    par_pill = pill(hole_row, COLOR_GREEN, 16, 4);
    par_text = label(par_pill, font_small, COLOR_TEXT);

    // Distanz: grosse Zahl, daneben "m" auf der Grundlinie
    lv_obj_t *distance_row = row(course_screen, 6, LV_FLEX_ALIGN_END);
    lv_obj_align(distance_row, LV_ALIGN_CENTER, 0, 0);
    distance_text = label(distance_row, font_huge, COLOR_LIME);
    unit_text = label(distance_row, font_medium, COLOR_MUTED);
    lv_label_set_text(unit_text, "m");
    // Die Zahl hat unten viel Luft (Platz für Unterlängen): "m" anheben
    lv_obj_set_style_pad_bottom(unit_text, 30, 0);

    // Statt der Zahl, solange es keine Distanz gibt: drehender Bogen
    search_spinner = lv_spinner_create(course_screen);
    lv_spinner_set_anim_params(search_spinner, 1200, 80);
    lv_obj_set_size(search_spinner, 90, 90);
    lv_obj_align(search_spinner, LV_ALIGN_CENTER, 0, 10);
    lv_obj_set_style_arc_width(search_spinner, 8, LV_PART_MAIN);
    lv_obj_set_style_arc_width(search_spinner, 8, LV_PART_INDICATOR);
    lv_obj_set_style_arc_color(search_spinner, lv_color_hex(COLOR_TRACK), LV_PART_MAIN);
    lv_obj_set_style_arc_color(search_spinner, lv_color_hex(COLOR_LIME), LV_PART_INDICATOR);
    lv_obj_add_flag(search_spinner, LV_OBJ_FLAG_HIDDEN);

    // vorne | hinten
    split_row = row(course_screen, 28, LV_FLEX_ALIGN_CENTER);
    lv_obj_align(split_row, LV_ALIGN_CENTER, 0, 128);
    const char *captions[] = {"vorne", "hinten"};
    lv_obj_t **values[] = {&front_value, &back_value};
    for (int i = 0; i < 2; i++) {
        if (i == 1) {
            lv_obj_t *line = box(split_row);
            lv_obj_set_size(line, 2, 44);
            lv_obj_set_style_bg_color(line, lv_color_hex(COLOR_TRACK), 0);
            lv_obj_set_style_bg_opa(line, LV_OPA_COVER, 0);
        }
        lv_obj_t *column = box(split_row);
        lv_obj_set_size(column, 110, LV_SIZE_CONTENT);
        lv_obj_set_flex_flow(column, LV_FLEX_FLOW_COLUMN);
        lv_obj_set_flex_align(column, LV_FLEX_ALIGN_START, LV_FLEX_ALIGN_CENTER,
                              LV_FLEX_ALIGN_CENTER);
        lv_obj_t *caption = label(column, font_small, COLOR_MUTED);
        lv_label_set_text(caption, captions[i]);
        *values[i] = label(column, font_medium, COLOR_TEXT);
    }

    // Statt vorne/hinten, wenn es keine Distanz gibt
    course_status = label(course_screen, font_small, COLOR_MUTED);
    lv_obj_set_width(course_status, 300);
    lv_obj_align(course_status, LV_ALIGN_CENTER, 0, 128);
}

void ui_init(void)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);

    font_small = load_font(semibold_start, semibold_end, 22);
    font_medium = load_font(bold_start, bold_end, 32);
    font_large = load_font(extrabold_start, extrabold_end, 60);
    font_huge = load_font(extrabold_start, extrabold_end, 150);

    lv_obj_t *screen = lv_screen_active();
    lv_obj_set_style_bg_color(screen, lv_color_black(), 0);
    lv_obj_remove_flag(screen, LV_OBJ_FLAG_SCROLLABLE);

    build_home(screen);
    build_course(screen);
    lv_obj_add_flag(course_screen, LV_OBJ_FLAG_HIDDEN);

    battery_text = label(screen, font_small, COLOR_MUTED);
    lv_obj_align(battery_text, LV_ALIGN_TOP_MID, 0, 44);

    message_text = label(screen, font_small, COLOR_MUTED);
    lv_obj_set_width(message_text, 240);
    lv_label_set_long_mode(message_text, LV_LABEL_LONG_DOT);
    lv_obj_align(message_text, LV_ALIGN_BOTTOM_MID, 0, -48);
    lv_label_set_text_fmt(message_text, "v%s", esp_app_get_description()->version);
    message_until = esp_timer_get_time() + MESSAGE_SHOW_US;

    bsp_display_unlock();
}

static void update_home(const gps_state_t *gps)
{
    uint32_t dot_color;
    if (!gps->responding) {
        lv_label_set_text(gps_text, "GPS startet");
        dot_color = COLOR_MUTED;
    } else if (!gps->fix) {
        lv_label_set_text_fmt(gps_text, "Suche Satelliten  %d", gps->in_view);
        dot_color = 0xE0B34F;   // Bernstein: wartet
    } else {
        lv_label_set_text_fmt(gps_text, "GPS bereit  %d", gps->satellites);
        dot_color = COLOR_LIME;
    }
    lv_obj_set_style_bg_color(gps_dot, lv_color_hex(dot_color), 0);
    lv_label_set_text(home_hint, storage_ok ? "Platz in der App übertragen"
                                            : "SD-Karte fehlt oder ist nicht lesbar");
    lv_obj_set_style_text_color(home_hint, lv_color_hex(storage_ok ? COLOR_MUTED : COLOR_DANGER),
                                0);
}

static void update_course(const gps_state_t *gps, const course_view_t *c)
{
    lv_label_set_text(course_name, c->name);
    lv_label_set_text_fmt(hole_text, "Loch %d", c->hole_number);
    if (c->par > 0) {
        lv_label_set_text_fmt(par_text, "Par %d", c->par);
        lv_obj_remove_flag(par_pill, LV_OBJ_FLAG_HIDDEN);
    } else {
        lv_obj_add_flag(par_pill, LV_OBJ_FLAG_HIDDEN);
    }
    // Ring: Anteil der Löcher bis und mit diesem
    lv_arc_set_value(progress_arc, c->hole_count > 0
                                       ? c->hole_number * 1000 / c->hole_count
                                       : 0);

    if (c->has_distance) {
        lv_label_set_text_fmt(distance_text, "%d", c->center);
        lv_obj_remove_flag(lv_obj_get_parent(distance_text), LV_OBJ_FLAG_HIDDEN);
        lv_obj_add_flag(search_spinner, LV_OBJ_FLAG_HIDDEN);
    } else {
        lv_obj_add_flag(lv_obj_get_parent(distance_text), LV_OBJ_FLAG_HIDDEN);
        // Drehen nur, solange wirklich gesucht wird
        if (c->has_green) {
            lv_obj_remove_flag(search_spinner, LV_OBJ_FLAG_HIDDEN);
        } else {
            lv_obj_add_flag(search_spinner, LV_OBJ_FLAG_HIDDEN);
        }
    }
    bool split = c->has_distance && c->front >= 0;
    if (split) {
        lv_label_set_text_fmt(front_value, "%d", c->front);
        lv_label_set_text_fmt(back_value, "%d", c->back);
        lv_obj_remove_flag(split_row, LV_OBJ_FLAG_HIDDEN);
        lv_obj_add_flag(course_status, LV_OBJ_FLAG_HIDDEN);
    } else {
        lv_obj_add_flag(split_row, LV_OBJ_FLAG_HIDDEN);
        lv_obj_remove_flag(course_status, LV_OBJ_FLAG_HIDDEN);
        lv_label_set_text(course_status,
                          c->has_distance   ? "Grün ohne Umriss"
                          : !c->has_green   ? "Grün unbekannt"
                          : gps->responding ? "Suche Satelliten …"
                                            : "GPS startet …");
    }
}

void ui_update(const gps_state_t *gps, const course_view_t *course)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    bool show_course = course->active;
#ifdef SCREENSHOT
    show_course = show_course && !ui_force_home();
#endif
    if (show_course) {
        lv_obj_add_flag(home_view, LV_OBJ_FLAG_HIDDEN);
        lv_obj_remove_flag(course_screen, LV_OBJ_FLAG_HIDDEN);
        update_course(gps, course);
    } else {
        lv_obj_add_flag(course_screen, LV_OBJ_FLAG_HIDDEN);
        lv_obj_remove_flag(home_view, LV_OBJ_FLAG_HIDDEN);
        update_home(gps);
    }
    // Abgelaufene Meldung ausblenden
    if (message_until != 0 && esp_timer_get_time() > message_until) {
        lv_label_set_text(message_text, "");
        message_until = 0;
    }
    bsp_display_unlock();
}

void ui_set_battery(const battery_state_t *battery)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    if (!battery->present) {
        lv_label_set_text(battery_text, battery->usb_power ? "USB" : "");
    } else {
        lv_label_set_text_fmt(battery_text, "%d %%%s", battery->percent,
                              battery->charging ? "  lädt" : "");
    }
    lv_obj_set_style_text_color(battery_text,
                                lv_color_hex(battery->present && battery->percent <= 15
                                                 ? COLOR_DANGER
                                                 : COLOR_MUTED),
                                0);
    bsp_display_unlock();
}

void ui_set_message(const char *text)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_label_set_text(message_text, text);
    // Während einer Übertragung (" %") stehen lassen, sonst ausblenden
    bool progress = strchr(text, '%') != NULL;
    message_until = progress ? 0 : esp_timer_get_time() + MESSAGE_SHOW_US;
    bsp_display_unlock();
}

void ui_set_storage_ok(bool ok)
{
    storage_ok = ok;
}

#ifdef SCREENSHOT
#include "driver/usb_serial_jtag.h"
#include "driver/usb_serial_jtag_vfs.h"
#include "esp_heap_caps.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"

// Schickt den Bildschirm als Text: "SHOT <B> <H>", pro Zeile "R<y> <hex>",
// "SHOT END". RGB565, wie LVGL ihn zeichnet.
static void send_screenshot(void)
{
    const int w = BSP_LCD_H_RES, h = BSP_LCD_V_RES;
    uint32_t stride = lv_draw_buf_width_to_stride(w, LV_COLOR_FORMAT_RGB565);
    size_t size = stride * h;
    uint8_t *data = heap_caps_malloc(size, MALLOC_CAP_SPIRAM);
    if (data == NULL) {
        printf("SHOT ERROR memory\n");
        return;
    }
    lv_draw_buf_t buf;
    lv_draw_buf_init(&buf, w, h, LV_COLOR_FORMAT_RGB565, stride, data, size);
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_result_t result = lv_snapshot_take_to_draw_buf(lv_screen_active(),
                                                      LV_COLOR_FORMAT_RGB565, &buf);
    bsp_display_unlock();
    if (result != LV_RESULT_OK) {
        printf("SHOT ERROR snapshot\n");
        free(data);
        return;
    }
    esp_log_level_set("*", ESP_LOG_NONE);   // keine Meldungen dazwischen
    static char line[2 * 466 * 2 + 16];
    printf("SHOT %d %d\n", w, h);
    for (int y = 0; y < h; y++) {
        int n = sprintf(line, "R%d ", y);
        const uint8_t *p = data + y * stride;
        for (int x = 0; x < w * 2; x++) {
            n += sprintf(line + n, "%02x", p[x]);
        }
        line[n++] = '\n';
        line[n] = '\0';
        fputs(line, stdout);
    }
    printf("SHOT END\n");
    fflush(stdout);
    esp_log_level_set("*", ESP_LOG_INFO);
    free(data);
}

static bool demo, force_home;

bool ui_demo_mode(void)
{
    return demo;
}

bool ui_force_home(void)
{
    return force_home;
}

static void screenshot_task(void *arg)
{
    char command[16];
    int length = 0;
    while (true) {
        uint8_t c;
        if (usb_serial_jtag_read_bytes(&c, 1, portMAX_DELAY) != 1) {
            continue;
        }
        if (c == '\n' || c == '\r') {
            command[length] = '\0';
            if (strcmp(command, "shot") == 0) {
                send_screenshot();
            } else if (strcmp(command, "demo") == 0) {
                demo = true;
                force_home = false;
            } else if (strcmp(command, "live") == 0) {
                demo = false;
                force_home = false;
            } else if (strcmp(command, "home") == 0) {
                force_home = true;
            } else if (strcmp(command, "next") == 0) {
                course_step_hole(1);
            }
            printf("OK %s\n", command);
            length = 0;
        } else if (length < (int)sizeof command - 1) {
            command[length++] = c;
        }
    }
}

void ui_start_screenshot_service(void)
{
    usb_serial_jtag_driver_config_t config = USB_SERIAL_JTAG_DRIVER_CONFIG_DEFAULT();
    usb_serial_jtag_driver_install(&config);
    usb_serial_jtag_vfs_use_driver();   // printf läuft nun auch über den Treiber
    xTaskCreate(screenshot_task, "screenshot", 16384, NULL, 2, NULL);
}
#endif
