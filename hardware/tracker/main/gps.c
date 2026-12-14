// GPS-Modul LC76G über I2C lesen und NMEA-Sätze auswerten.
//
// Das Modul spricht nicht wie die meisten GPS über eine serielle
// Leitung (UART), sondern über I2C. Ablauf laut Quectel ("LC26G(AB)&LC76G
// Series I2C Application Note"):
//   1. Befehl an Adresse 0x50: "wie viele Bytes liegen bereit?"
//   2. 4 Bytes von Adresse 0x54 lesen: die Länge (Little Endian)
//   3. Befehl an 0x50: "gib mir so viele Bytes"
//   4. Die Bytes von 0x54 lesen: Text mit NMEA-Sätzen ($GNRMC, $GNGGA ...)
//
// Stolpersteine (gefunden mit main/probe.c, siehe README):
// - Pro Abholung höchstens 1024 Bytes (wie in Quectels Beispielcode).
//   Grössere Abholungen lehnt das Modul ab, dann läuft sein Speicher voll.
// - Läuft der Speicher voll (rund 9 KB), schläft das Senden ein, bis das
//   Modul einen Befehl bekommt. Darum schicken wir einen harmlosen Befehl
//   ($PAIR021, Firmware-Version), wenn 3 s lang nichts kommt.
// - Lehnt das Modul einen Schritt ab, ist es beschäftigt: nicht sofort
//   nachfassen, sondern im nächsten Durchgang neu mit dem Befehl beginnen.
// - Startet der ESP neu, während das Modul gerade Daten schickt, bleibt
//   es mitten in der Übertragung stecken und lehnt danach 30–60 s lang
//   alles ab. Darum ganz am Anfang gps_flush_bus(): genug Takte, damit
//   es die angefangene Übertragung zu Ende bringt.
// - EXIO7 am Erweiterungschip (laut Waveshare "GPS_RST") setzt das Modul
//   nicht zurück, getestet: Die Daten laufen ohne Lücke weiter.

#include "gps.h"

#include <stdlib.h>
#include <string.h>

#include "bsp/esp-bsp.h"
#include "driver/gpio.h"
#include "driver/i2c_master.h"
#include "esp_rom_sys.h"
#include "esp_log.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"

static const char *TAG = "gps";

#define GPS_ADDR_WRITE 0x50
#define GPS_ADDR_READ  0x54
#define GPS_ADDR_DATA  0x58   // hierhin gehen Befehle an das Modul
#define GPS_POLL_MS    500    // so oft abholen
#define GPS_I2C_HZ     100000   // Modul verträgt laut Beispiel 100 kHz
#define GPS_MAX_READ   1024     // höchstens so viel pro Abholung
#define GPS_SILENT_WAKE 3000    // so lange still (ms): Modul wecken
#define GPS_TIMEOUT_MS 1000
#define GPS_FLUSH_CLOCKS (1024 * 9 + 100)   // siehe gps_flush_bus()

static i2c_master_dev_handle_t dev_write;
static i2c_master_dev_handle_t dev_read;
static i2c_master_dev_handle_t dev_data;
static gps_state_t state;
static void (*update_cb)(const gps_state_t *);


// Sichtbare Satelliten je System (GPS, GLONASS, Galileo, BeiDou).
// Jedes System meldet seine Zahl in einem eigenen GSV-Satz.
static const char *SYSTEMS = "PLAB";
static int in_view_per_system[4];

// NMEA-Koordinate "4703.1234" + "N" in Grad umrechnen.
// Format: Grad und Minuten zusammengeschrieben (ddmm.mmmm / dddmm.mmmm).
static double nmea_to_degrees(const char *value, const char *hemisphere)
{
    double raw = atof(value);
    int degrees = (int)(raw / 100);
    double minutes = raw - degrees * 100;
    double result = degrees + minutes / 60.0;
    if (hemisphere[0] == 'S' || hemisphere[0] == 'W') {
        result = -result;
    }
    return result;
}

// Zerlegt einen Satz an den Kommas. Leere Felder bleiben erhalten
// (strtok würde sie überspringen, darum von Hand).
static int split_fields(char *sentence, char **fields, int max_fields)
{
    int count = 0;
    fields[count++] = sentence;
    for (char *c = sentence; *c && count < max_fields; c++) {
        if (*c == ',' || *c == '*') {
            *c = '\0';
            fields[count++] = c + 1;
        }
    }
    return count;
}

// Wertet einen einzelnen NMEA-Satz aus.
static void parse_sentence(char *sentence)
{
    char *f[20];
    int n = split_fields(sentence, f, 20);
    // f[0] ist z.B. "$GNGGA": die ersten 3 Zeichen nennen das System
    // (GN = mehrere Systeme, GP = GPS ...), der Rest den Satztyp.
    if (strlen(f[0]) < 6) {
        return;
    }
    const char *type = f[0] + 3;

    // GSV: Satelliten in Sicht. f[3] ist die Anzahl für dieses System,
    // f[0][2] der Buchstabe des Systems ($GPGSV -> P).
    if (strcmp(type, "GSV") == 0 && n > 3) {
        const char *system = strchr(SYSTEMS, f[0][2]);
        if (system) {
            in_view_per_system[system - SYSTEMS] = atoi(f[3]);
            state.in_view = 0;
            for (int i = 0; i < 4; i++) {
                state.in_view += in_view_per_system[i];
            }
        }
        return;
    }

    // RMC: Datum und Zeit (UTC). f[1] = hhmmss.ss, f[9] = ddmmyy; das Modul
    // kennt sie, sobald es Satelliten empfängt (auch vor dem Fix)
    // Nur mit Status "A" (gültig): ohne Fix meldet das Modul sonst ein
    // Phantasiedatum (z. B. 2080)
    if (strcmp(type, "RMC") == 0 && n > 9 && f[2][0] == 'A' && strlen(f[1]) >= 6 &&
        strlen(f[9]) == 6) {
        const char *t = f[1], *d = f[9];
        snprintf(state.utc, sizeof state.utc, "20%c%c-%c%c-%c%cT%c%c:%c%c:%c%cZ", d[4], d[5],
                 d[2], d[3], d[0], d[1], t[0], t[1], t[2], t[3], t[4], t[5]);
        return;
    }

    // GGA: Position, Fix-Qualität, Anzahl Satelliten
    if (strcmp(type, "GGA") == 0 && n > 7) {
        int quality = atoi(f[6]);
        state.satellites = atoi(f[7]);
        state.fix = quality > 0;
        if (state.fix) {
            state.latitude = nmea_to_degrees(f[2], f[3]);
            state.longitude = nmea_to_degrees(f[4], f[5]);
        }
    }
}

// Jeder Schritt genau einmal, mit festen Pausen. Lehnt das Modul ab
// (NACK), ist es beschäftigt: Dann diesen Durchgang abbrechen und beim
// nächsten (500 ms später) wieder mit dem Befehl beginnen.
// Nicht im 10-ms-Takt nachfassen, wie es Quectels Beispielcode tut:
// Das hielt unser Modul dauerhaft im "beschäftigt"-Zustand.
#define GPS_GAP_MS 10                 // Modul braucht ~10 ms zwischen Schritten
#define GPS_WAIT_BEFORE_READ_MS 100   // wie im Waveshare-Beispiel

static esp_err_t send_command(uint32_t command, uint32_t value)
{
    // Zwei 32-Bit-Wörter, Little Endian (niedrigstes Byte zuerst).
    uint8_t data[8] = {
        command & 0xFF, (command >> 8) & 0xFF, (command >> 16) & 0xFF, command >> 24,
        value & 0xFF, (value >> 8) & 0xFF, (value >> 16) & 0xFF, value >> 24,
    };
    return i2c_master_transmit(dev_write, data, sizeof data, GPS_TIMEOUT_MS);
}

static esp_err_t receive(uint8_t *buffer, size_t length, int wait_ms)
{
    vTaskDelay(pdMS_TO_TICKS(wait_ms));
    return i2c_master_receive(dev_read, buffer, length, GPS_TIMEOUT_MS);
}

// Meldet, welcher Schritt scheitert. Nur sichtbar mit Log-Stufe "Debug"
// (esp_log_level_set("gps", ESP_LOG_DEBUG)), sonst würde es das
// Protokoll füllen: Ablehnungen sind normal und gehen von selbst vorbei.
static esp_err_t check(const char *step, esp_err_t err)
{
    if (err != ESP_OK) {
        ESP_LOGD(TAG, "%s: %s", step, esp_err_to_name(err));
    }
    return err;
}

// Befehle laut Quectel: 0xAA51 = "lesen", dahinter welches Register.
#define CMD_READ_LENGTH 0xAA510008   // Wie viele Bytes liegen bereit?
#define CMD_READ_DATA   0xAA512000   // Gib mir n Bytes.
#define CMD_FREE_SPACE  0xAA510004   // Wie viel Platz hast du für Befehle?
#define CMD_WRITE_DATA  0xAA531000   // Ich schicke dir n Bytes (an 0x58).

// Einen Befehl wie "PAIR021" ans Modul schicken. "$" vorne und die
// Prüfsumme hinten ("*39") ergänzen wir hier. Die Prüfsumme ist das
// XOR aller Zeichen zwischen $ und *.
static esp_err_t send_sentence(const char *body)
{
    char sentence[96];
    uint8_t checksum = 0;
    for (const char *c = body; *c; c++) {
        checksum ^= (uint8_t)*c;
    }
    int length = snprintf(sentence, sizeof sentence, "$%s*%02X\r\n", body, checksum);

    uint8_t free_bytes[4];
    if (check("Platz-Befehl", send_command(CMD_FREE_SPACE, 4)) != ESP_OK ||
        check("Platz lesen", receive(free_bytes, 4, GPS_GAP_MS)) != ESP_OK) {
        return ESP_FAIL;
    }
    vTaskDelay(pdMS_TO_TICKS(GPS_GAP_MS));
    if (check("Schreib-Befehl", send_command(CMD_WRITE_DATA, length)) != ESP_OK) {
        return ESP_FAIL;
    }
    // Der Text selbst darf wiederholt werden (so im Diagnose-Programm
    // bewährt): Das Modul nimmt ihn oft erst beim zweiten Mal an.
    esp_err_t err = ESP_FAIL;
    for (int i = 0; i < 20 && err != ESP_OK; i++) {
        vTaskDelay(pdMS_TO_TICKS(GPS_GAP_MS));
        err = i2c_master_transmit(dev_data, (uint8_t *)sentence, length, GPS_TIMEOUT_MS);
    }
    check("Text an 0x58", err);
    return err;
}

// Weckt den Sender des Moduls, falls er eingeschlafen ist.
static void wake_module(void)
{
    esp_err_t err = send_sentence("PAIR021");
    ESP_LOGI(TAG, "Wecke GPS-Modul: %s", esp_err_to_name(err));
}

// Ein Durchgang: verfügbare Bytes abholen. Gibt die Anzahl zurück,
// -1 bei Fehler. Läuft der Puffer des Moduls voll (z. B. weil der ESP
// hing), schläft seine Sendeseite ein; der nächste Befehl weckt sie.
static int read_available(char *buffer)
{
    uint8_t len_bytes[4];
    if (check("Laenge-Befehl", send_command(CMD_READ_LENGTH, 4)) != ESP_OK ||
        check("Laenge lesen", receive(len_bytes, 4, GPS_WAIT_BEFORE_READ_MS)) != ESP_OK) {
        return -1;
    }

    uint32_t length = len_bytes[0] | (len_bytes[1] << 8) |
                      (len_bytes[2] << 16) | ((uint32_t)len_bytes[3] << 24);
    if (length == 0) {
        return 0;
    }
    if (length > GPS_MAX_READ) {
        length = GPS_MAX_READ;
    }

    vTaskDelay(pdMS_TO_TICKS(GPS_WAIT_BEFORE_READ_MS));
    if (check("Daten-Befehl", send_command(CMD_READ_DATA, length)) != ESP_OK ||
        check("Daten lesen", receive((uint8_t *)buffer, length, GPS_WAIT_BEFORE_READ_MS)) != ESP_OK) {
        return -1;
    }
    return (int)length;
}

static void gps_task(void *arg)
{
    // +1 für das abschliessende '\0' (Ende einer Zeichenkette in C)
    char *buffer = malloc(GPS_MAX_READ + 1);
    int errors = 0;
    int silent_ms = 0;

    // Nicht gleich beim Start wecken: Zuerst den Speicher leeren (er ist
    // nach einem Neustart des ESP oft voll). Einen Befehl an ein Modul
    // mit vollem Speicher zu schicken, legte es lahm. Geweckt wird
    // unten, wenn 3 s lang nichts mehr kommt.

    while (true) {
        // Lange nichts gekommen? Dann schläft der Sender vermutlich.
        // Wecken am Anfang eines Durchgangs, also nach der Pause: Direkt
        // nach einem Lesen lehnt das Modul den Befehl ab.
        if (silent_ms >= GPS_SILENT_WAKE) {
            wake_module();
            silent_ms = 0;
        }
        int length = read_available(buffer);
        if (length < 0) {
            if (++errors % 10 == 1) {
                ESP_LOGW(TAG, "Keine Antwort vom GPS-Modul");
            }
        } else {
            errors = 0;
        }
        silent_ms = length > 0 ? 0 : silent_ms + GPS_POLL_MS;
        if (length > 0) {
            state.responding = true;
            buffer[length] = '\0';
            // Zeilenweise auswerten. strtok_r ist die "wiedereintrittsfähige"
            // Variante, sicher, wenn mehrere Tasks strtok nutzen.
            char *save;
            for (char *line = strtok_r(buffer, "\r\n", &save); line;
                 line = strtok_r(NULL, "\r\n", &save)) {
                if (line[0] == '$') {
                    // Nur GGA (Position) und Antworten auf Befehle protokollieren
                    if (strstr(line, "GGA") || strstr(line, "PAIR") || strstr(line, "PQTM")) {
                        ESP_LOGI(TAG, "%s", line);
                    }
                    parse_sentence(line);
                }
            }
        }
        if (update_cb) {
            update_cb(&state);
        }
        // Ist noch mehr da (Abholung war voll), gleich weiterlesen.
        // Eine NMEA-Zeile kann dabei auf zwei Abholungen verteilt sein;
        // die angeschnittene Zeile geht verloren, die nächste Sekunde
        // bringt neue. Für den Tracker reicht das.
        vTaskDelay(pdMS_TO_TICKS(length == GPS_MAX_READ ? 10 : GPS_POLL_MS));
    }
}

#ifdef SCREENSHOT
// Diagnose: vorgetäuschte Position (Karten-Werkzeug tools/sim_map.py)
static bool sim_on;
static double sim_lat, sim_lon;

void gps_simulate(bool on, double lat, double lon)
{
    sim_on = on;
    sim_lat = lat;
    sim_lon = lon;
    if (update_cb) {
        gps_state_t now;
        gps_get_state(&now);
        update_cb(&now);   // Anzeige sofort nachführen
    }
}
#endif

void gps_get_state(gps_state_t *out)
{
    *out = state;
#ifdef SCREENSHOT
    if (sim_on) {
        out->fix = out->responding = true;
        out->latitude = sim_lat;
        out->longitude = sim_lon;
    }
#endif
}

void gps_set_callback(void (*on_update)(const gps_state_t *state))
{
    update_cb = on_update;
}

// Siehe gps.h. Läuft, bevor der I2C-Treiber die Leitungen übernimmt:
// Wir bedienen sie kurz selbst ("Bit-Banging").
void gps_flush_bus(void)
{
    gpio_config_t scl = {
        .pin_bit_mask = 1ULL << BSP_I2C_SCL,
        .mode = GPIO_MODE_INPUT_OUTPUT_OD,   // nur nach Low ziehen, wie I2C
        .pull_up_en = GPIO_PULLUP_ENABLE,
    };
    gpio_config_t sda = scl;
    sda.pin_bit_mask = 1ULL << BSP_I2C_SDA;
    gpio_set_level(BSP_I2C_SCL, 1);
    gpio_set_level(BSP_I2C_SDA, 1);
    gpio_config(&scl);
    gpio_config(&sda);   // SDA bleibt losgelassen (= kein Bestätigen)

    // Takte, bis eine angefangene Abholung (max. 1024 Bytes à 9 Takte)
    // sicher zu Ende ist. 100 kHz: 5 µs Low, 5 µs High.
    for (int i = 0; i < GPS_FLUSH_CLOCKS; i++) {
        gpio_set_level(BSP_I2C_SCL, 0);
        esp_rom_delay_us(5);
        gpio_set_level(BSP_I2C_SCL, 1);
        esp_rom_delay_us(5);
    }
    // STOP-Bedingung: SDA steigt, während SCL High ist. Damit wissen
    // alle Teilnehmer am Bus, dass die Übertragung vorbei ist.
    gpio_set_level(BSP_I2C_SCL, 0);
    esp_rom_delay_us(5);
    gpio_set_level(BSP_I2C_SDA, 0);
    esp_rom_delay_us(5);
    gpio_set_level(BSP_I2C_SCL, 1);
    esp_rom_delay_us(5);
    gpio_set_level(BSP_I2C_SDA, 1);
    esp_rom_delay_us(5);
    gpio_reset_pin(BSP_I2C_SCL);
    gpio_reset_pin(BSP_I2C_SDA);
}

void gps_start(void)
{
    // Den I2C-Bus teilt das GPS mit Touch, Sensoren usw. Das Board-Paket
    // hat ihn schon gestartet, wir hängen nur zwei "Geräte" an.
    ESP_ERROR_CHECK(bsp_i2c_init());
    i2c_master_bus_handle_t bus = bsp_i2c_get_handle();

    i2c_device_config_t cfg = {
        .dev_addr_length = I2C_ADDR_BIT_LEN_7,
        .device_address = GPS_ADDR_WRITE,
        .scl_speed_hz = GPS_I2C_HZ,
    };
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bus, &cfg, &dev_write));
    cfg.device_address = GPS_ADDR_READ;
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bus, &cfg, &dev_read));
    cfg.device_address = GPS_ADDR_DATA;
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bus, &cfg, &dev_data));

    // Eigene Task mit 6 KB Stack, niedrige Priorität.
    xTaskCreate(gps_task, "gps", 6144, NULL, 3, NULL);
}
