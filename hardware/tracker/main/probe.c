// GPS-Diagnose: startet die Teile des Boards nacheinander und prüft
// nach jedem Schritt, ob das GPS noch Daten liefert. So sieht man mit
// einem einzigen Neustart, welcher Teil das GPS stört.
//
// Bauen mit:  idf.py -DGPS_PROBE=1 build
// (ohne -DGPS_PROBE=1 läuft das normale Programm)

#include <stdio.h>
#include <string.h>

#include "bsp/esp-bsp.h"
#include "driver/i2c_master.h"
#include "driver/uart.h"
#include "esp_log.h"
#include "esp_timer.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"

#include "battery.h"
#include "buttons.h"
#include "sdcard.h"
#include "sound.h"

static const char *TAG = "probe";

static i2c_master_dev_handle_t gps_w, gps_r, pmu;
static const char *stage = "0 nur I2C";

static int seconds(void)
{
    return (int)(esp_timer_get_time() / 1000000);
}

// Alle Adressen am I2C-Bus abfragen: wer antwortet?
static void scan_bus(void)
{
    char line[200] = "";
    for (uint8_t a = 0x08; a < 0x78; a++) {
        if (i2c_master_probe(bsp_i2c_get_handle(), a, 50) == ESP_OK) {
            char item[8];
            snprintf(item, sizeof item, " %02X", a);
            strcat(line, item);
        }
    }
    ESP_LOGI(TAG, "I2C-Geraete:%s", line);
}

// Stromschienen des AXP2101 (welche Spannungen sind an?)
static void dump_power(void)
{
    static const uint8_t regs[] = {0x00, 0x01, 0x10, 0x12, 0x18, 0x80, 0x82, 0x83, 0x84,
                                   0x85, 0x86, 0x90, 0x91, 0x92, 0x93, 0x94, 0x95,
                                   0x96, 0x97, 0x98, 0x99, 0x9A};
    char line[300] = "";
    for (size_t i = 0; i < sizeof regs; i++) {
        uint8_t v = 0;
        esp_err_t e = i2c_master_transmit_receive(pmu, &regs[i], 1, &v, 1, 100);
        char item[16];
        snprintf(item, sizeof item, " %02X=%s%02X", regs[i], e == ESP_OK ? "" : "!", v);
        strcat(line, item);
    }
    ESP_LOGI(TAG, "AXP2101:%s", line);
}

// Eine Abfrage wie im Waveshare-Beispiel (das nach Neustart lief).
// Meldet genau, welcher Schritt scheitert.
static void gps_poll_once(void)
{
    uint8_t cmd[8] = {0x08, 0x00, 0x51, 0xAA, 0x04, 0x00, 0x00, 0x00};
    uint8_t len_bytes[4] = {0};
    esp_err_t e = i2c_master_transmit(gps_w, cmd, 8, 1000);
    if (e != ESP_OK) {
        ESP_LOGW(TAG, "[%3ds %s] Laenge-Befehl an 0x50: %s", seconds(), stage, esp_err_to_name(e));
        return;
    }
    vTaskDelay(pdMS_TO_TICKS(100));
    e = i2c_master_receive(gps_r, len_bytes, 4, 1000);
    if (e != ESP_OK) {
        ESP_LOGW(TAG, "[%3ds %s] Laenge lesen von 0x54: %s", seconds(), stage, esp_err_to_name(e));
        return;
    }
    uint32_t len = len_bytes[0] | len_bytes[1] << 8 | len_bytes[2] << 16 | (uint32_t)len_bytes[3] << 24;
    uint32_t avail = len;
    if (len == 0) {
        ESP_LOGI(TAG, "[%3ds %s] Laenge 0", seconds(), stage);
        return;
    }
    // Quectels Beispielcode liest höchstens 1024 Bytes auf einmal.
    if (len > 1024) {
        len = 1024;
    }
    uint8_t cmd2[8] = {0x00, 0x20, 0x51, 0xAA, len & 0xFF, (len >> 8) & 0xFF, 0, 0};
    vTaskDelay(pdMS_TO_TICKS(100));
    e = i2c_master_transmit(gps_w, cmd2, 8, 1000);
    if (e != ESP_OK) {
        ESP_LOGW(TAG, "[%3ds %s] Daten-Befehl: %s", seconds(), stage, esp_err_to_name(e));
        return;
    }
    static char buf[4097];
    vTaskDelay(pdMS_TO_TICKS(100));
    e = i2c_master_receive(gps_r, (uint8_t *)buf, len, 2000);
    if (e != ESP_OK) {
        ESP_LOGW(TAG, "[%3ds %s] Daten lesen: %s", seconds(), stage, esp_err_to_name(e));
        return;
    }
    buf[len] = '\0';
    char *gga = strstr(buf, "GGA");
    char first[90];
    strlcpy(first, gga && gga - buf >= 3 ? gga - 3 : buf, sizeof first);
    for (char *c = first; *c; c++) {
        if (*c == '\r' || *c == '\n') {
            *c = '\0';
            break;
        }
    }
    ESP_LOGI(TAG, "[%3ds %s] OK %lu von %lu Bytes: %s", seconds(), stage, (unsigned long)len,
             (unsigned long)avail, first);
}

static i2c_master_dev_handle_t gps_data_w;

// Einen PAIR/PQTM-Befehl ans Modul schicken (Schreibweg laut Quectel):
// 1. freien Platz abfragen (0xAA510004 an 0x50, 4 Bytes von 0x54)
// 2. 0xAA531000 + Länge an 0x50
// 3. den Text an 0x58
static void gps_send(const char *body)
{
    char sentence[96];
    uint8_t sum = 0;
    for (const char *c = body; *c; c++) {
        sum ^= (uint8_t)*c;
    }
    int n = snprintf(sentence, sizeof sentence, "$%s*%02X\r\n", body, sum);

    uint8_t q[8] = {0x04, 0x00, 0x51, 0xAA, 0x04, 0x00, 0x00, 0x00};
    uint8_t free_bytes[4] = {0};
    esp_err_t e1 = i2c_master_transmit(gps_w, q, 8, 1000);
    vTaskDelay(pdMS_TO_TICKS(10));
    esp_err_t e2 = i2c_master_receive(gps_r, free_bytes, 4, 1000);
    uint32_t free_len = free_bytes[0] | free_bytes[1] << 8 | free_bytes[2] << 16;
    uint8_t w[8] = {0x00, 0x10, 0x53, 0xAA, n & 0xFF, n >> 8, 0, 0};
    vTaskDelay(pdMS_TO_TICKS(10));
    esp_err_t e3 = i2c_master_transmit(gps_w, w, 8, 1000);
    esp_err_t e4 = ESP_FAIL;
    for (int i = 0; i < 20 && e4 != ESP_OK; i++) {
        vTaskDelay(pdMS_TO_TICKS(10));
        e4 = i2c_master_transmit(gps_data_w, (uint8_t *)sentence, n, 1000);
    }
    sentence[n - 2] = '\0';
    ESP_LOGI(TAG, "Sende %s: Platz-Frage %s, Platz %lu, Schreib-Befehl %s, Daten %s", sentence,
             esp_err_to_name(e1 ? e1 : e2), (unsigned long)free_len, esp_err_to_name(e3),
             esp_err_to_name(e4));
}

// Hört auf GPIO17 und GPIO18 mit, ob dort serielle GPS-Daten ankommen.
// Wir senden nichts (kein TX-Pin), nur lesen.
static void uart_task(void *arg)
{
    const int pins[] = {18, 17};
    const int bauds[] = {115200, 9600};
    uart_driver_install(UART_NUM_1, 4096, 0, 0, NULL, 0);
    static uint8_t data[512];
    for (int round = 0;; round++) {
        int pin = pins[round % 2], baud = bauds[(round / 2) % 2];
        uart_config_t cfg = {.baud_rate = baud, .data_bits = UART_DATA_8_BITS,
                             .parity = UART_PARITY_DISABLE, .stop_bits = UART_STOP_BITS_1,
                             .flow_ctrl = UART_HW_FLOWCTRL_DISABLE, .source_clk = UART_SCLK_DEFAULT};
        uart_param_config(UART_NUM_1, &cfg);
        uart_set_pin(UART_NUM_1, UART_PIN_NO_CHANGE, pin, UART_PIN_NO_CHANGE, UART_PIN_NO_CHANGE);
        uart_flush_input(UART_NUM_1);
        int total = 0, dollars = 0;
        char sample[61] = "";
        int64_t end = esp_timer_get_time() + 3000000;
        while (esp_timer_get_time() < end) {
            int n = uart_read_bytes(UART_NUM_1, data, sizeof data, pdMS_TO_TICKS(200));
            for (int i = 0; i < n; i++) {
                if (data[i] == '$') {
                    dollars++;
                    if (sample[0] == '\0') {
                        int k = 0;
                        while (i + k < n && k < 60 && data[i + k] >= ' ') {
                            sample[k] = data[i + k];
                            k++;
                        }
                        sample[k] = '\0';
                    }
                }
            }
            total += n > 0 ? n : 0;
        }
        if (total > 0 || round < 4) {
            ESP_LOGI(TAG, "UART GPIO%d %d Baud: %d Bytes, %d Saetze %s", pin, baud, total, dollars, sample);
        }
    }
}

static void poll_for(int secs)
{
    int64_t end = esp_timer_get_time() + (int64_t)secs * 1000000;
    while (esp_timer_get_time() < end) {
        gps_poll_once();
        vTaskDelay(pdMS_TO_TICKS(500));
    }
}

static void on_button(button_t b)
{
    ESP_LOGI(TAG, "Taste %s", b == BUTTON_BOOT ? "BOOT" : "PWR");
}

void gps_probe_run(void)
{
    ESP_LOGI(TAG, "=== GPS-Diagnose ===");
    ESP_ERROR_CHECK(bsp_i2c_init());
    i2c_device_config_t cfg = {.dev_addr_length = I2C_ADDR_BIT_LEN_7, .scl_speed_hz = 100000};
    cfg.device_address = 0x50;
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bsp_i2c_get_handle(), &cfg, &gps_w));
    cfg.device_address = 0x54;
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bsp_i2c_get_handle(), &cfg, &gps_r));
    cfg.device_address = 0x34;
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bsp_i2c_get_handle(), &cfg, &pmu));

    dump_power();
    xTaskCreate(uart_task, "uart", 4096, NULL, 2, NULL);

    cfg.device_address = 0x58;
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bsp_i2c_get_handle(), &cfg, &gps_data_w));

    stage = "0 nur I2C";
    poll_for(12);
    scan_bus();
    stage = "0a Version";
    gps_send("PAIR021");
    poll_for(8);
    stage = "0b Hotstart";
    gps_send("PAIR004");
    poll_for(15);

    stage = "1 Display";
    bsp_display_start();
    bsp_display_brightness_set(60);
    poll_for(25);

    stage = "2 Ton";
    sound_init();
    sound_beep(880, 120);
    poll_for(25);

    stage = "3 Tasten/Akku";
    buttons_start(on_button);
    battery_init();
    dump_power();
    poll_for(25);

    stage = "4 SD";
    char sd[48];
    sdcard_test(sd, sizeof sd);
    ESP_LOGI(TAG, "SD: %s", sd);
    poll_for(25);

    stage = "5 alles";
    dump_power();
    while (true) {
        poll_for(60);
        dump_power();
    }
}
