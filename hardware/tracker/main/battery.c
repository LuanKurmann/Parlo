// Akku über den Power-Chip AXP2101 auslesen (I2C-Adresse 0x34).
//
// Der AXP2101 regelt den Strom auf dem Board: Er lädt den Akku über USB,
// misst Spannung und Ladestand und schaltet bei langem PWR-Druck aus.
// Wir lesen nur Register (Speicherstellen im Chip), schreiben nur eins:
// das Einschalten der Spannungsmessung.

#include "battery.h"

#include "bsp/esp-bsp.h"
#include "driver/i2c_master.h"
#include "esp_log.h"

static const char *TAG = "battery";

#define AXP2101_ADDR   0x34
#define REG_STATUS1    0x00  // Bit 5: USB-Strom ok, Bit 3: Akku vorhanden
#define REG_STATUS2    0x01  // Bit 6–5: 01 = lädt, 10 = entlädt, 00 = Ruhe
#define REG_ADC_ENABLE 0x30  // Bit 0: Akkuspannung messen
#define REG_VBAT_H     0x34  // Akkuspannung in mV, 14 Bit über zwei Register
#define REG_PERCENT    0xA4  // Ladestand in Prozent
#define REG_GAUGE      0x18  // Bit 3: Ladestands-Schätzung (Fuel Gauge) an
#define REG_CHG_CURR   0x62  // Ladestrom, Stufen siehe charge_ma()
#define REG_CHG_VOLT   0x64  // Ladeschlussspannung: 1=4,0 2=4,1 3=4,2 4=4,35 5=4,4 V

static i2c_master_dev_handle_t pmu;

static bool read_reg(uint8_t reg, uint8_t *value, size_t length)
{
    // Erst die Registernummer schicken, dann den Inhalt lesen.
    return i2c_master_transmit_receive(pmu, &reg, 1, value, length, 100) == ESP_OK;
}

void battery_init(void)
{
    ESP_ERROR_CHECK(bsp_i2c_init());
    i2c_device_config_t cfg = {
        .dev_addr_length = I2C_ADDR_BIT_LEN_7,
        .device_address = AXP2101_ADDR,
        .scl_speed_hz = 400000,
    };
    ESP_ERROR_CHECK(i2c_master_bus_add_device(bsp_i2c_get_handle(), &cfg, &pmu));

    // Spannungsmessung einschalten (Bit 0 setzen, Rest unverändert lassen).
    uint8_t adc;
    if (read_reg(REG_ADC_ENABLE, &adc, 1)) {
        uint8_t write[2] = {REG_ADC_ENABLE, adc | 0x01};
        i2c_master_transmit(pmu, write, 2, 100);
    } else {
        ESP_LOGW(TAG, "AXP2101 antwortet nicht");
    }
}

static bool write_reg(uint8_t reg, uint8_t value)
{
    uint8_t data[2] = {reg, value};
    return i2c_master_transmit(pmu, data, 2, 100) == ESP_OK;
}

// Stufe im Register 0x62 in Milliampere umrechnen:
// 0–8 in 25-mA-Schritten (0–200 mA), ab 9 in 100-mA-Schritten (300 mA ...).
static int charge_ma(uint8_t step)
{
    return step <= 8 ? step * 25 : 200 + (step - 8) * 100;
}

void battery_setup_charging(int max_charge_ma)
{
    uint8_t current, voltage, gauge;
    if (!read_reg(REG_CHG_CURR, &current, 1) || !read_reg(REG_CHG_VOLT, &voltage, 1) ||
        !read_reg(REG_GAUGE, &gauge, 1)) {
        ESP_LOGW(TAG, "Ladeeinstellungen nicht lesbar");
        return;
    }
    uint8_t step = current & 0x1F;
    uint8_t volt = voltage & 0x07;
    ESP_LOGI(TAG, "Vorher: Ladestrom %d mA (Stufe %d), Ladespannung Stufe %d, Gauge %s",
             charge_ma(step), step, volt, (gauge & 0x08) ? "an" : "aus");

    // Ladestrom: grösste Stufe, die max_charge_ma nicht überschreitet.
    if (charge_ma(step) > max_charge_ma) {
        uint8_t safe = 0;
        while (safe < 8 && charge_ma(safe + 1) <= max_charge_ma) {
            safe++;
        }
        write_reg(REG_CHG_CURR, (current & ~0x1F) | safe);
        ESP_LOGI(TAG, "Ladestrom gesenkt auf %d mA", charge_ma(safe));
    }

    // Ladespannung: Normale LiPo-Akkus vertragen höchstens 4,2 V.
    if (volt == 0 || volt > 3) {
        write_reg(REG_CHG_VOLT, (voltage & ~0x07) | 3);
        ESP_LOGI(TAG, "Ladespannung auf 4,2 V gesetzt");
    }

    // Ladestands-Schätzung einschalten.
    if (!(gauge & 0x08)) {
        write_reg(REG_GAUGE, gauge | 0x08);
        ESP_LOGI(TAG, "Fuel Gauge eingeschaltet");
    }
}

bool battery_read(battery_state_t *state)
{
    uint8_t status[2], vbat[2], percent;
    if (!read_reg(REG_STATUS1, status, 2) ||
        !read_reg(REG_VBAT_H, vbat, 2) ||
        !read_reg(REG_PERCENT, &percent, 1)) {
        return false;
    }
    state->usb_power = status[0] & (1 << 5);
    state->present = status[0] & (1 << 3);
    state->charging = ((status[1] >> 5) & 0x03) == 0x01;
    state->millivolts = ((vbat[0] & 0x3F) << 8) | vbat[1];
    state->percent = percent;
    return true;
}
