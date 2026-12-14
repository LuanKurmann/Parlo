// Anzeige, siehe ui.h.
//
// LVGL-Begriffe: Jedes Element ist ein "Objekt" (lv_obj_t) mit Eltern,
// Grösse, Position und "Styles" (Farbe, Schrift ...). Ein Behälter mit
// "Flex"-Layout ordnet seine Kinder in einer Zeile oder Spalte an, wie
// Row/Column in Flutter.

#include "ui.h"

#include <math.h>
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
#define COLOR_DANGER_DARK 0x5A2016   // Fläche für "Beenden"
#define COLOR_TRACK_LIGHT 0x3A5243   // dezente Pfeile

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

static lv_font_t *font_tiny;     // 18, SemiBold: Akku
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
static lv_obj_t *course_list_box;
     // scrollbare Liste der Plätze
static course_entry_t list_entries[COURSE_MAX_ENTRIES];
static lv_obj_t *list_items[COURSE_MAX_ENTRIES];
static int list_count;
static int selected = -1;             // per Taste gewählter Eintrag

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
static lv_obj_t *end_button;          // "Runde beenden"
static lv_obj_t *green_box;           // Grün-Modus: Putts gross
static lv_obj_t *putt_text;
static lv_obj_t *no_putt_button;      // "Nicht putten"
static lv_obj_t *bottom_row;          // "Beenden" und "Putten"
static lv_obj_t *ball_prompt;         // Grün: zuerst Ball markieren
static lv_obj_t *confirm_view;        // Rückfrage darüber
static lv_obj_t *club_view;           // Schläger wählen nach einem Schlag
static lv_obj_t *club_ring;           // läuft ab: dann gilt die Wahl
static lv_obj_t *club_prev, *club_name, *club_next, *club_info;
static char club_names[COURSE_MAX_CLUBS][24];
static int club_total, club_index, club_suggested, club_shot;
static int64_t club_until;
#define CLUB_PICK_US (8 * 1000000LL)

// Immer sichtbar
static lv_obj_t *battery_text;
static lv_obj_t *message_text;
static int64_t message_until;

// Hinweise an den Tasten: Die Tasten sitzen rechts am Gehäuse, PWR oben
// (33° über der Waagrechten), BOOT unten (33° darunter). Dort sitzt im Ring
// ein Abzeichen mit Symbol: was die Taste gerade tut.
#define PWR_ANGLE 33.0
#define BOOT_ANGLE -33.0
typedef struct {
    lv_obj_t *badge, *icon;
} hint_t;
static hint_t hint_boot, hint_pwr;
static bool round_green;   // letzter Stand: Grün-Modus?
static bool round_ball;    // ... und Ball schon markiert?
static void update_hints(void);
static lv_obj_t *warning_view;        // "Akku schwach" über allem
static lv_obj_t *warning_title;
static lv_obj_t *warning_ring;
static lv_obj_t *warning_text;
static int64_t warning_until;
#define WARNING_SHOW_US (10 * 1000000LL)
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

// Punkt auf dem Kreis um die Bildschirmmitte (Winkel gegen den
// Uhrzeigersinn ab 3 Uhr, Radius in Pixeln) als Versatz für LV_ALIGN_CENTER
static void place(lv_obj_t *obj, double angle_deg, double radius)
{
    double a = angle_deg * M_PI / 180.0;
    lv_obj_align(obj, LV_ALIGN_CENTER, (int)lround(radius * cos(a)),
                 -(int)lround(radius * sin(a)));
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

    lv_obj_t *logo = label(home_view, font_medium, COLOR_TEXT);
    lv_label_set_text(logo, "Parlo");
    lv_obj_align(logo, LV_ALIGN_TOP_MID, 0, 98);

    // Kleiner Punkt in Limette rechts oben am Schriftzug, wie ein Ball
    lv_obj_t *dot = box(home_view);
    lv_obj_set_size(dot, 9, 9);
    lv_obj_set_style_radius(dot, LV_RADIUS_CIRCLE, 0);
    lv_obj_set_style_bg_color(dot, lv_color_hex(COLOR_LIME), 0);
    lv_obj_set_style_bg_opa(dot, LV_OPA_COVER, 0);
    lv_obj_align_to(dot, logo, LV_ALIGN_OUT_RIGHT_TOP, 3, 7);

    gps_pill = pill(home_view, COLOR_TRACK, 16, 6);
    lv_obj_align(gps_pill, LV_ALIGN_TOP_MID, 0, 144);
    gps_dot = box(gps_pill);
    lv_obj_set_size(gps_dot, 10, 10);
    lv_obj_set_style_radius(gps_dot, LV_RADIUS_CIRCLE, 0);
    lv_obj_set_style_bg_opa(gps_dot, LV_OPA_COVER, 0);
    gps_text = label(gps_pill, font_small, COLOR_TEXT);

    // Liste der Plätze: Spalte, die man mit dem Finger schiebt. Der
    // gewählte Eintrag rastet in der Mitte ein.
    course_list_box = box(home_view);
    lv_obj_set_size(course_list_box, 290, 190);   // rechts die Tasten-Abzeichen
    lv_obj_align(course_list_box, LV_ALIGN_CENTER, -16, 66);
    lv_obj_set_flex_flow(course_list_box, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_flex_align(course_list_box, LV_FLEX_ALIGN_START, LV_FLEX_ALIGN_CENTER,
                          LV_FLEX_ALIGN_CENTER);
    lv_obj_set_style_pad_row(course_list_box, 10, 0);
    lv_obj_set_style_pad_ver(course_list_box, 6, 0);
    lv_obj_add_flag(course_list_box, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_scroll_dir(course_list_box, LV_DIR_VER);
    lv_obj_set_scrollbar_mode(course_list_box, LV_SCROLLBAR_MODE_OFF);
    lv_obj_set_scroll_snap_y(course_list_box, LV_SCROLL_SNAP_CENTER);

    home_hint = label(home_view, font_small, COLOR_MUTED);
    lv_obj_set_width(home_hint, 280);
    lv_label_set_long_mode(home_hint, LV_LABEL_LONG_WRAP);
    lv_obj_align(home_hint, LV_ALIGN_CENTER, 0, 60);
}

static void start_entry(int index)
{
    if (index >= 0 && index < list_count) {
        course_start(list_entries[index].file);
    }
}

// Tippen auf einen Platz (läuft in der LVGL-Task, Display ist gesperrt)
static void on_entry_clicked(lv_event_t *event)
{
    start_entry((int)(intptr_t)lv_event_get_user_data(event));
}

static void show_selection(void)
{
    for (int i = 0; i < list_count; i++) {
        lv_obj_set_style_border_width(list_items[i], i == selected ? 3 : 0, 0);
    }
    if (selected >= 0 && selected < list_count) {
        lv_obj_scroll_to_view(list_items[selected], LV_ANIM_ON);
    }
}

void ui_set_courses(const course_entry_t *entries, int count)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_obj_clean(course_list_box);
    list_count = count;
    memcpy(list_entries, entries, count * sizeof *entries);
    for (int i = 0; i < count; i++) {
        lv_obj_t *item = box(course_list_box);
        list_items[i] = item;
        lv_obj_set_size(item, LV_PCT(100), LV_SIZE_CONTENT);
        lv_obj_set_style_bg_color(item, lv_color_hex(COLOR_TRACK), 0);
        lv_obj_set_style_bg_opa(item, LV_OPA_COVER, 0);
        lv_obj_set_style_radius(item, 22, 0);
        lv_obj_set_style_pad_hor(item, 22, 0);
        lv_obj_set_style_pad_ver(item, 12, 0);
        lv_obj_set_style_border_color(item, lv_color_hex(COLOR_LIME), 0);
        // Beim Drücken heller, damit man sieht, dass es reagiert
        lv_obj_set_style_bg_color(item, lv_color_hex(COLOR_GREEN), LV_STATE_PRESSED);
        lv_obj_set_flex_flow(item, LV_FLEX_FLOW_COLUMN);
        lv_obj_add_flag(item, LV_OBJ_FLAG_CLICKABLE | LV_OBJ_FLAG_SNAPPABLE);
        lv_obj_add_flag(item, LV_OBJ_FLAG_SCROLL_ON_FOCUS);
        lv_obj_add_event_cb(item, on_entry_clicked, LV_EVENT_CLICKED, (void *)(intptr_t)i);

        lv_obj_t *name = label(item, font_small, COLOR_TEXT);
        lv_obj_set_size(name, LV_PCT(100), 30);   // eine Zeile, sonst "…"
        lv_obj_set_style_text_align(name, LV_TEXT_ALIGN_LEFT, 0);
        lv_label_set_long_mode(name, LV_LABEL_LONG_DOT);
        lv_label_set_text(name, entries[i].name);
        lv_obj_t *holes = label(item, font_small, COLOR_MUTED);
        lv_obj_set_style_text_align(holes, LV_TEXT_ALIGN_LEFT, 0);
        lv_label_set_text_fmt(holes, "%d Löcher", entries[i].hole_count);
    }
    // Erster Platz vorgewählt: PWR startet gleich
    if (selected >= count || selected < 0) {
        selected = count > 0 ? 0 : -1;
    }
    show_selection();
    bool empty = count == 0;
    if (empty) {
        lv_obj_add_flag(course_list_box, LV_OBJ_FLAG_HIDDEN);
        lv_obj_remove_flag(home_hint, LV_OBJ_FLAG_HIDDEN);
    } else {
        lv_obj_remove_flag(course_list_box, LV_OBJ_FLAG_HIDDEN);
        lv_obj_add_flag(home_hint, LV_OBJ_FLAG_HIDDEN);
    }
    update_hints();
    bsp_display_unlock();
}

static void hide_warning(void)
{
    lv_obj_add_flag(warning_view, LV_OBJ_FLAG_HIDDEN);
    warning_until = 0;
    update_hints();
}

static void on_warning_clicked(lv_event_t *event)
{
    hide_warning();
}

// Akku-Warnung: grosser roter Ring, Prozent in der Mitte. Verschwindet nach
// 10 s, bei einer Taste oder beim Antippen.
static void build_battery_warning(lv_obj_t *screen)
{
    warning_view = full_screen(screen);
    lv_obj_set_style_bg_color(warning_view, lv_color_black(), 0);
    lv_obj_set_style_bg_opa(warning_view, LV_OPA_COVER, 0);
    lv_obj_add_flag(warning_view, LV_OBJ_FLAG_CLICKABLE);
    lv_obj_add_event_cb(warning_view, on_warning_clicked, LV_EVENT_CLICKED, NULL);

    // Der Bogen zeigt, wie viel noch drin ist
    warning_ring = ring(warning_view);
    lv_arc_set_range(warning_ring, 0, 100);
    lv_obj_set_style_arc_color(warning_ring, lv_color_hex(COLOR_DANGER), LV_PART_INDICATOR);

    warning_title = label(warning_view, font_large, COLOR_DANGER);
    lv_obj_align(warning_title, LV_ALIGN_CENTER, 0, -40);
    lv_obj_t *name = label(warning_view, font_medium, COLOR_TEXT);
    lv_label_set_text(name, "Akku schwach");
    lv_obj_align(name, LV_ALIGN_CENTER, 0, 30);
    warning_text = label(warning_view, font_small, COLOR_MUTED);
    lv_obj_set_width(warning_text, 300);
    lv_label_set_long_mode(warning_text, LV_LABEL_LONG_WRAP);
    lv_obj_align(warning_text, LV_ALIGN_CENTER, 0, 92);
    lv_obj_add_flag(warning_view, LV_OBJ_FLAG_HIDDEN);
}

void ui_show_battery_warning(int percent, const char *text)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_label_set_text_fmt(warning_title, "%d %%", percent);
    lv_arc_set_value(warning_ring, percent);
    lv_label_set_text(warning_text, text);
    lv_obj_remove_flag(warning_view, LV_OBJ_FLAG_HIDDEN);
    warning_until = esp_timer_get_time() + WARNING_SHOW_US;
    update_hints();
    bsp_display_unlock();
}

static void close_confirm(void)
{
    lv_obj_add_flag(confirm_view, LV_OBJ_FLAG_HIDDEN);
    update_hints();
}

// Putten von Hand (GPS erkennt das Grün nicht): Wer das drückt, ist beim
// Ball, also gleich markieren und direkt Putts zählen, ohne Rückfrage
static void putt_by_hand(void)
{
    gps_state_t gps;
    gps_get_state(&gps);
    course_enter_green();
    course_mark_ball(gps.latitude, gps.longitude, gps.fix);
}

static void on_putt_clicked(lv_event_t *event)
{
    putt_by_hand();
}

// Nur übers Grün gelaufen: zurück zu den Distanzen
static void on_no_putt_clicked(lv_event_t *event)
{
    course_dismiss_green();
}

static void on_end_clicked(lv_event_t *event)
{
    lv_obj_remove_flag(confirm_view, LV_OBJ_FLAG_HIDDEN);
    update_hints();
}

static void on_confirm_continue(lv_event_t *event)
{
    close_confirm();
}

static void on_confirm_end(lv_event_t *event)
{
    close_confirm();
    course_stop();
}

// Wischen in der Runde: nach links = nächstes Loch, nach rechts = voriges
static void club_step(int delta);

static void on_gesture(lv_event_t *event)
{
    if (!lv_obj_has_flag(club_view, LV_OBJ_FLAG_HIDDEN)) {
        // Schlägerwahl: wischen blättert (links/oben = kürzer)
        lv_dir_t dir = lv_indev_get_gesture_dir(lv_indev_active());
        club_step(dir == LV_DIR_LEFT || dir == LV_DIR_TOP ? 1 : -1);
        return;
    }
    if (lv_obj_has_flag(course_screen, LV_OBJ_FLAG_HIDDEN) ||
        !lv_obj_has_flag(confirm_view, LV_OBJ_FLAG_HIDDEN) ||
        !lv_obj_has_flag(warning_view, LV_OBJ_FLAG_HIDDEN)) {
        return;
    }
    lv_dir_t dir = lv_indev_get_gesture_dir(lv_indev_active());
    if (dir == LV_DIR_LEFT) {
        course_step_hole(1);
    } else if (dir == LV_DIR_RIGHT) {
        course_step_hole(-1);
    }
}

static void build_course(lv_obj_t *screen)
{
    course_screen = full_screen(screen);
    lv_obj_remove_flag(course_screen, LV_OBJ_FLAG_SCROLLABLE);   // sonst kein Wischen
    lv_obj_add_event_cb(screen, on_gesture, LV_EVENT_GESTURE, NULL);
    progress_arc = ring(course_screen);

    course_name = label(course_screen, font_small, COLOR_MUTED);
    lv_obj_set_size(course_name, 270, 30);   // eine Zeile, sonst "…"
    lv_label_set_long_mode(course_name, LV_LABEL_LONG_DOT);
    lv_obj_set_style_text_align(course_name, LV_TEXT_ALIGN_CENTER, 0);
    lv_obj_align(course_name, LV_ALIGN_TOP_MID, 0, 92);

    lv_obj_t *hole_row = row(course_screen, 14, LV_FLEX_ALIGN_CENTER);
    lv_obj_align(hole_row, LV_ALIGN_TOP_MID, 0, 128);
    // Kleine Pfeile links und rechts: Loch wechseln durch Wischen
    lv_obj_t *swipe_left = label(hole_row, &lv_font_montserrat_18, COLOR_TRACK_LIGHT);
    lv_label_set_text(swipe_left, LV_SYMBOL_LEFT);
    hole_text = label(hole_row, font_medium, COLOR_TEXT);
    par_pill = pill(hole_row, COLOR_GREEN, 16, 4);
    lv_obj_t *swipe_right = label(hole_row, &lv_font_montserrat_18, COLOR_TRACK_LIGHT);
    lv_label_set_text(swipe_right, LV_SYMBOL_RIGHT);
    par_text = label(par_pill, font_small, COLOR_TEXT);

    // Distanz: grosse Zahl, daneben "m" auf der Grundlinie
    lv_obj_t *distance_row = row(course_screen, 6, LV_FLEX_ALIGN_END);
    lv_obj_align(distance_row, LV_ALIGN_CENTER, 0, -8);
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
    lv_obj_align(split_row, LV_ALIGN_CENTER, 0, 104);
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
    lv_obj_align(course_status, LV_ALIGN_CENTER, 0, 104);

    // Runde beenden: rundes Abzeichen links unten, Spiegelbild der BOOT-Taste
    // rechts (unten in der Mitte ist nur Platz für einen Knopf)
    end_button = box(course_screen);
    lv_obj_set_size(end_button, 44, 44);
    lv_obj_set_style_radius(end_button, LV_RADIUS_CIRCLE, 0);
    lv_obj_set_style_bg_color(end_button, lv_color_hex(COLOR_TRACK), 0);
    lv_obj_set_style_bg_opa(end_button, LV_OPA_COVER, 0);
    lv_obj_set_style_bg_color(end_button, lv_color_hex(COLOR_GREEN), LV_STATE_PRESSED);
    lv_obj_add_flag(end_button, LV_OBJ_FLAG_CLICKABLE);
    lv_obj_set_ext_click_area(end_button, 16);   // grössere Tippfläche
    place(end_button, 180 + 33, 180);
    lv_obj_t *end_icon = label(end_button, &lv_font_montserrat_18, COLOR_MUTED);
    lv_label_set_text(end_icon, LV_SYMBOL_CLOSE);
    lv_obj_center(end_icon);
    lv_obj_add_event_cb(end_button, on_end_clicked, LV_EVENT_CLICKED, NULL);

    // Unten in der Mitte: jederzeit zum Putten, auch wenn das GPS das Grün
    // nicht erkennt
    bottom_row = row(course_screen, 10, LV_FLEX_ALIGN_CENTER);
    lv_obj_align(bottom_row, LV_ALIGN_BOTTOM_MID, 0, -46);
    lv_obj_t *putt_button = pill(bottom_row, COLOR_GREEN, 18, 6);
    lv_obj_add_flag(putt_button, LV_OBJ_FLAG_CLICKABLE);
    lv_obj_set_ext_click_area(putt_button, 16);
    lv_obj_set_style_bg_color(putt_button, lv_color_hex(COLOR_LIME), LV_STATE_PRESSED);
    lv_obj_t *putt_button_text = label(putt_button, font_small, COLOR_TEXT);
    lv_label_set_text(putt_button_text, "Putten");
    lv_obj_add_event_cb(putt_button, on_putt_clicked, LV_EVENT_CLICKED, NULL);

    // Grün-Modus: grosse Putt-Zahl, darunter "Putts", unten "Nicht putten"
    green_box = box(course_screen);
    lv_obj_set_size(green_box, LV_PCT(100), LV_SIZE_CONTENT);
    lv_obj_set_flex_flow(green_box, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_flex_align(green_box, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER,
                          LV_FLEX_ALIGN_CENTER);
    lv_obj_align(green_box, LV_ALIGN_CENTER, 0, 30);
    putt_text = label(green_box, font_huge, COLOR_TEXT);
    lv_obj_t *putt_label = label(green_box, font_medium, COLOR_LIME);
    lv_label_set_text(putt_label, "Putts");
    lv_obj_add_flag(green_box, LV_OBJ_FLAG_HIDDEN);

    no_putt_button = pill(course_screen, COLOR_TRACK, 18, 6);
    lv_obj_align(no_putt_button, LV_ALIGN_BOTTOM_MID, 0, -46);
    lv_obj_add_flag(no_putt_button, LV_OBJ_FLAG_CLICKABLE);
    lv_obj_set_ext_click_area(no_putt_button, 16);
    lv_obj_set_style_bg_color(no_putt_button, lv_color_hex(COLOR_GREEN), LV_STATE_PRESSED);
    lv_obj_t *no_putt_text = label(no_putt_button, font_small, COLOR_MUTED);
    lv_label_set_text(no_putt_text, "Nicht putten");
    lv_obj_add_event_cb(no_putt_button, on_no_putt_clicked, LV_EVENT_CLICKED, NULL);
    lv_obj_add_flag(no_putt_button, LV_OBJ_FLAG_HIDDEN);

    // Grün, Ball noch nicht markiert: zuerst "bis hier geschlagen"
    ball_prompt = box(course_screen);
    lv_obj_set_size(ball_prompt, 320, LV_SIZE_CONTENT);
    lv_obj_set_flex_flow(ball_prompt, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_flex_align(ball_prompt, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER,
                          LV_FLEX_ALIGN_CENTER);
    lv_obj_set_style_pad_row(ball_prompt, 8, 0);
    lv_obj_align(ball_prompt, LV_ALIGN_CENTER, 0, 30);
    lv_obj_t *prompt_title = label(ball_prompt, font_medium, COLOR_TEXT);
    lv_label_set_text(prompt_title, "Wo liegt der Ball?");
    lv_obj_t *prompt_text = label(ball_prompt, font_small, COLOR_MUTED);
    lv_obj_set_width(prompt_text, 300);
    lv_label_set_long_mode(prompt_text, LV_LABEL_LONG_WRAP);
    lv_label_set_text(prompt_text, "Beim Ball markieren,\ndann zählen die Putts");
    lv_obj_add_flag(ball_prompt, LV_OBJ_FLAG_HIDDEN);
}

static void show(lv_obj_t *obj, bool visible)
{
    if (visible) {
        lv_obj_remove_flag(obj, LV_OBJ_FLAG_HIDDEN);
    } else {
        lv_obj_add_flag(obj, LV_OBJ_FLAG_HIDDEN);
    }
}

// Rückfrage "Runde beenden?" über allem
static void build_confirm(lv_obj_t *screen)
{
    confirm_view = full_screen(screen);
    lv_obj_set_style_bg_color(confirm_view, lv_color_black(), 0);
    lv_obj_set_style_bg_opa(confirm_view, LV_OPA_COVER, 0);
    lv_obj_add_flag(confirm_view, LV_OBJ_FLAG_CLICKABLE);   // nichts darunter antippen

    lv_obj_t *title = label(confirm_view, font_medium, COLOR_TEXT);
    lv_label_set_text(title, "Runde beenden?");
    lv_obj_align(title, LV_ALIGN_CENTER, 0, -64);
    lv_obj_t *sub = label(confirm_view, font_small, COLOR_MUTED);
    lv_label_set_text(sub, "Zurück zur Platzwahl");
    lv_obj_align(sub, LV_ALIGN_CENTER, 0, -26);

    lv_obj_t *buttons = row(confirm_view, 12, LV_FLEX_ALIGN_CENTER);
    lv_obj_set_flex_flow(buttons, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_style_pad_row(buttons, 12, 0);
    lv_obj_align(buttons, LV_ALIGN_CENTER, 0, 72);
    // Gleiche Reihenfolge wie die Tasten: oben PWR = Beenden, unten BOOT = Weiter
    const char *texts[] = {"Beenden", "Weiter"};
    uint32_t colors[] = {COLOR_DANGER_DARK, COLOR_TRACK};
    lv_event_cb_t callbacks[] = {on_confirm_end, on_confirm_continue};
    for (int i = 0; i < 2; i++) {
        lv_obj_t *button = pill(buttons, colors[i], 26, 14);
        lv_obj_set_width(button, 180);
        lv_obj_add_flag(button, LV_OBJ_FLAG_CLICKABLE);
        lv_obj_set_style_bg_color(button, lv_color_hex(COLOR_GREEN), LV_STATE_PRESSED);
        lv_obj_t *text = label(button, font_small, COLOR_TEXT);
        lv_label_set_text(text, texts[i]);
        lv_obj_add_event_cb(button, callbacks[i], LV_EVENT_CLICKED, NULL);
    }
    lv_obj_add_flag(confirm_view, LV_OBJ_FLAG_HIDDEN);
}


// ---------------------------------------------------------------------
// Schläger wählen: nach jedem Schlag, Vorschlag nach Distanz zum Grün.
// BOOT oder wischen = blättern, PWR oder antippen = übernehmen. Nach
// 8 Sekunden ohne Eingabe gilt, was gerade steht.
// ---------------------------------------------------------------------

static void show_club(void)
{
    int prev = (club_index + club_total - 1) % club_total;
    int next = (club_index + 1) % club_total;
    lv_label_set_text(club_name, club_names[club_index]);
    lv_label_set_text(club_prev, club_total > 2 ? club_names[prev] : "");
    lv_label_set_text(club_next, club_total > 1 ? club_names[next] : "");
    club_until = esp_timer_get_time() + CLUB_PICK_US;
}

static void club_step(int delta)
{
    club_index = (club_index + delta + club_total) % club_total;
    show_club();
}

static void close_club(bool take)
{
    if (lv_obj_has_flag(club_view, LV_OBJ_FLAG_HIDDEN)) {
        return;
    }
    lv_obj_add_flag(club_view, LV_OBJ_FLAG_HIDDEN);
    if (take) {
        course_set_last_club(club_index);
        char text[48];
        snprintf(text, sizeof text, "Schlag %d · %s", club_shot, club_names[club_index]);
        ui_set_message(text);
    }
    update_hints();
}

static void on_club_clicked(lv_event_t *event)
{
    close_club(true);
}

// Läuft im LVGL-Task (Anzeige gesperrt): Ring nachführen, am Ende übernehmen
static void club_tick(lv_timer_t *timer)
{
    if (lv_obj_has_flag(club_view, LV_OBJ_FLAG_HIDDEN)) {
        return;
    }
    int64_t left = club_until - esp_timer_get_time();
    if (left <= 0) {
        close_club(true);
    } else {
        lv_arc_set_value(club_ring, (int)(left * 1000 / CLUB_PICK_US));
    }
}

// false = keine Auswahl (der Platz kam ohne Schläger)
static bool open_club(int shot, double lat, double lon, int meters_to_green)
{
    club_total = course_clubs(club_names, COURSE_MAX_CLUBS);
    if (club_total == 0) {
        return false;
    }
    club_shot = shot;
    club_suggested = course_suggest_club(lat, lon);
    club_index = club_suggested >= 0 ? club_suggested : 0;
    if (meters_to_green >= 0) {
        lv_label_set_text_fmt(club_info, "Schlag %d · %d m zum Grün", shot, meters_to_green);
    } else {
        lv_label_set_text_fmt(club_info, "Schlag %d", shot);
    }
    show_club();
    lv_arc_set_value(club_ring, 1000);
    lv_obj_remove_flag(club_view, LV_OBJ_FLAG_HIDDEN);
    lv_obj_add_flag(message_text, LV_OBJ_FLAG_HIDDEN);   // nichts über dem Titel
    return true;
}

static void build_club(lv_obj_t *screen)
{
    club_view = full_screen(screen);
    lv_obj_set_style_bg_color(club_view, lv_color_black(), 0);
    lv_obj_set_style_bg_opa(club_view, LV_OPA_COVER, 0);
    lv_obj_add_flag(club_view, LV_OBJ_FLAG_CLICKABLE);
    lv_obj_add_event_cb(club_view, on_club_clicked, LV_EVENT_CLICKED, NULL);
    club_ring = ring(club_view);
    lv_obj_set_style_arc_color(club_ring, lv_color_hex(COLOR_LIME), LV_PART_INDICATOR);

    lv_obj_t *title = label(club_view, font_small, COLOR_MUTED);
    lv_label_set_text(title, "Schläger");
    lv_obj_align(title, LV_ALIGN_CENTER, 0, -118);
    club_prev = label(club_view, font_small, COLOR_TRACK_LIGHT);
    lv_obj_align(club_prev, LV_ALIGN_CENTER, 0, -66);
    // Aktueller Schläger als grüne Pille in der Mitte
    lv_obj_t *current = pill(club_view, COLOR_GREEN, 28, 12);
    lv_obj_set_width(current, 280);
    lv_obj_align(current, LV_ALIGN_CENTER, 0, 0);
    club_name = label(current, font_medium, COLOR_TEXT);
    lv_obj_set_width(club_name, LV_PCT(100));
    lv_label_set_long_mode(club_name, LV_LABEL_LONG_DOT);
    club_next = label(club_view, font_small, COLOR_TRACK_LIGHT);
    lv_obj_align(club_next, LV_ALIGN_CENTER, 0, 66);
    club_info = label(club_view, font_tiny, COLOR_MUTED);
    lv_obj_align(club_info, LV_ALIGN_CENTER, 0, 120);
    lv_obj_add_flag(club_view, LV_OBJ_FLAG_HIDDEN);
    lv_timer_create(club_tick, 100, NULL);
}

// Rundes Abzeichen genau im Ring bei der Taste, darin das Symbol. Kein
// Text: neben dem runden Rand ist dafür kein Platz, ohne den Inhalt zu
// stören. Die Symbole (+, Papierkorb, Play ...) erklären sich selbst.
static void build_hint(lv_obj_t *screen, hint_t *hint, double angle_deg)
{
    hint->badge = box(screen);
    lv_obj_set_size(hint->badge, 40, 40);
    lv_obj_set_style_radius(hint->badge, LV_RADIUS_CIRCLE, 0);
    lv_obj_set_style_bg_color(hint->badge, lv_color_hex(COLOR_LIME), 0);
    lv_obj_set_style_bg_opa(hint->badge, LV_OPA_COVER, 0);
    // Schwarzer Rand trennt das Abzeichen vom Ring dahinter
    lv_obj_set_style_border_color(hint->badge, lv_color_black(), 0);
    lv_obj_set_style_border_width(hint->badge, 3, 0);
    place(hint->badge, angle_deg, 189);   // innen am Ring, ganz im sicheren Kreis
    hint->icon = label(hint->badge, &lv_font_montserrat_18, 0x0B2A16);
    lv_obj_center(hint->icon);
}

static void set_hint(hint_t *hint, const char *symbol, const char *meaning)
{
    if (symbol == NULL) {
        lv_obj_add_flag(hint->badge, LV_OBJ_FLAG_HIDDEN);
        return;
    }
    (void)meaning;   // nur zum Lesen im Code: was die Taste tut
    lv_label_set_text(hint->icon, symbol);
    lv_obj_center(hint->icon);
    lv_obj_remove_flag(hint->badge, LV_OBJ_FLAG_HIDDEN);
}

// Kurz weiss aufleuchten, wenn die Taste gedrückt wird
static void restore_hint(lv_timer_t *timer)
{
    hint_t *hint = lv_timer_get_user_data(timer);
    lv_obj_set_style_bg_color(hint->badge, lv_color_hex(COLOR_LIME), 0);
}

static void flash_hint(hint_t *hint)
{
    lv_obj_set_style_bg_color(hint->badge, lv_color_white(), 0);
    lv_timer_t *timer = lv_timer_create(restore_hint, 250, hint);
    lv_timer_set_repeat_count(timer, 1);
}

// Schilder passend zur Ansicht (Aufruf mit gesperrtem Display)
static void update_hints(void)
{
    if (!lv_obj_has_flag(warning_view, LV_OBJ_FLAG_HIDDEN)) {
        set_hint(&hint_boot, LV_SYMBOL_OK, "OK");
        set_hint(&hint_pwr, LV_SYMBOL_OK, "OK");
    } else if (!lv_obj_has_flag(club_view, LV_OBJ_FLAG_HIDDEN)) {
        set_hint(&hint_boot, LV_SYMBOL_DOWN, "Nächster");
        set_hint(&hint_pwr, LV_SYMBOL_OK, "OK");
    } else if (!lv_obj_has_flag(confirm_view, LV_OBJ_FLAG_HIDDEN)) {
        set_hint(&hint_boot, LV_SYMBOL_PLAY, "Weiter");
        set_hint(&hint_pwr, LV_SYMBOL_STOP, "Beenden");
    } else if (!lv_obj_has_flag(course_screen, LV_OBJ_FLAG_HIDDEN)) {
        if (round_green && !round_ball) {
            set_hint(&hint_boot, LV_SYMBOL_GPS, "Ball markieren");
        } else {
            set_hint(&hint_boot, LV_SYMBOL_PLUS, round_green ? "Putt" : "Schlag");
        }
        set_hint(&hint_pwr, LV_SYMBOL_TRASH, "Löschen");
    } else if (list_count > 0) {
        set_hint(&hint_boot, LV_SYMBOL_DOWN, "Wählen");
        set_hint(&hint_pwr, LV_SYMBOL_PLAY, "Start");
    } else {
        set_hint(&hint_boot, NULL, NULL);
        set_hint(&hint_pwr, NULL, NULL);   // nichts zu tun
    }
}

void ui_init(void)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);

    font_tiny = load_font(semibold_start, semibold_end, 18);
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

    // Oben eine Zeile: Akku, oder für ein paar Sekunden eine Meldung
    message_until = esp_timer_get_time() + MESSAGE_SHOW_US;

    build_confirm(screen);
    build_club(screen);
    build_battery_warning(screen);   // zuletzt: liegt über allem
    // Zuletzt erzeugt = liegen über allen Ansichten
    build_hint(screen, &hint_boot, BOOT_ANGLE);
    build_hint(screen, &hint_pwr, PWR_ANGLE);
    // Akku klein ganz oben zwischen den Tasten-Schildern
    battery_text = label(screen, font_tiny, COLOR_MUTED);
    lv_obj_align(battery_text, LV_ALIGN_TOP_MID, 0, 34);
    // Meldungen ("Schlag 2" ...) für ein paar Sekunden über der Platzzeile
    message_text = label(screen, font_small, COLOR_LIME);
    lv_obj_add_flag(message_text, LV_OBJ_FLAG_USER_1);   // überdeckt absichtlich
    lv_obj_set_width(message_text, 300);
    lv_label_set_long_mode(message_text, LV_LABEL_LONG_DOT);
    lv_obj_set_style_bg_color(message_text, lv_color_black(), 0);
    lv_obj_set_style_bg_opa(message_text, LV_OPA_COVER, 0);
    lv_obj_set_style_text_align(message_text, LV_TEXT_ALIGN_CENTER, 0);
    lv_obj_align(message_text, LV_ALIGN_TOP_MID, 0, 92);
    lv_label_set_text_fmt(message_text, "v%s", esp_app_get_description()->version);
    update_hints();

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
    lv_label_set_text(home_hint, storage_ok ? "Noch keine Plätze.\nIn der App übertragen."
                                            : "SD-Karte fehlt oder ist nicht lesbar");
    lv_obj_set_style_text_color(home_hint, lv_color_hex(storage_ok ? COLOR_MUTED : COLOR_DANGER),
                                0);
}

static void update_course(const gps_state_t *gps, const course_view_t *c)
{
    // Oben: Platzname, sobald geschlagen wurde die Schläge auf dem Loch
    if (c->green_mode) {
        lv_label_set_text(course_name, "Auf dem Grün");
        lv_obj_set_style_text_color(course_name, lv_color_hex(COLOR_LIME), 0);
    } else if (c->shots == 0) {
        lv_label_set_text(course_name, c->name);
        lv_obj_set_style_text_color(course_name, lv_color_hex(COLOR_MUTED), 0);
    } else {
        if (c->last_shot >= 0) {
            lv_label_set_text_fmt(course_name, "Schlag %d  ·  %d m", c->shots, c->last_shot);
        } else {
            lv_label_set_text_fmt(course_name, "Schlag %d", c->shots);
        }
        lv_obj_set_style_text_color(course_name, lv_color_hex(COLOR_LIME), 0);
    }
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

    // Grün-Modus: nur Putts, keine Distanzen
    round_green = c->green_mode;
    round_ball = c->ball_marked;
    show(green_box, c->green_mode && c->ball_marked);
    show(ball_prompt, c->green_mode && !c->ball_marked);
    show(no_putt_button, c->green_mode);
    show(bottom_row, !c->green_mode);
    if (c->green_mode) {
        lv_label_set_text_fmt(putt_text, "%d", c->putts);
        lv_obj_add_flag(lv_obj_get_parent(distance_text), LV_OBJ_FLAG_HIDDEN);
        lv_obj_add_flag(search_spinner, LV_OBJ_FLAG_HIDDEN);
        lv_obj_add_flag(split_row, LV_OBJ_FLAG_HIDDEN);
        lv_obj_add_flag(course_status, LV_OBJ_FLAG_HIDDEN);
        return;
    }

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
        lv_obj_add_flag(club_view, LV_OBJ_FLAG_HIDDEN);
        lv_obj_add_flag(confirm_view, LV_OBJ_FLAG_HIDDEN);
        lv_obj_remove_flag(home_view, LV_OBJ_FLAG_HIDDEN);
        update_home(gps);
    }
    if (warning_until != 0 && esp_timer_get_time() > warning_until) {
        hide_warning();
    }
    update_hints();
    // Abgelaufene Meldung ausblenden
    if (message_until != 0 && esp_timer_get_time() > message_until) {
        lv_label_set_text(message_text, "");
        lv_obj_add_flag(message_text, LV_OBJ_FLAG_HIDDEN);
        message_until = 0;
    }
    bsp_display_unlock();
}

void ui_button(button_t button, const gps_state_t *gps, const course_view_t *view)
{
    bool in_round = view->active;
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    flash_hint(button == BUTTON_BOOT ? &hint_boot : &hint_pwr);
    if (!lv_obj_has_flag(warning_view, LV_OBJ_FLAG_HIDDEN)) {
        hide_warning();   // Taste schliesst nur die Warnung
    } else if (in_round && !lv_obj_has_flag(club_view, LV_OBJ_FLAG_HIDDEN)) {
        // Schlägerwahl: BOOT = nächster, PWR = übernehmen
        if (button == BUTTON_BOOT) {
            club_step(1);
        } else {
            close_club(true);
        }
    } else if (in_round) {
        if (!lv_obj_has_flag(confirm_view, LV_OBJ_FLAG_HIDDEN)) {
            // Rückfrage offen: BOOT = weiter, PWR = beenden
            close_confirm();
            if (button == BUTTON_PWR) {
                course_stop();
            }
        } else if (view->green_mode) {
            // Grün: BOOT = zuerst Ball markieren, dann Putt; PWR = löschen
            if (button == BUTTON_BOOT && !view->ball_marked) {
                course_mark_ball(gps->latitude, gps->longitude, gps->fix);
                ui_set_message(gps->fix ? "Ball markiert" : "Ball markiert (ohne GPS)");
            } else if (button == BUTTON_BOOT) {
                char text[24];
                snprintf(text, sizeof text, "Putt %d", course_add_putt());
                ui_set_message(text);
            } else {
                int undone = course_undo_green();
                ui_set_message(undone == 1   ? "Putt gelöscht"
                               : undone == 2 ? "Markierung gelöscht"
                                             : "Nichts zu löschen");
            }
        } else if (button == BUTTON_BOOT) {
            // Schlag an der aktuellen Stelle
            if (!gps->fix) {
                ui_set_message("Kein GPS: Schlag nicht erfasst");
            } else {
                int count = course_mark_shot(gps->latitude, gps->longitude);
                if (count > 0 && !open_club(count, gps->latitude, gps->longitude,
                                            view->has_distance ? view->center : -1)) {
                    // Ohne Schlägerwahl gleich melden (sonst nach der Wahl)
                    char text[24];
                    snprintf(text, sizeof text, "Schlag %d", count);
                    ui_set_message(text);
                }
            }
        } else {
            ui_set_message(course_undo_shot() ? "Schlag gelöscht" : "Noch kein Schlag");
        }
    } else if (list_count > 0) {
        // Home: BOOT = nächster Platz, PWR = starten
        if (button == BUTTON_BOOT) {
            selected = (selected + 1) % list_count;
            show_selection();
        } else {
            start_entry(selected);
        }
    }
    update_hints();
    bsp_display_unlock();
}

void ui_ask_end_round(void)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_obj_remove_flag(confirm_view, LV_OBJ_FLAG_HIDDEN);
    update_hints();
    bsp_display_unlock();
}

void ui_set_battery(const battery_state_t *battery)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    if (!battery->present) {
        lv_label_set_text(battery_text, battery->usb_power ? "USB" : "");
    } else {
        lv_label_set_text_fmt(battery_text, "%d %%%s", battery->percent,
                              battery->charging ? " lädt" : "");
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
    lv_obj_remove_flag(message_text, LV_OBJ_FLAG_HIDDEN);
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

static bool force_home;

// Layout prüfen: Alles Sichtbare muss innerhalb von SAFE_RADIUS um die Mitte
// liegen (der runde Rand und ein Gehäuse schneiden sonst ab). Der Ring
// selbst (Bögen) und ganze Ansichten zählen nicht. Abgerundete Ecken und
// runde Abzeichen werden als Kreise geprüft.
#define SAFE_RADIUS 210
static int layout_problems;

// Für die Überlappungs-Prüfung: alles Sichtbare mit Inhalt
#define MAX_ITEMS 160
static lv_obj_t *items[MAX_ITEMS];
static int item_count;

// Was man wirklich sieht: bei Text nur die Schrift (ohne leeren Rand der
// Zeilenhöhe und ohne freie Breite des Labels), sonst die ganze Fläche.
static void visible_area(lv_obj_t *obj, lv_area_t *out)
{
    lv_obj_get_coords(obj, out);
    if (!lv_obj_check_type(obj, &lv_label_class)) {
        return;
    }
    const lv_font_t *font = lv_obj_get_style_text_font(obj, 0);
    lv_point_t size;
    lv_text_get_size(&size, lv_label_get_text(obj), font, 0, 0, lv_area_get_width(out),
                     LV_TEXT_FLAG_NONE);
    int32_t free_x = lv_area_get_width(out) - size.x;
    lv_text_align_t align = lv_obj_get_style_text_align(obj, 0);
    if (free_x > 0) {
        if (align == LV_TEXT_ALIGN_CENTER) {
            out->x1 += free_x / 2;
            out->x2 -= free_x - free_x / 2;
        } else if (align == LV_TEXT_ALIGN_RIGHT) {
            out->x1 += free_x;
        } else {
            out->x2 -= free_x;
        }
    }
    // Oben: Zeilenhöhe minus Grundlinie, davon nur Grossbuchstaben-Höhe
    // (~57 % der Zeilenhöhe) sichtbar
    int32_t line = lv_font_get_line_height(font);
    int32_t baseline = out->y1 + line - font->base_line;
    out->y1 = baseline - line * 57 / 100;
    // Unten: Ziffern enden auf der Grundlinie, sonst Unterlängen (g, p)
    bool digits_only = true;
    for (const char *c = lv_label_get_text(obj); *c; c++) {
        if ((*c < '0' || *c > '9') && *c != ' ') {
            digits_only = false;
        }
    }
    int32_t bottom = digits_only ? baseline : baseline + font->base_line * 6 / 10;
    if (size.y <= line && out->y2 > bottom) {   // nur einzeilig
        out->y2 = bottom;
    }
}

static bool is_ancestor(lv_obj_t *parent, lv_obj_t *obj)
{
    for (lv_obj_t *o = lv_obj_get_parent(obj); o; o = lv_obj_get_parent(o)) {
        if (o == parent) {
            return true;
        }
    }
    return false;
}

static bool outside(int cx, int cy, int r)
{
    double dx = cx - BSP_LCD_H_RES / 2.0, dy = cy - BSP_LCD_V_RES / 2.0;
    return sqrt(dx * dx + dy * dy) + r > SAFE_RADIUS;
}

static void check_object(lv_obj_t *obj)
{
    if (lv_obj_has_flag(obj, LV_OBJ_FLAG_HIDDEN)) {
        return;
    }
    lv_area_t a;
    lv_obj_get_coords(obj, &a);
    int w = lv_area_get_width(&a), h = lv_area_get_height(&a);
    bool is_arc = lv_obj_check_type(obj, &lv_arc_class);
    bool is_label = lv_obj_check_type(obj, &lv_label_class);
    bool has_bg = lv_obj_get_style_bg_opa(obj, 0) > LV_OPA_TRANSP;
    bool whole_view = w >= BSP_LCD_H_RES - 20;
    if (whole_view && lv_obj_get_style_bg_opa(obj, 0) == LV_OPA_COVER && obj != lv_screen_active()) {
        item_count = 0;   // deckt alles darunter zu: nur noch was darüber liegt zählt
    }
    if (!is_arc && !whole_view && (is_label || has_bg) && w > 0 && h > 0) {
        // Ecken als Kreise mit dem Eckradius (Pillen: halbe Höhe)
        int r = is_label ? 0 : lv_obj_get_style_radius(obj, 0);
        if (r > h / 2) {
            r = h / 2;
        }
        if (r > w / 2) {
            r = w / 2;
        }
        bool bad = outside(a.x1 + r, a.y1 + r, r) || outside(a.x2 - r, a.y1 + r, r) ||
                   outside(a.x1 + r, a.y2 - r, r) || outside(a.x2 - r, a.y2 - r, r);
        // USER_1: darf absichtlich überdecken (Meldung über der Platzzeile)
        if (item_count < MAX_ITEMS && !lv_obj_has_flag(obj, LV_OBJ_FLAG_USER_1)) {
            items[item_count++] = obj;
        }
        if (bad) {
            layout_problems++;
            printf("L %s %d %d %d %d %s\n", is_label ? "Text" : "Fläche", (int)a.x1, (int)a.y1,
                   (int)a.x2, (int)a.y2, is_label ? lv_label_get_text(obj) : "");
        }
    }
    if (!is_arc) {
        for (uint32_t i = 0; i < lv_obj_get_child_count(obj); i++) {
            check_object(lv_obj_get_child(obj, i));
        }
    }
}

static void check_layout(void)
{
    bsp_display_lock(DISPLAY_WAIT_FOREVER);
    lv_obj_update_layout(lv_screen_active());
    layout_problems = 0;
    item_count = 0;
    esp_log_level_set("*", ESP_LOG_NONE);
    check_object(lv_screen_active());
    // Überlappungen: zwei Dinge, die nicht ineinander stecken, dürfen sich
    // nicht berühren (4 px Luft)
    for (int i = 0; i < item_count; i++) {
        for (int j = i + 1; j < item_count; j++) {
            lv_obj_t *a = items[i], *b = items[j];
            if (is_ancestor(a, b) || is_ancestor(b, a)) {
                continue;
            }
            lv_area_t ra, rb;
            visible_area(a, &ra);
            visible_area(b, &rb);
            if (ra.x1 - 2 <= rb.x2 && rb.x1 - 2 <= ra.x2 && ra.y1 - 2 <= rb.y2 &&
                rb.y1 - 2 <= ra.y2) {
                layout_problems++;
                printf("L Überlappung \"%s\" (%d,%d) mit \"%s\" (%d,%d)\n",
                       lv_obj_check_type(a, &lv_label_class) ? lv_label_get_text(a) : "Fläche",
                       (int)ra.x1, (int)ra.y1,
                       lv_obj_check_type(b, &lv_label_class) ? lv_label_get_text(b) : "Fläche",
                       (int)rb.x1, (int)rb.y1);
            }
        }
    }
    printf("L ENDE %d\n", layout_problems);
    esp_log_level_set("*", ESP_LOG_INFO);
    bsp_display_unlock();
}

bool ui_force_home(void)
{
    return force_home;
}

static void screenshot_task(void *arg)
{
    char command[64];
    int length = 0;
    while (true) {
        uint8_t c;
        if (usb_serial_jtag_read_bytes(&c, 1, portMAX_DELAY) != 1) {
            continue;
        }
        if (c == '\n' || c == '\r') {
            command[length] = '\0';
            if (strcmp(command, "layout") == 0) {
                check_layout();
            } else if (strcmp(command, "shot") == 0) {
                send_screenshot();
            } else if (strcmp(command, "demo") == 0) {
                double lat, lon;
                if (course_demo_position(&lat, &lon)) {
                    gps_simulate(true, lat, lon);
                }
                force_home = false;
            } else if (strncmp(command, "pos ", 4) == 0) {
                // "pos <Breite> <Länge>": hier stehen (Karten-Werkzeug)
                double lat, lon;
                if (sscanf(command + 4, "%lf %lf", &lat, &lon) == 2) {
                    gps_simulate(true, lat, lon);
                }
            } else if (strcmp(command, "live") == 0) {
                gps_simulate(false, 0, 0);
                force_home = false;
            } else if (strcmp(command, "state") == 0) {
                course_print_state();
            } else if (strcmp(command, "coursejson") == 0) {
                course_print_active_json();
            } else if (strcmp(command, "noputt") == 0) {
                course_dismiss_green();
            } else if (strcmp(command, "putten") == 0) {
                putt_by_hand();
            } else if (strcmp(command, "swipel") == 0) {
                course_step_hole(1);
            } else if (strcmp(command, "swiper") == 0) {
                course_step_hole(-1);
            } else if (strcmp(command, "home") == 0) {
                force_home = true;
            } else if (strcmp(command, "next") == 0) {
                course_step_hole(1);
            } else if (strcmp(command, "boot") == 0 || strcmp(command, "pwr") == 0) {
                gps_state_t gps;
                gps_get_state(&gps);
                course_view_t view;
                course_view(gps.latitude, gps.longitude, gps.fix, &view);
                ui_button(command[0] == 'b' ? BUTTON_BOOT : BUTTON_PWR, &gps, &view);
            } else if (strcmp(command, "end") == 0) {
                ui_ask_end_round();
            } else if (strcmp(command, "batlog") == 0) {
                // Akku-Protokoll ausgeben (tools/battery_log.py)
                esp_log_level_set("*", ESP_LOG_NONE);
                FILE *file = fopen("/sdcard/BATLOG.CSV", "r");
                char line[96];
                while (file && fgets(line, sizeof line, file)) {
                    printf("L %s", line);
                }
                if (file) {
                    fclose(file);
                }
                esp_log_level_set("*", ESP_LOG_INFO);
            } else if (strcmp(command, "lowbat") == 0) {
                ui_show_battery_warning(15, "Bald laden.");
            } else if (strcmp(command, "batclear") == 0) {
                remove("/sdcard/BATLOG.CSV");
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
