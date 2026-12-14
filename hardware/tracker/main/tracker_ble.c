// Bluetooth Low Energy (BLE) mit NimBLE, siehe tracker_ble.h.
//
// Begriffe:
// - Der ESP ist "Peripherie": Er sendet Werbung ("Advertising": "Hier
//   bin ich, Parlo Tracker"), das Handy verbindet sich.
// - GATT: Daten liegen in "Diensten" mit "Charakteristiken" (Kanälen).
//   Jeder Kanal hat eine UUID und darf gelesen, geschrieben und/oder
//   gemeldet werden ("Notify": der ESP schickt von sich aus).
// - Die NimBLE-Rückrufe laufen in der Bluetooth-Task ("host task").
//
// Update (OTA): Die App schickt "begin <Bytes>", dann die Firmware in
// Stücken an den Daten-Kanal, dann "end". Wir schreiben in den freien
// Firmware-Platz (partitions.csv), prüfen das Ganze und starten neu.
// Ist etwas kaputt, bleibt die alte Firmware aktiv.

#include "tracker_ble.h"

#include <stdio.h>
#include <string.h>

#include "esp_app_desc.h"
#include "esp_log.h"
#include "esp_ota_ops.h"
#include "esp_system.h"
#include "esp_timer.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "host/ble_hs.h"
#include "host/util/util.h"
#include "nimble/nimble_port.h"
#include "nimble/nimble_port_freertos.h"
#include "services/gap/ble_svc_gap.h"
#include "services/gatt/ble_svc_gatt.h"

#include "course.h"
#include "esp_heap_caps.h"
#include "gps.h"

static const char *TAG = "ble";

#define DEVICE_NAME "Parlo Tracker"

// UUID "9f3c00nn-2b6d-4e1a-9c55-7061726c6f00". NimBLE erwartet die 16
// Bytes rückwärts (niedrigstes Byte zuerst). "7061726c6f" = "parlo".
#define PARLO_UUID(n) \
    BLE_UUID128_INIT(0x00, 0x6f, 0x6c, 0x72, 0x61, 0x70, 0x55, 0x9c, \
                     0x1a, 0x4e, 0x6d, 0x2b, (n), 0x00, 0x3c, 0x9f)

static const ble_uuid128_t uuid_service = PARLO_UUID(0x01);
static const ble_uuid128_t uuid_info = PARLO_UUID(0x02);
static const ble_uuid128_t uuid_status = PARLO_UUID(0x03);
static const ble_uuid128_t uuid_ota_control = PARLO_UUID(0x04);
static const ble_uuid128_t uuid_ota_data = PARLO_UUID(0x05);

static uint16_t handle_status;        // von NimBLE vergeben
static uint16_t handle_ota_control;
static uint16_t conn_handle = BLE_HS_CONN_HANDLE_NONE;
static bool status_subscribed;
static uint8_t own_addr_type;

static void (*status_cb)(const char *text);
static battery_state_t battery;
static bool battery_known;

// Daten kommen ohne Einzel-Quittung (schnell), dürfen dabei aber verloren
// gehen. Darum beginnt jedes Stück mit seiner Position (4 Bytes, niedrigstes
// zuerst). Passt sie nicht, fehlt etwas: Wir melden "resend <Bytes>", die
// App macht dort weiter. Alle 16 KB melden wir "ack <Bytes>", damit die App
// nicht zu weit vorausschickt.
#define OTA_ACK_EVERY 16384
#define OTA_RESEND_PAUSE_US 300000   // "resend" höchstens alle 0,3 s

// Laufendes Update
static esp_ota_handle_t ota_handle;
static const esp_partition_t *ota_partition;
static uint32_t ota_size;       // angekündigte Grösse
static uint32_t ota_received;   // schon geschrieben
static int ota_last_percent;
static bool ota_running;
static int64_t ota_last_resend_us;

// Dieselbe Übertragung bringt auch Plätze: "course <Bytes>" statt
// "begin <Bytes>". Dann landen die Daten im Speicher statt im Flash und
// werden am Ende von course.c geprüft und auf die SD-Karte geschrieben.
#define COURSE_MAX_BYTES (64 * 1024)
static bool transfer_is_course;
static uint8_t *course_buffer;

static void transfer_free(void)
{
    if (transfer_is_course) {
        free(course_buffer);
        course_buffer = NULL;
    } else {
        esp_ota_abort(ota_handle);
    }
    ota_running = false;
}

static void show(const char *text)
{
    ESP_LOGI(TAG, "%s", text);
    if (status_cb) {
        status_cb(text);
    }
}

void tracker_ble_set_battery(const battery_state_t *state)
{
    battery = *state;
    battery_known = true;
}

// ---------------------------------------------------------------------
// Inhalte der Kanäle
// ---------------------------------------------------------------------

static int info_json(char *out, size_t size)
{
    return snprintf(out, size, "{\"fw\":\"%s\"}", esp_app_get_description()->version);
}

static int status_json(char *out, size_t size)
{
    gps_state_t gps;
    gps_get_state(&gps);
    course_view_t view;
    course_view(gps.latitude, gps.longitude, gps.fix, &view);
    // Anführungszeichen und Backslash würden das JSON zerbrechen
    for (char *c = view.name; *c; c++) {
        if (*c == '"' || *c == '\\') {
            *c = '\'';
        }
    }
    int length = snprintf(out, size,
                          "{\"gps\":%s,\"fix\":%s,\"sats\":%d,\"view\":%d,"
                          "\"lat\":%.6f,\"lon\":%.6f,\"bat\":%d,\"mv\":%d,\"usb\":%s",
                          gps.responding ? "true" : "false", gps.fix ? "true" : "false",
                          gps.satellites, gps.in_view, gps.latitude, gps.longitude,
                          battery_known ? battery.percent : -1,
                          battery_known ? battery.millivolts : 0,
                          battery_known && battery.usb_power ? "true" : "false");
    if (view.active && length < (int)size) {
        length += snprintf(out + length, size - length, ",\"course\":\"%s\",\"hole\":%d",
                           view.name, view.hole_number);
    }
    if (length < (int)size) {
        length += snprintf(out + length, size - length, "}");
    }
    return length;
}

static void notify(uint16_t attr, const char *text)
{
    if (conn_handle == BLE_HS_CONN_HANDLE_NONE) {
        return;
    }
    struct os_mbuf *om = ble_hs_mbuf_from_flat(text, strlen(text));
    if (om) {
        ble_gatts_notify_custom(conn_handle, attr, om);
    }
}

// ---------------------------------------------------------------------
// Update (OTA)
// ---------------------------------------------------------------------

static void ota_abort(const char *reason)
{
    bool course = transfer_is_course;
    if (ota_running) {
        transfer_free();
    }
    char text[64];
    snprintf(text, sizeof text, "error %s", reason);
    notify(handle_ota_control, text);
    show(course ? "Platz abgebrochen" : "Update abgebrochen");
}

// Gemeinsamer Start von Firmware und Platz
static void transfer_started(uint32_t size, bool course)
{
    ota_size = size;
    ota_received = 0;
    ota_last_percent = -1;
    ota_last_resend_us = 0;
    ota_running = true;
    transfer_is_course = course;
    // Kürzeres Verbindungsintervall erbitten (7,5–15 ms statt ~30–50 ms):
    // mehr Funk-Takte pro Sekunde, schnellere Übertragung. Das Handy darf
    // ablehnen, dann geht es eben langsamer.
    struct ble_gap_upd_params fast = {
        .itvl_min = 6, .itvl_max = 12,   // Einheit 1,25 ms
        .latency = 0, .supervision_timeout = 400,   // 4 s
    };
    ble_gap_update_params(conn_handle, &fast);
    notify(handle_ota_control, "ready");
    show(course ? "Platz 0 %" : "Update 0 %");
}

static void course_begin(uint32_t size)
{
    if (ota_running) {
        transfer_free();
    }
    transfer_is_course = true;
    if (size == 0 || size > COURSE_MAX_BYTES) {
        ota_abort("size");
        return;
    }
    course_buffer = heap_caps_malloc(size, MALLOC_CAP_SPIRAM);
    if (course_buffer == NULL) {
        ota_abort("memory");
        return;
    }
    ESP_LOGI(TAG, "Platz: %lu Bytes", (unsigned long)size);
    transfer_started(size, true);
}

static void ota_begin(uint32_t size)
{
    if (ota_running) {
        transfer_free();
    }
    transfer_is_course = false;
    ota_partition = esp_ota_get_next_update_partition(NULL);
    if (ota_partition == NULL || size == 0 || size > ota_partition->size) {
        ota_abort("size");
        return;
    }
    // "Sequentiell": löscht den Flash Stück für Stück während des
    // Schreibens, statt alles vorab (das dauerte Sekunden).
    esp_err_t err = esp_ota_begin(ota_partition, OTA_WITH_SEQUENTIAL_WRITES, &ota_handle);
    if (err != ESP_OK) {
        ota_abort(esp_err_to_name(err));
        return;
    }
    ESP_LOGI(TAG, "Update: %lu Bytes nach %s", (unsigned long)size, ota_partition->label);
    transfer_started(size, false);
}

static void ota_write(const uint8_t *packet, uint16_t packet_length)
{
    if (!ota_running || packet_length <= 4) {
        return;
    }
    uint32_t offset = packet[0] | packet[1] << 8 | packet[2] << 16 | (uint32_t)packet[3] << 24;
    const uint8_t *data = packet + 4;
    uint16_t length = packet_length - 4;
    if (offset != ota_received) {
        // Lücke oder alte Wiederholung: verwerfen und der App sagen, wo
        // wir stehen, damit sie dort weitermacht.
        int64_t now = esp_timer_get_time();
        if (now - ota_last_resend_us > OTA_RESEND_PAUSE_US) {
            ota_last_resend_us = now;
            char text[24];
            snprintf(text, sizeof text, "resend %lu", (unsigned long)ota_received);
            notify(handle_ota_control, text);
        }
        return;
    }
    if (ota_received + length > ota_size) {
        ota_abort("too much");
        return;
    }
    if (transfer_is_course) {
        memcpy(course_buffer + ota_received, data, length);
    } else {
        esp_err_t err = esp_ota_write(ota_handle, data, length);
        if (err != ESP_OK) {
            ota_abort(esp_err_to_name(err));
            return;
        }
    }
    uint32_t before = ota_received;
    ota_received += length;
    if (before / OTA_ACK_EVERY != ota_received / OTA_ACK_EVERY || ota_received == ota_size) {
        char ack[24];
        snprintf(ack, sizeof ack, "ack %lu", (unsigned long)ota_received);
        notify(handle_ota_control, ack);
    }
    int percent = (int)((uint64_t)ota_received * 100 / ota_size);
    if (percent != ota_last_percent) {
        ota_last_percent = percent;
        char text[24];
        snprintf(text, sizeof text, "%s %d %%", transfer_is_course ? "Platz" : "Update", percent);
        if (status_cb) {
            status_cb(text);
        }
    }
}

static void restart_task(void *arg)
{
    vTaskDelay(pdMS_TO_TICKS(1500));   // Zeit, damit "ok" beim Handy ankommt
    esp_restart();
}

static void ota_end(void)
{
    if (!ota_running) {
        ota_abort("not started");
        return;
    }
    if (ota_received != ota_size) {
        ota_abort("incomplete");
        return;
    }
    if (transfer_is_course) {
        const char *error = course_store((const char *)course_buffer, ota_size);
        transfer_free();
        if (error) {
            char text[32];
            snprintf(text, sizeof text, "error %s", error);
            notify(handle_ota_control, text);
            show("Platz fehlerhaft");
        } else {
            notify(handle_ota_control, "ok");
            show("Platz gespeichert");
        }
        return;
    }
    ota_running = false;
    // esp_ota_end prüft die Firmware (Format und Prüfsumme).
    esp_err_t err = esp_ota_end(ota_handle);
    if (err == ESP_OK) {
        err = esp_ota_set_boot_partition(ota_partition);
    }
    if (err != ESP_OK) {
        char text[64];
        snprintf(text, sizeof text, "error %s", esp_err_to_name(err));
        notify(handle_ota_control, text);
        show("Update fehlerhaft");
        return;
    }
    notify(handle_ota_control, "ok");
    show("Update fertig, starte neu");
    xTaskCreate(restart_task, "restart", 2048, NULL, 5, NULL);
}

// ---------------------------------------------------------------------
// Fertige Runden an die App (Frage–Antwort, die App fragt Stück für Stück)
// ---------------------------------------------------------------------

// "rounds" → "rounds R0001 R0002" (leer: "rounds")
static void send_round_list(void)
{
    char names[16][8];
    int count = course_unsent_rounds(names, 16);
    char text[160] = "rounds";
    for (int i = 0; i < count; i++) {
        strlcat(text, " ", sizeof text);
        strlcat(text, names[i], sizeof text);
    }
    notify(handle_ota_control, text);
}

// "get R0001 <offset>" → "part R0001 <offset> <total> <Text>"
static void send_round_part(const char *args)
{
    char name[8];
    long offset;
    if (sscanf(args, "%7s %ld", name, &offset) != 2 || offset < 0) {
        notify(handle_ota_control, "error get");
        return;
    }
    // static: Der Bluetooth-Task hat wenig Stack (und Dateizugriffe
    // brauchen selbst schon einiges)
    static char text[512];
    int header = snprintf(text, sizeof text, "part %s %ld ", name, offset);
    // Platz in einer Meldung: MTU minus 3 Bytes, minus Kopf und Grösse
    int room = ble_att_mtu(conn_handle) - 3 - header - 8;
    if (room > (int)sizeof text - header - 9) {
        room = sizeof text - header - 9;
    }
    static char data[512];
    long total = 0;
    int length = room > 0 ? course_read_round(name, offset, data, room, &total) : -1;
    if (length < 0) {
        notify(handle_ota_control, "error get");
        return;
    }
    snprintf(text + header, sizeof text - header, "%ld ", total);
    size_t used = strlen(text);
    memcpy(text + used, data, length);
    text[used + length] = '\0';
    notify(handle_ota_control, text);
}

// ---------------------------------------------------------------------
// GATT: was passiert, wenn das Handy liest oder schreibt
// ---------------------------------------------------------------------

static int on_access(uint16_t conn, uint16_t attr, struct ble_gatt_access_ctxt *ctxt, void *arg)
{
    const ble_uuid_t *uuid = ctxt->chr->uuid;

    if (ctxt->op == BLE_GATT_ACCESS_OP_READ_CHR) {
        char text[320];
        int length;
        if (ble_uuid_cmp(uuid, &uuid_info.u) == 0) {
            length = info_json(text, sizeof text);
        } else if (ble_uuid_cmp(uuid, &uuid_status.u) == 0) {
            length = status_json(text, sizeof text);
        } else {
            return BLE_ATT_ERR_UNLIKELY;
        }
        return os_mbuf_append(ctxt->om, text, length) == 0 ? 0 : BLE_ATT_ERR_INSUFFICIENT_RES;
    }

    if (ctxt->op == BLE_GATT_ACCESS_OP_WRITE_CHR) {
        static uint8_t buffer[520];   // grösster Block bei MTU 512
        uint16_t length = 0;
        if (ble_hs_mbuf_to_flat(ctxt->om, buffer, sizeof buffer - 1, &length) != 0) {
            return BLE_ATT_ERR_INVALID_ATTR_VALUE_LEN;
        }
        if (ble_uuid_cmp(uuid, &uuid_ota_data.u) == 0) {
            ota_write(buffer, length);
            return 0;
        }
        if (ble_uuid_cmp(uuid, &uuid_ota_control.u) == 0) {
            buffer[length] = '\0';
            const char *command = (const char *)buffer;
            unsigned long size;
            if (sscanf(command, "begin %lu", &size) == 1) {
                ota_begin(size);
            } else if (sscanf(command, "course %lu", &size) == 1) {
                course_begin(size);
            } else if (strcmp(command, "rounds") == 0) {
                send_round_list();
            } else if (strncmp(command, "get ", 4) == 0) {
                send_round_part(command + 4);
            } else if (strncmp(command, "sent ", 5) == 0) {
                char text[24];
                bool ok = course_round_sent(command + 5);
                if (ok) {
                    show("Runde ans Handy übertragen");
                }
                snprintf(text, sizeof text, "%s %.5s", ok ? "sent" : "error sent", command + 5);
                notify(handle_ota_control, text);
            } else if (strcmp(command, "end") == 0) {
                ota_end();
            } else if (strcmp(command, "abort") == 0) {
                ota_abort("aborted");
            } else {
                notify(handle_ota_control, "error command");
            }
            return 0;
        }
    }
    return BLE_ATT_ERR_UNLIKELY;
}

static const struct ble_gatt_svc_def services[] = {
    {
        .type = BLE_GATT_SVC_TYPE_PRIMARY,
        .uuid = &uuid_service.u,
        .characteristics = (struct ble_gatt_chr_def[]) {
            {.uuid = &uuid_info.u, .access_cb = on_access, .flags = BLE_GATT_CHR_F_READ},
            {.uuid = &uuid_status.u, .access_cb = on_access,
             .flags = BLE_GATT_CHR_F_READ | BLE_GATT_CHR_F_NOTIFY, .val_handle = &handle_status},
            {.uuid = &uuid_ota_control.u, .access_cb = on_access,
             .flags = BLE_GATT_CHR_F_WRITE | BLE_GATT_CHR_F_NOTIFY, .val_handle = &handle_ota_control},
            // Daten ohne Einzel-Quittung (schnell), Flusskontrolle über "ack".
            {.uuid = &uuid_ota_data.u, .access_cb = on_access,
             .flags = BLE_GATT_CHR_F_WRITE | BLE_GATT_CHR_F_WRITE_NO_RSP},
            {0},
        },
    },
    {0},
};

// ---------------------------------------------------------------------
// Verbindung (GAP): Werbung, Verbinden, Trennen
// ---------------------------------------------------------------------

static int on_gap_event(struct ble_gap_event *event, void *arg);

static void advertise(void)
{
    // Werbepaket (max. 31 Bytes): Flags + unsere Dienst-UUID, damit die
    // App gezielt nach Parlo-Trackern suchen kann.
    struct ble_hs_adv_fields fields = {0};
    fields.flags = BLE_HS_ADV_F_DISC_GEN | BLE_HS_ADV_F_BREDR_UNSUP;
    fields.uuids128 = (ble_uuid128_t *)&uuid_service;
    fields.num_uuids128 = 1;
    fields.uuids128_is_complete = 1;
    ble_gap_adv_set_fields(&fields);

    // Der Name passt nicht mehr hinein: Er kommt in die "Scan-Antwort".
    struct ble_hs_adv_fields response = {0};
    response.name = (const uint8_t *)DEVICE_NAME;
    response.name_len = strlen(DEVICE_NAME);
    response.name_is_complete = 1;
    ble_gap_adv_rsp_set_fields(&response);

    struct ble_gap_adv_params params = {0};
    params.conn_mode = BLE_GAP_CONN_MODE_UND;   // jeder darf verbinden
    params.disc_mode = BLE_GAP_DISC_MODE_GEN;   // sichtbar
    params.itvl_min = 160;                      // 100 ms (Einheit 0,625 ms)
    params.itvl_max = 320;                      // 200 ms: spart Strom
    int rc = ble_gap_adv_start(own_addr_type, NULL, BLE_HS_FOREVER, &params, on_gap_event, NULL);
    if (rc != 0) {
        ESP_LOGW(TAG, "Werbung startet nicht: %d", rc);
    }
}

static int on_gap_event(struct ble_gap_event *event, void *arg)
{
    switch (event->type) {
    case BLE_GAP_EVENT_CONNECT:
        if (event->connect.status == 0) {
            conn_handle = event->connect.conn_handle;
            show("Verbunden");
        } else {
            advertise();
        }
        break;
    case BLE_GAP_EVENT_DISCONNECT:
        conn_handle = BLE_HS_CONN_HANDLE_NONE;
        status_subscribed = false;
        if (ota_running) {
            bool course = transfer_is_course;
            transfer_free();
            show(course ? "Platz abgebrochen" : "Update abgebrochen");
        }
        show("Bluetooth bereit");
        advertise();
        break;
    case BLE_GAP_EVENT_SUBSCRIBE:
        if (event->subscribe.attr_handle == handle_status) {
            status_subscribed = event->subscribe.cur_notify;
        }
        break;
    case BLE_GAP_EVENT_MTU:
        ESP_LOGI(TAG, "MTU %d", event->mtu.value);
        break;
    case BLE_GAP_EVENT_ADV_COMPLETE:
        advertise();
        break;
    default:
        break;
    }
    return 0;
}

static void on_sync(void)
{
    ble_hs_util_ensure_addr(0);
    ble_hs_id_infer_auto(0, &own_addr_type);
    advertise();
    show("Bluetooth bereit");
}

static void on_reset(int reason)
{
    ESP_LOGW(TAG, "Bluetooth-Stack zurückgesetzt: %d", reason);
}

static void host_task(void *param)
{
    nimble_port_run();   // läuft, bis Bluetooth beendet wird
    nimble_port_freertos_deinit();
}

// Meldet jede Sekunde den Status, solange die App zuhört (nicht während
// eines Updates: Da zählt jede Übertragung).
static void status_task(void *arg)
{
    char text[320];
    while (true) {
        vTaskDelay(pdMS_TO_TICKS(1000));
        if (status_subscribed && !ota_running) {
            status_json(text, sizeof text);
            notify(handle_status, text);
        }
    }
}

void tracker_ble_start(void (*on_status)(const char *text))
{
    status_cb = on_status;

    ESP_ERROR_CHECK(nimble_port_init());
    ble_hs_cfg.sync_cb = on_sync;
    ble_hs_cfg.reset_cb = on_reset;

    ble_svc_gap_init();
    ble_svc_gatt_init();
    ESP_ERROR_CHECK(ble_gatts_count_cfg(services));
    ESP_ERROR_CHECK(ble_gatts_add_svcs(services));
    ble_svc_gap_device_name_set(DEVICE_NAME);

    nimble_port_freertos_init(host_task);
    xTaskCreate(status_task, "ble_status", 4096, NULL, 2, NULL);
}
