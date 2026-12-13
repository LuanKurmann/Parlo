// Tasten abfragen.
//
// BOOT hängt direkt an GPIO 0 des Chips: gedrückt = 0 (Low), sonst 1.
// PWR hängt am Power-Chip AXP2101. Dessen Zustand wird über den
// I/O-Erweiterungschip TCA9554 (Pin EXIO4) gemeldet, den wir per I2C lesen.
// Achtung: PWR lange drücken (rund 4–6 s) schaltet das Board hart aus,
// das macht der Power-Chip selbst.

#include "buttons.h"

#include "bsp/esp-bsp.h"
#include "driver/gpio.h"
#include "esp_log.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"

static const char *TAG = "buttons";

#define BOOT_GPIO GPIO_NUM_0
#define PWR_EXIO  IO_EXPANDER_PIN_NUM_4
#define POLL_MS   30   // alle 30 ms nachschauen

static void (*press_cb)(button_t);
static esp_io_expander_handle_t expander;

static bool read_boot(void)
{
    return gpio_get_level(BOOT_GPIO) == 0;
}

// Liefert den rohen Pegel von EXIO4 (true = High).
static bool read_pwr_level(void)
{
    uint32_t levels = 0;
    esp_io_expander_get_level(expander, PWR_EXIO, &levels);
    return (levels & PWR_EXIO) != 0;
}

static void buttons_task(void *arg)
{
    bool boot_was = read_boot();
    // Beim PWR-Knopf wissen wir nicht sicher, ob gedrückt High oder Low
    // ist. Darum merken wir uns den Ruhezustand beim Start.
    bool pwr_idle = read_pwr_level();
    bool pwr_was = false;
    ESP_LOGI(TAG, "PWR in Ruhe: %s", pwr_idle ? "High" : "Low");

    while (true) {
        bool boot = read_boot();
        if (boot && !boot_was) {
            ESP_LOGI(TAG, "BOOT gedrueckt");
            press_cb(BUTTON_BOOT);
        }
        boot_was = boot;

        bool pwr = read_pwr_level() != pwr_idle;
        if (pwr && !pwr_was) {
            ESP_LOGI(TAG, "PWR gedrueckt");
            press_cb(BUTTON_PWR);
        }
        pwr_was = pwr;

        vTaskDelay(pdMS_TO_TICKS(POLL_MS));
    }
}

void buttons_start(void (*on_press)(button_t button))
{
    press_cb = on_press;

    gpio_config_t boot = {
        .pin_bit_mask = 1ULL << BOOT_GPIO,
        .mode = GPIO_MODE_INPUT,
        .pull_up_en = GPIO_PULLUP_ENABLE,
    };
    ESP_ERROR_CHECK(gpio_config(&boot));

    expander = bsp_io_expander_init();
    esp_io_expander_set_dir(expander, PWR_EXIO, IO_EXPANDER_INPUT);

    xTaskCreate(buttons_task, "buttons", 4096, NULL, 4, NULL);
}
