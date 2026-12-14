// Golfplätze auf dem Tracker, siehe course.h.
//
// Mehrere Tasks greifen zu: Bluetooth (neuer Platz), Tasten (Loch
// wechseln), GPS (Distanzen). Darum schützt ein Mutex ("gegenseitiger
// Ausschluss") die Daten: Wer sie liest oder ändert, nimmt ihn zuerst.

#include "course.h"

#include <math.h>
#include <stdio.h>
#include <string.h>
#include <dirent.h>
#include <strings.h>
#include <sys/stat.h>

#include "bsp/esp-bsp.h"
#include "cJSON.h"
#include "esp_log.h"
#include "gps.h"
#include "freertos/FreeRTOS.h"
#include "freertos/semphr.h"

static const char *TAG = "course";

#define COURSE_DIR BSP_SD_MOUNT_POINT "/courses"
#define ACTIVE_FILE COURSE_DIR "/active.txt"
#define MAX_HOLES 27
#define MAX_OUTLINE 32
#define MAX_FILE (64 * 1024)

typedef struct {
    double lat, lon;
} point_t;

typedef struct {
    int number;
    int par;
    bool has_green;
    point_t green;
    bool has_tee;
    point_t tee;
    int outline_count;
    point_t outline[MAX_OUTLINE];
} hole_t;

// Schläger aus dem Bag der App (mit dem Platz geschickt)
typedef struct {
    char key[24];    // Schlüssel der App, z. B. "iron7" oder "custom:3"
    char name[24];   // Anzeige, z. B. "Eisen 7"
    int meters;      // typische Distanz (gemessen oder Standard)
} club_t;

typedef struct {
    char id[128];   // Kennung der App: "<Anlage>|<Platz>"
    char name[64];
    int club_count;
    club_t clubs[COURSE_MAX_CLUBS];
    int hole_count;
    hole_t holes[MAX_HOLES];
} course_t;

static course_t course;        // aktiver Platz
static bool active;
static int hole_index;         // 0-basiert in course.holes
static char active_file[16];   // Datei des aktiven Platzes
static SemaphoreHandle_t lock;
static void (*change_cb)(void);

// Schläge der laufenden Runde: pro Loch die Stellen, von denen geschlagen
// wurde. Auf der SD-Karte in ROUND_FILE, nach jeder Änderung neu geschrieben.
#define MAX_SHOTS 20
#define ROUND_DIR BSP_SD_MOUNT_POINT "/rounds"
#define ROUND_FILE ROUND_DIR "/CURRENT.TXT"
static point_t shots[MAX_HOLES][MAX_SHOTS];
static int shot_count[MAX_HOLES];
static signed char shot_club[MAX_HOLES][MAX_SHOTS];   // Index in course.clubs, -1 = keiner
static int putts[MAX_HOLES];
// Wo der Ball auf dem Grün liegt: Ende des letzten Schlags. Erst danach
// zählen Putts. has_ball_pos = false, wenn beim Markieren kein GPS da war.
static bool ball_marked[MAX_HOLES];
static bool has_ball_pos[MAX_HOLES];
static point_t ball_pos[MAX_HOLES];

// Grün-Modus des aktuellen Lochs: aus, an (Putts zählen) oder vom Spieler
// weggeklickt ("Nicht putten"; erst nach Verlassen des Grüns wieder scharf).
typedef enum { GREEN_OFF, GREEN_ON, GREEN_DISMISSED } green_state_t;
static green_state_t green_state;
static char round_date[24];   // Beginn der Runde (UTC vom GPS), "" = noch unbekannt
static bool green_manual;   // von Hand eingeschaltet: nicht automatisch aus

// ---------------------------------------------------------------------
// Lesen
// ---------------------------------------------------------------------

static bool read_point(const cJSON *item, point_t *out)
{
    if (!cJSON_IsArray(item) || cJSON_GetArraySize(item) != 2) {
        return false;
    }
    const cJSON *lat = cJSON_GetArrayItem(item, 0), *lon = cJSON_GetArrayItem(item, 1);
    if (!cJSON_IsNumber(lat) || !cJSON_IsNumber(lon)) {
        return false;
    }
    out->lat = lat->valuedouble;
    out->lon = lon->valuedouble;
    return true;
}

// JSON → course_t. false, wenn es kein brauchbarer Platz ist.
static bool parse(const char *json, size_t length, course_t *out)
{
    cJSON *root = cJSON_ParseWithLength(json, length);
    if (root == NULL) {
        return false;
    }
    memset(out, 0, sizeof *out);
    bool ok = false;
    const cJSON *version = cJSON_GetObjectItem(root, "v");
    const cJSON *name = cJSON_GetObjectItem(root, "name");
    const cJSON *layout = cJSON_GetObjectItem(root, "layout");
    const cJSON *holes = cJSON_GetObjectItem(root, "holes");
    if (cJSON_IsNumber(version) && version->valueint == 1 && cJSON_IsString(name) &&
        cJSON_IsArray(holes)) {
        const cJSON *id = cJSON_GetObjectItem(root, "id");
        if (cJSON_IsString(id)) {
            snprintf(out->id, sizeof out->id, "%s", id->valuestring);
        }
        // Anlage und Platz zusammen, wenn sie sich unterscheiden
        if (cJSON_IsString(layout) && strcmp(layout->valuestring, name->valuestring) != 0) {
            snprintf(out->name, sizeof out->name, "%s %s", name->valuestring,
                     layout->valuestring);
        } else {
            snprintf(out->name, sizeof out->name, "%s", name->valuestring);
        }
        // "c": [["driver", "Driver", 210], ...], vom längsten zum kürzesten
        const cJSON *club;
        cJSON_ArrayForEach(club, cJSON_GetObjectItem(root, "c")) {
            const cJSON *key = cJSON_GetArrayItem(club, 0);
            const cJSON *label = cJSON_GetArrayItem(club, 1);
            const cJSON *meters = cJSON_GetArrayItem(club, 2);
            if (out->club_count < COURSE_MAX_CLUBS && cJSON_IsString(key) &&
                cJSON_IsString(label) && cJSON_IsNumber(meters)) {
                club_t *c = &out->clubs[out->club_count++];
                snprintf(c->key, sizeof c->key, "%s", key->valuestring);
                snprintf(c->name, sizeof c->name, "%s", label->valuestring);
                c->meters = meters->valueint;
            }
        }
        const cJSON *item;
        cJSON_ArrayForEach(item, holes) {
            if (out->hole_count == MAX_HOLES) {
                break;
            }
            hole_t *hole = &out->holes[out->hole_count];
            const cJSON *number = cJSON_GetObjectItem(item, "n");
            if (!cJSON_IsNumber(number)) {
                continue;
            }
            hole->number = number->valueint;
            const cJSON *par = cJSON_GetObjectItem(item, "p");
            hole->par = cJSON_IsNumber(par) ? par->valueint : 0;
            hole->has_green = read_point(cJSON_GetObjectItem(item, "g"), &hole->green);
            hole->has_tee = read_point(cJSON_GetObjectItem(item, "t"), &hole->tee);
            const cJSON *outline = cJSON_GetObjectItem(item, "o");
            const cJSON *p;
            cJSON_ArrayForEach(p, outline) {
                if (hole->outline_count < MAX_OUTLINE &&
                    read_point(p, &hole->outline[hole->outline_count])) {
                    hole->outline_count++;
                }
            }
            out->hole_count++;
        }
        ok = out->hole_count > 0;
    }
    cJSON_Delete(root);
    return ok;
}

// Ganze Datei in den Speicher (PSRAM). Aufrufer gibt mit free() frei.
static char *read_file(const char *path, size_t *length)
{
    FILE *file = fopen(path, "rb");
    if (file == NULL) {
        return NULL;
    }
    fseek(file, 0, SEEK_END);
    long size = ftell(file);
    fseek(file, 0, SEEK_SET);
    char *data = NULL;
    if (size > 0 && size <= MAX_FILE) {
        data = heap_caps_malloc(size + 1, MALLOC_CAP_SPIRAM);
        if (data && fread(data, 1, size, file) == (size_t)size) {
            data[size] = '\0';
            *length = size;
        } else {
            free(data);
            data = NULL;
        }
    }
    fclose(file);
    return data;
}

static void notify_change(void)
{
    if (change_cb) {
        change_cb();
    }
}

// ---------------------------------------------------------------------
// Liste der gespeicherten Plätze
// ---------------------------------------------------------------------

static course_entry_t entries[COURSE_MAX_ENTRIES];
static int entry_count;
static int list_version;
static SemaphoreHandle_t load_lock;   // für das grosse Lade-Zwischenlager

// Liest alle *.JSN im Ordner (Name und Lochzahl für die Liste).
static void scan_courses(void)
{
    static course_t scratch;
    static course_entry_t found[COURSE_MAX_ENTRIES];   // 3 KB: nicht auf den Stack
    int count = 0;
    DIR *dir = opendir(COURSE_DIR);
    struct dirent *item;
    while (dir && (item = readdir(dir)) != NULL && count < COURSE_MAX_ENTRIES) {
        const char *dot = strrchr(item->d_name, '.');
        if (dot == NULL || strcasecmp(dot, ".JSN") != 0 ||
            strlen(item->d_name) >= sizeof found[0].file) {
            continue;
        }
        char path[64];
        snprintf(path, sizeof path, COURSE_DIR "/%s", item->d_name);
        size_t length = 0;
        char *json = read_file(path, &length);
        xSemaphoreTake(load_lock, portMAX_DELAY);
        if (json && parse(json, length, &scratch)) {
            course_entry_t *e = &found[count++];
            strlcpy(e->file, item->d_name, sizeof e->file);
            snprintf(e->name, sizeof e->name, "%s", scratch.name);
            e->hole_count = scratch.hole_count;
        }
        xSemaphoreGive(load_lock);
        free(json);
    }
    if (dir) {
        closedir(dir);
    }
    // Alphabetisch, wie in der App
    for (int i = 1; i < count; i++) {
        for (int j = i; j > 0 && strcasecmp(found[j - 1].name, found[j].name) > 0; j--) {
            course_entry_t t = found[j];
            found[j] = found[j - 1];
            found[j - 1] = t;
        }
    }
    xSemaphoreTake(lock, portMAX_DELAY);
    memcpy(entries, found, sizeof found);
    entry_count = count;
    list_version++;
    xSemaphoreGive(lock);
    ESP_LOGI(TAG, "%d Plätze auf der Karte", count);
}

int course_list(course_entry_t *out, int max, int *version)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    int n = entry_count < max ? entry_count : max;
    memcpy(out, entries, n * sizeof *out);
    if (version) {
        *version = list_version;
    }
    xSemaphoreGive(lock);
    return n;
}

// Merkt sich die laufende Runde: Datei und Loch (für den nächsten Start).
static void save_active(const char *file, int hole)
{
    FILE *f = fopen(ACTIVE_FILE, "w");
    if (f) {
        fprintf(f, "%s %d\n", file, hole);
        fclose(f);
    }
}

static bool load_and_start(const char *file, int hole)
{
    char path[64];
    snprintf(path, sizeof path, COURSE_DIR "/%s", file);
    size_t length = 0;
    char *json = read_file(path, &length);
    static course_t loaded;   // gross: nicht auf den Stack
    xSemaphoreTake(load_lock, portMAX_DELAY);
    bool ok = json && parse(json, length, &loaded);
    if (ok) {
        xSemaphoreTake(lock, portMAX_DELAY);
        course = loaded;
        active = true;
        hole_index = hole >= 0 && hole < loaded.hole_count ? hole : 0;
        snprintf(active_file, sizeof active_file, "%s", file);
        xSemaphoreGive(lock);
    }
    xSemaphoreGive(load_lock);
    free(json);
    if (!ok) {
        ESP_LOGW(TAG, "Platz %s nicht lesbar", path);
    }
    return ok;
}

// ---------------------------------------------------------------------
// Schläge
// ---------------------------------------------------------------------

// Schreibt die Runde (Aufruf mit lock). Einfaches Textformat, das auch die
// App liest (lib/tracker/tracker_round.dart):
//   course C1A2B3C4.JSN
//   id <Kennung der App>          name <Anzeigename>
//   date 2026-12-14T09:30:00Z     (fehlt, solange das GPS keine Zeit kennt)
//   hole <Nummer> <Par> <Meter Abschlag-Grün, 0 = unbekannt> (pro Loch, in
//                                  der Reihenfolge: Index = Loch 0-basiert)
//   shot <Loch 0-basiert> <Breite> <Länge>
//   club <Loch> <Schlag 0-basiert> <Schlüssel der App>
//   ball <Loch> <mit Position 0/1> <Breite> <Länge>
//   putts <Loch> <Anzahl>
static double distance(double lat1, double lon1, double lat2, double lon2);

static void save_round_locked(void)
{
    if (round_date[0] == '\0') {
        gps_state_t gps;
        gps_get_state(&gps);
        snprintf(round_date, sizeof round_date, "%s", gps.utc);
    }
    mkdir(ROUND_DIR, 0775);
    FILE *file = fopen(ROUND_FILE, "w");
    if (file == NULL) {
        ESP_LOGW(TAG, "Runde nicht speicherbar");
        return;
    }
    fprintf(file, "course %s\n", active_file);
    fprintf(file, "id %s\n", course.id);
    fprintf(file, "name %s\n", course.name);
    if (round_date[0]) {
        fprintf(file, "date %s\n", round_date);
    }
    for (int h = 0; h < course.hole_count; h++) {
        const hole_t *hole = &course.holes[h];
        int length = hole->has_tee && hole->has_green
                         ? (int)lround(distance(hole->tee.lat, hole->tee.lon, hole->green.lat,
                                                hole->green.lon))
                         : 0;
        fprintf(file, "hole %d %d %d\n", hole->number, hole->par, length);
    }
    for (int h = 0; h < course.hole_count; h++) {
        for (int i = 0; i < shot_count[h]; i++) {
            fprintf(file, "shot %d %.7f %.7f\n", h, shots[h][i].lat, shots[h][i].lon);
            int c = shot_club[h][i];
            if (c >= 0 && c < course.club_count) {
                fprintf(file, "club %d %d %s\n", h, i, course.clubs[c].key);
            }
        }
        if (ball_marked[h]) {
            fprintf(file, "ball %d %d %.7f %.7f\n", h, has_ball_pos[h], ball_pos[h].lat,
                    ball_pos[h].lon);
        }
        if (putts[h] > 0) {
            fprintf(file, "putts %d %d\n", h, putts[h]);
        }
    }
    fclose(file);
}

// Liest die Schläge, falls ROUND_FILE zu diesem Platz gehört (mit lock).
static void load_round_locked(const char *file_name)
{
    memset(shot_count, 0, sizeof shot_count);
    memset(putts, 0, sizeof putts);
    memset(ball_marked, 0, sizeof ball_marked);
    round_date[0] = '\0';
    FILE *file = fopen(ROUND_FILE, "r");
    if (file == NULL) {
        return;
    }
    char line[200], name[32] = "";
    while (fgets(line, sizeof line, file)) {
        int h, n;
        double lat, lon;
        char key[24];
        if (sscanf(line, "course %31s", name) == 1) {
            if (strcmp(name, file_name) != 0) {
                break;   // andere Runde: nicht übernehmen
            }
        } else if (sscanf(line, "date %23s", round_date) == 1) {
            // gelesen
        } else if (sscanf(line, "shot %d %lf %lf", &h, &lat, &lon) == 3 && h >= 0 &&
                   h < MAX_HOLES && shot_count[h] < MAX_SHOTS) {
            shot_club[h][shot_count[h]] = -1;
            shots[h][shot_count[h]++] = (point_t){lat, lon};
        } else if (sscanf(line, "club %d %d %23s", &h, &n, key) == 3 && h >= 0 &&
                   h < MAX_HOLES && n >= 0 && n < shot_count[h]) {
            for (int c = 0; c < course.club_count; c++) {
                if (strcmp(course.clubs[c].key, key) == 0) {
                    shot_club[h][n] = c;
                }
            }
        } else if (sscanf(line, "putts %d %d", &h, &n) == 2 && h >= 0 && h < MAX_HOLES) {
            putts[h] = n;
        } else if (sscanf(line, "ball %d %d %lf %lf", &h, &n, &lat, &lon) == 4 && h >= 0 &&
                   h < MAX_HOLES) {
            ball_marked[h] = true;
            has_ball_pos[h] = n != 0;
            ball_pos[h] = (point_t){lat, lon};
        }
    }
    fclose(file);
}

// Beendete Runde aufheben: CURRENT.TXT → R0001.TXT, R0002.TXT ... (für die
// spätere Übertragung in die App). Runden ohne Schlag werden gelöscht.
static void archive_round(void)
{
    FILE *file = fopen(ROUND_FILE, "r");
    if (file == NULL) {
        return;
    }
    char line[200];
    bool has_shot = false;
    while (!has_shot && fgets(line, sizeof line, file)) {
        has_shot = strncmp(line, "shot ", 5) == 0 || strncmp(line, "putts ", 6) == 0 ||
                   strncmp(line, "ball ", 5) == 0;
    }
    fclose(file);
    if (!has_shot) {
        remove(ROUND_FILE);
        return;
    }
    for (int i = 1; i < 10000; i++) {
        char path[48];
        // Auch schon übertragene (S0001.TXT) belegen die Nummer
        char sent[48];
        snprintf(path, sizeof path, ROUND_DIR "/R%04d.TXT", i);
        snprintf(sent, sizeof sent, ROUND_DIR "/S%04d.TXT", i);
        struct stat info;
        if (stat(path, &info) != 0 && stat(sent, &info) != 0) {
            rename(ROUND_FILE, path);
            ESP_LOGI(TAG, "Runde aufgehoben: %s", path);
            return;
        }
    }
}

int course_mark_shot(double lat, double lon)
{
    int count = 0;
    xSemaphoreTake(lock, portMAX_DELAY);
    if (active && shot_count[hole_index] < MAX_SHOTS) {
        shot_club[hole_index][shot_count[hole_index]] = -1;
        shots[hole_index][shot_count[hole_index]++] = (point_t){lat, lon};
        count = shot_count[hole_index];
        save_round_locked();
    }
    xSemaphoreGive(lock);
    if (count > 0) {
        notify_change();
    }
    return count;
}

bool course_undo_shot(void)
{
    bool removed = false;
    xSemaphoreTake(lock, portMAX_DELAY);
    if (active && shot_count[hole_index] > 0) {
        shot_count[hole_index]--;
        removed = true;
        save_round_locked();
    }
    xSemaphoreGive(lock);
    if (removed) {
        notify_change();
    }
    return removed;
}

// Putts auf dem aktuellen Loch um delta ändern. Gibt die neue Zahl zurück,
// -1 = nichts geändert.
static int change_putts(int delta)
{
    int count = -1;
    xSemaphoreTake(lock, portMAX_DELAY);
    if (active && ball_marked[hole_index] && putts[hole_index] + delta >= 0 &&
        putts[hole_index] + delta <= 20) {
        putts[hole_index] += delta;
        count = putts[hole_index];
        save_round_locked();
    }
    xSemaphoreGive(lock);
    if (count >= 0) {
        notify_change();
    }
    return count;
}

int course_add_putt(void)
{
    return change_putts(1);
}

bool course_mark_ball(double lat, double lon, bool fix)
{
    bool done = false;
    xSemaphoreTake(lock, portMAX_DELAY);
    if (active && !ball_marked[hole_index]) {
        ball_marked[hole_index] = true;
        has_ball_pos[hole_index] = fix;
        ball_pos[hole_index] = (point_t){lat, lon};
        done = true;
        save_round_locked();
    }
    xSemaphoreGive(lock);
    if (done) {
        notify_change();
    }
    return done;
}

int course_undo_green(void)
{
    if (change_putts(-1) >= 0) {
        return 1;
    }
    bool removed = false;
    xSemaphoreTake(lock, portMAX_DELAY);
    if (active && ball_marked[hole_index]) {
        ball_marked[hole_index] = false;
        removed = true;
        save_round_locked();
    }
    xSemaphoreGive(lock);
    if (removed) {
        notify_change();
        return 2;
    }
    return 0;
}

void course_enter_green(void)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    bool changed = active && green_state != GREEN_ON;
    if (changed) {
        green_state = GREEN_ON;
        green_manual = true;
    }
    xSemaphoreGive(lock);
    if (changed) {
        notify_change();
    }
}

void course_dismiss_green(void)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    bool changed = green_state == GREEN_ON;
    if (changed) {
        green_state = GREEN_DISMISSED;
        green_manual = false;
    }
    xSemaphoreGive(lock);
    if (changed) {
        notify_change();
    }
}

bool course_start(const char *file)
{
    archive_round();   // falls noch eine alte Runde herumliegt
    if (!load_and_start(file, 0)) {
        return false;
    }
    xSemaphoreTake(lock, portMAX_DELAY);
    memset(shot_count, 0, sizeof shot_count);
    memset(putts, 0, sizeof putts);
    memset(ball_marked, 0, sizeof ball_marked);
    green_state = GREEN_OFF;
    green_manual = false;
    round_date[0] = '\0';
    save_round_locked();
    xSemaphoreGive(lock);
    save_active(file, 0);
    ESP_LOGI(TAG, "Runde gestartet: %s", course.name);
    notify_change();
    return true;
}

void course_stop(void)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    active = false;
    active_file[0] = '\0';
    xSemaphoreGive(lock);
    remove(ACTIVE_FILE);
    archive_round();
    ESP_LOGI(TAG, "Runde beendet");
    notify_change();
}

void course_init(void (*on_change)(void))
{
    lock = xSemaphoreCreateMutex();
    load_lock = xSemaphoreCreateMutex();
    change_cb = on_change;
    scan_courses();

    // Lief eine Runde, als der Tracker ausging? (active.txt: Datei und Loch)
    FILE *file = fopen(ACTIVE_FILE, "r");
    if (file != NULL) {
        char name[32] = "";
        int hole = 0;
        int n = fscanf(file, "%31s %d", name, &hole);
        fclose(file);
        if (n >= 1 && load_and_start(name, n == 2 ? hole : 0)) {
            xSemaphoreTake(lock, portMAX_DELAY);
            load_round_locked(name);
            xSemaphoreGive(lock);
            ESP_LOGI(TAG, "Runde geht weiter: %s, Loch %d", course.name, hole + 1);
        }
    }
    notify_change();
}

// ---------------------------------------------------------------------
// Speichern
// ---------------------------------------------------------------------

// Kurzer, fester Dateiname aus der ID ("C1A2B3C4.JSN"): FNV-1a-Prüfsumme.
// 8.3-Namen gehen auf jeder FAT-Karte, auch ohne lange Dateinamen.
static void file_name_for(const char *id, char *out, size_t size)
{
    uint32_t hash = 2166136261u;
    for (const char *c = id; *c; c++) {
        hash = (hash ^ (uint8_t)*c) * 16777619u;
    }
    snprintf(out, size, "C%07lX.JSN", (unsigned long)(hash & 0x0FFFFFFF));
}

const char *course_store(const char *json, size_t length)
{
    static course_t received;   // gross: nicht auf den Stack
    xSemaphoreTake(load_lock, portMAX_DELAY);
    bool ok = parse(json, length, &received);
    xSemaphoreGive(load_lock);
    if (!ok) {
        return "json";
    }
    // ID für den Dateinamen: gleicher Platz → gleiche Datei (überschreiben)
    char id[128] = "";
    cJSON *root = cJSON_ParseWithLength(json, length);
    const cJSON *id_item = root ? cJSON_GetObjectItem(root, "id") : NULL;
    snprintf(id, sizeof id, "%s", cJSON_IsString(id_item) ? id_item->valuestring : received.name);
    cJSON_Delete(root);

    char name[16];
    file_name_for(id, name, sizeof name);
    char path[64];
    snprintf(path, sizeof path, COURSE_DIR "/%s", name);

    mkdir(COURSE_DIR, 0775);   // schlägt fehl, wenn es ihn schon gibt: egal
    FILE *file = fopen(path, "wb");
    if (file == NULL) {
        return "sd";
    }
    bool written = fwrite(json, 1, length, file) == length;
    fclose(file);
    if (!written) {
        return "sd";
    }
    ESP_LOGI(TAG, "Platz gespeichert: %s (%s, %d Löcher)", received.name, path,
             received.hole_count);

    // Läuft gerade genau dieser Platz, die neuen Daten gleich übernehmen
    xSemaphoreTake(lock, portMAX_DELAY);
    bool playing = active && strcmp(active_file, name) == 0;
    int hole = hole_index;
    xSemaphoreGive(lock);
    if (playing) {
        load_and_start(name, hole);
    }
    scan_courses();
    notify_change();
    return NULL;
}

void course_step_hole(int delta)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    bool changed = active && course.hole_count > 0;
    if (changed) {
        hole_index = (hole_index + delta + course.hole_count) % course.hole_count;
        green_state = GREEN_OFF;
        green_manual = false;
    }
    char file[16];
    snprintf(file, sizeof file, "%s", active_file);
    int hole = hole_index;
    xSemaphoreGive(lock);
    if (changed) {
        save_active(file, hole);   // Loch merken, falls der Akku ausgeht
    }
    if (changed) {
        notify_change();
    }
}

// ---------------------------------------------------------------------
// Distanzen
// ---------------------------------------------------------------------

// Abstand zweier Punkte in Metern (Haversine, Erde als Kugel). Auf
// Golfdistanzen genauer als nötig.
static double distance(double lat1, double lon1, double lat2, double lon2)
{
    const double r = 6371000.0, rad = M_PI / 180.0;
    double dlat = (lat2 - lat1) * rad, dlon = (lon2 - lon1) * rad;
    double a = sin(dlat / 2) * sin(dlat / 2) +
               cos(lat1 * rad) * cos(lat2 * rad) * sin(dlon / 2) * sin(dlon / 2);
    return 2 * r * atan2(sqrt(a), sqrt(1 - a));
}

// Lokale Ebene um (lat0, lon0) in Metern: x nach Osten, y nach Norden.
// Auf ein Grün (wenige Dutzend Meter) genau genug.
static void to_local(double lat0, double lon0, double lat, double lon, double *x, double *y)
{
    const double m = 6371000.0 * M_PI / 180.0;
    *x = (lon - lon0) * m * cos(lat0 * M_PI / 180.0);
    *y = (lat - lat0) * m;
}

// Steht (lat, lon) auf dem Grün? edge = Abstand zum Rand in Metern.
// Ohne Umriss: Kreis mit 12 m um die Mitte.
static bool on_green(const hole_t *hole, double lat, double lon, double *edge)
{
    if (hole->outline_count < 3) {
        double d = distance(lat, lon, hole->green.lat, hole->green.lon);
        *edge = fabs(d - 12.0);
        return d <= 12.0;
    }
    bool inside = false;
    double nearest = 1e9;
    int n = hole->outline_count;
    for (int i = 0, j = n - 1; i < n; j = i++) {
        double xi, yi, xj, yj;
        to_local(lat, lon, hole->outline[i].lat, hole->outline[i].lon, &xi, &yi);
        to_local(lat, lon, hole->outline[j].lat, hole->outline[j].lon, &xj, &yj);
        // Strahl nach Osten ab dem Standort (0,0): Kanten zählen
        if ((yi > 0) != (yj > 0) && 0 < xi + (0 - yi) * (xj - xi) / (yj - yi)) {
            inside = !inside;
        }
        // Abstand zur Kante i-j
        double dx = xj - xi, dy = yj - yi, len2 = dx * dx + dy * dy;
        double t = len2 > 0 ? fmax(0, fmin(1, -(xi * dx + yi * dy) / len2)) : 0;
        nearest = fmin(nearest, hypot(xi + t * dx, yi + t * dy));
    }
    *edge = nearest;
    return inside;
}

// Grün-Modus nachführen (mit lock). Rein = auf dem Grün; raus erst, wenn
// man mindestens GREEN_EXIT_M daneben steht, damit GPS-Zittern am Rand den
// Modus nicht ständig umschaltet.
#define GREEN_EXIT_M 4.0
static void update_green_locked(const hole_t *hole, double lat, double lon)
{
    double edge;
    bool inside = on_green(hole, lat, lon, &edge);
    bool clearly_off = !inside && edge > GREEN_EXIT_M;
    if (green_state == GREEN_OFF && inside) {
        green_state = GREEN_ON;
        ESP_LOGI(TAG, "Auf dem Grün");
    } else if (green_state != GREEN_OFF && clearly_off && !green_manual) {
        green_state = GREEN_OFF;   // auch "Nicht putten" ist damit vorbei
        ESP_LOGI(TAG, "Grün verlassen");
    }
}

void course_view(double lat, double lon, bool fix, course_view_t *out)
{
    memset(out, 0, sizeof *out);
    out->front = out->back = -1;
    if (lock == NULL) {
        return;
    }
    xSemaphoreTake(lock, portMAX_DELAY);
    if (active) {
        const hole_t *hole = &course.holes[hole_index];
        out->active = true;
        snprintf(out->name, sizeof out->name, "%s", course.name);
        out->hole_number = hole->number;
        out->hole_count = course.hole_count;
        out->par = hole->par;
        out->has_green = hole->has_green;
        out->shots = shot_count[hole_index];
        out->putts = putts[hole_index];
        if (hole->has_green && fix) {
            update_green_locked(hole, lat, lon);
        }
        out->green_mode = green_state == GREEN_ON;
        out->green_dismissed = green_state == GREEN_DISMISSED;
        out->ball_marked = ball_marked[hole_index];
        out->last_shot = -1;
        if (out->shots > 0 && fix) {
            // Wie weit von der letzten Schlagstelle bis hier: am Ball
            // angekommen = Länge des letzten Schlags
            const point_t *last = &shots[hole_index][out->shots - 1];
            out->last_shot = (int)lround(distance(lat, lon, last->lat, last->lon));
        }
        if (hole->has_green && fix) {
            // Wie in der App (Green.distancesFrom): vorne = nächster Punkt
            // des Rands, hinten = weitester, nie hinter bzw. vor der Mitte.
            double center = distance(lat, lon, hole->green.lat, hole->green.lon);
            out->has_distance = true;
            out->center = (int)lround(center);
            if (hole->outline_count > 0) {
                double nearest = 1e9, farthest = 0;
                for (int i = 0; i < hole->outline_count; i++) {
                    double d = distance(lat, lon, hole->outline[i].lat, hole->outline[i].lon);
                    nearest = fmin(nearest, d);
                    farthest = fmax(farthest, d);
                }
                out->front = (int)lround(fmin(nearest, center));
                out->back = (int)lround(fmax(farthest, center));
            }
        }
    }
    xSemaphoreGive(lock);
}

#ifdef SCREENSHOT
void course_print_state(void)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    printf("S {\"active\":%s,\"hole\":%d,\"file\":\"%s\",\"green\":%d,\"putts\":%d,\"ball\":%d,\"shots\":[",
           active ? "true" : "false", active ? course.holes[hole_index].number : 0, active_file,
           (int)green_state, active ? putts[hole_index] : 0, active && ball_marked[hole_index]);
    if (active) {
        for (int i = 0; i < shot_count[hole_index]; i++) {
            printf("%s[%.7f,%.7f]", i ? "," : "", shots[hole_index][i].lat,
                   shots[hole_index][i].lon);
        }
    }
    printf("]}\n");
    xSemaphoreGive(lock);
}

void course_print_active_json(void)
{
    char file[16];
    xSemaphoreTake(lock, portMAX_DELAY);
    snprintf(file, sizeof file, "%s", active_file);
    xSemaphoreGive(lock);
    char path[64];
    snprintf(path, sizeof path, COURSE_DIR "/%s", file);
    size_t length = 0;
    char *json = file[0] ? read_file(path, &length) : NULL;
    // Eine Zeile; Zeilenumbrüche im JSON wären erlaubt, kommen aber nicht vor
    printf("C %s\n", json ? json : "{}");
    free(json);
}

bool course_demo_position(double *lat, double *lon)
{
    bool ok = false;
    xSemaphoreTake(lock, portMAX_DELAY);
    if (active) {
        const hole_t *hole = &course.holes[hole_index];
        if (hole->has_tee && hole->has_green) {
            // 60 % vom Abschlag zum Grün: typischer zweiter Schlag
            *lat = hole->tee.lat + 0.6 * (hole->green.lat - hole->tee.lat);
            *lon = hole->tee.lon + 0.6 * (hole->green.lon - hole->tee.lon);
            ok = true;
        }
    }
    xSemaphoreGive(lock);
    return ok;
}
#endif

// ---------------------------------------------------------------------
// Fertige Runden für die App
// ---------------------------------------------------------------------

// Nur Namen wie "R0001" (Pfad selbst zusammensetzen, nichts vom Handy
// übernehmen)
static bool round_path(const char *name, char prefix, char *path, size_t size)
{
    if (strlen(name) != 5 || name[0] != 'R') {
        return false;
    }
    for (int i = 1; i < 5; i++) {
        if (name[i] < '0' || name[i] > '9') {
            return false;
        }
    }
    snprintf(path, size, ROUND_DIR "/%c%s.TXT", prefix, name + 1);
    return true;
}

int course_unsent_rounds(char names[][8], int max)
{
    int count = 0;
    DIR *dir = opendir(ROUND_DIR);
    if (dir == NULL) {
        return 0;
    }
    struct dirent *entry;
    while (count < max && (entry = readdir(dir)) != NULL) {
        const char *n = entry->d_name;
        if (strlen(n) == 9 && (n[0] == 'R' || n[0] == 'r') && strcasecmp(n + 5, ".TXT") == 0) {
            snprintf(names[count], 8, "R%.4s", n + 1);
            count++;
        }
    }
    closedir(dir);
    return count;
}

int course_read_round(const char *name, long offset, char *out, int max, long *total)
{
    char path[48];
    if (!round_path(name, 'R', path, sizeof path)) {
        return -1;
    }
    FILE *file = fopen(path, "r");
    if (file == NULL) {
        return -1;
    }
    fseek(file, 0, SEEK_END);
    *total = ftell(file);
    fseek(file, offset, SEEK_SET);
    int length = fread(out, 1, max, file);
    fclose(file);
    return length;
}

bool course_round_sent(const char *name)
{
    char from[48], to[48];
    if (!round_path(name, 'R', from, sizeof from) || !round_path(name, 'S', to, sizeof to)) {
        return false;
    }
    remove(to);
    bool ok = rename(from, to) == 0;
    if (ok) {
        ESP_LOGI(TAG, "Runde übertragen: %s", name);
    }
    return ok;
}

// ---------------------------------------------------------------------
// Schläger
// ---------------------------------------------------------------------

int course_clubs(char names[][24], int max)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    int count = active ? course.club_count : 0;
    if (count > max) {
        count = max;
    }
    for (int i = 0; i < count; i++) {
        snprintf(names[i], 24, "%s", course.clubs[i].name);
    }
    xSemaphoreGive(lock);
    return count;
}

int course_suggest_club(double lat, double lon)
{
    int best = -1;
    xSemaphoreTake(lock, portMAX_DELAY);
    const hole_t *hole = active ? &course.holes[hole_index] : NULL;
    if (hole && hole->has_green && course.club_count > 0) {
        // Der Schläger, dessen Distanz am nächsten an der Distanz zum Grün
        // liegt (wie der Tipp in der App, nur ohne Ziel)
        double left = distance(lat, lon, hole->green.lat, hole->green.lon);
        double best_gap = 1e9;
        for (int i = 0; i < course.club_count; i++) {
            double gap = fabs(course.clubs[i].meters - left);
            if (gap < best_gap) {
                best_gap = gap;
                best = i;
            }
        }
    } else if (active && course.club_count > 0) {
        best = 0;
    }
    xSemaphoreGive(lock);
    return best;
}

void course_set_last_club(int club)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    int n = active ? shot_count[hole_index] : 0;
    if (n > 0 && club >= -1 && club < course.club_count) {
        shot_club[hole_index][n - 1] = club;
        save_round_locked();
    }
    xSemaphoreGive(lock);
}
