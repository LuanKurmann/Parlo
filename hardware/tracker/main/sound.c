// Töne erzeugen und abspielen.
//
// Ein Ton ist eine Folge von Zahlen (Samples), die die Lautsprecher-
// Membran vor und zurück bewegen. 22050 Samples pro Sekunde, jedes
// eine 16-Bit-Zahl. Für einen Sinuston rechnen wir sin() aus.

#include "sound.h"

#include <math.h>
#include <stdlib.h>

#include "bsp/esp-bsp.h"
#include "esp_codec_dev.h"
#include "esp_log.h"

static const char *TAG = "sound";

#define SAMPLE_RATE 22050
#define VOLUME      60   // 0 bis 100

static esp_codec_dev_handle_t speaker;

void sound_init(void)
{
    // Startet I2S (Audio-Leitung zum Chip) und den ES8311 über I2C.
    speaker = bsp_audio_codec_speaker_init();
    if (speaker == NULL) {
        ESP_LOGE(TAG, "Lautsprecher konnte nicht gestartet werden");
        return;
    }
    // Einmal öffnen und offen lassen. (Schliessen nach jedem Ton schaltet
    // die Audio-Leitung ab, und beim nächsten Öffnen kam sie nicht wieder.)
    esp_codec_dev_sample_info_t format = {
        .sample_rate = SAMPLE_RATE,
        .channel = 1,
        .bits_per_sample = 16,
    };
    int ret = esp_codec_dev_open(speaker, &format);
    ESP_LOGI(TAG, "open: %d", ret);
    // Lautstärke erst nach dem Öffnen setzen, vorher wird sie überschrieben.
    ret = esp_codec_dev_set_out_vol(speaker, VOLUME);
    ESP_LOGI(TAG, "Lautstaerke: %d", ret);
}

void sound_beep(int frequency_hz, int duration_ms)
{
    if (speaker == NULL) {
        return;
    }

    int count = SAMPLE_RATE * duration_ms / 1000;
    int16_t *samples = malloc(count * sizeof(int16_t));
    if (samples == NULL) {
        return;
    }

    for (int i = 0; i < count; i++) {
        float t = (float)i / SAMPLE_RATE;
        // Lautstärke am Anfang und Ende kurz ein- und ausblenden,
        // sonst knackt es (die Membran springt sonst abrupt).
        float fade = 1.0f;
        int edge = SAMPLE_RATE / 200;   // 5 ms
        if (i < edge) fade = (float)i / edge;
        if (i > count - edge) fade = (float)(count - i) / edge;
        samples[i] = (int16_t)(sinf(2.0f * M_PI * frequency_hz * t) * 12000 * fade);
    }

    int ret = esp_codec_dev_write(speaker, samples, count * sizeof(int16_t));
    ESP_LOGI(TAG, "Ton %d Hz: %d", frequency_hz, ret);

    free(samples);
}
