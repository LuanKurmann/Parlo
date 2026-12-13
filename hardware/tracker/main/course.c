// Golfplätze auf dem Tracker, siehe course.h.
//
// Mehrere Tasks greifen zu: Bluetooth (neuer Platz), Tasten (Loch
// wechseln), GPS (Distanzen). Darum schützt ein Mutex ("gegenseitiger
// Ausschluss") die Daten: Wer sie liest oder ändert, nimmt ihn zuerst.

#include "course.h"

#include <math.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

#include "bsp/esp-bsp.h"
#include "cJSON.h"
#include "esp_log.h"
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

typedef struct {
    char name[64];
    int hole_count;
    hole_t holes[MAX_HOLES];
} course_t;

static course_t course;        // aktiver Platz
static bool active;
static int hole_index;         // 0-basiert in course.holes
static SemaphoreHandle_t lock;
static void (*change_cb)(void);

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
        // Anlage und Platz zusammen, wenn sie sich unterscheiden
        if (cJSON_IsString(layout) && strcmp(layout->valuestring, name->valuestring) != 0) {
            snprintf(out->name, sizeof out->name, "%s %s", name->valuestring,
                     layout->valuestring);
        } else {
            snprintf(out->name, sizeof out->name, "%s", name->valuestring);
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

void course_init(void (*on_change)(void))
{
    lock = xSemaphoreCreateMutex();
    change_cb = on_change;

    // Welcher Platz war aktiv? (Dateiname in active.txt)
    char path[96] = "";
    FILE *file = fopen(ACTIVE_FILE, "r");
    if (file == NULL) {
        ESP_LOGI(TAG, "Kein aktiver Platz");
        return;
    }
    char name[32] = "";
    fgets(name, sizeof name, file);
    fclose(file);
    name[strcspn(name, "\r\n")] = '\0';
    snprintf(path, sizeof path, COURSE_DIR "/%s", name);

    size_t length = 0;
    char *json = read_file(path, &length);
    static course_t loaded;   // gross: nicht auf den Stack
    if (json && parse(json, length, &loaded)) {
        xSemaphoreTake(lock, portMAX_DELAY);
        course = loaded;
        active = true;
        hole_index = 0;
        xSemaphoreGive(lock);
        ESP_LOGI(TAG, "Aktiver Platz: %s, %d Löcher", course.name, course.hole_count);
        notify_change();
    } else {
        ESP_LOGW(TAG, "Platz %s nicht lesbar", path);
    }
    free(json);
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
    if (!parse(json, length, &received)) {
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
    file = written ? fopen(ACTIVE_FILE, "w") : NULL;
    if (file == NULL) {
        return "sd";
    }
    fprintf(file, "%s\n", name);
    fclose(file);

    xSemaphoreTake(lock, portMAX_DELAY);
    course = received;
    active = true;
    hole_index = 0;
    xSemaphoreGive(lock);
    ESP_LOGI(TAG, "Platz gespeichert: %s (%s, %d Löcher)", received.name, path,
             received.hole_count);
    notify_change();
    return NULL;
}

void course_step_hole(int delta)
{
    xSemaphoreTake(lock, portMAX_DELAY);
    bool changed = active && course.hole_count > 0;
    if (changed) {
        hole_index = (hole_index + delta + course.hole_count) % course.hole_count;
    }
    xSemaphoreGive(lock);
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
