# Angepasste Kopie des Waveshare-Board-Pakets

Kopie von `waveshare/esp32_s3_touch_amoled_1_75` (Version siehe
idf_component.yml). Liegt hier in `components/`, damit sie Vorrang vor der
heruntergeladenen Version in `managed_components/` hat.

Einzige Änderung (in `esp32_s3_touch_amoled_1_75.c`, Kommentar „Parlo:“):
Zeichenpuffer 20 Zeilen im internen RAM statt 50 Zeilen im PSRAM. Mit dem
PSRAM-Puffer brauchte jede Übertragung zum Display einen internen DMA-Block
von ~47 KB am Stück, den es meist nicht gab: Teile des Bilds blieben stehen.
