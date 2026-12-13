// Speicher für LVGL (CONFIG_LV_USE_CUSTOM_MALLOC): immer aus dem PSRAM.
//
// Die Schriften (Tiny TTF) brauchen Zwischenspeicher für fertig gezeichnete
// Zeichen. Mit dem normalen malloc landen kleine Stücke im internen RAM
// (nur ~300 KB), und dann fehlt dem Display sein DMA-Puffer ("Failed to
// allocate priv TX buffer"). Das PSRAM hat 8 MB und ist für LVGL schnell
// genug.

#include <stdlib.h>

#include "esp_heap_caps.h"
#include "lvgl.h"

void lv_mem_init(void)
{
}

void lv_mem_deinit(void)
{
}

lv_mem_pool_t lv_mem_add_pool(void *mem, size_t bytes)
{
    return NULL;   // nicht nötig
}

void lv_mem_remove_pool(lv_mem_pool_t pool)
{
}

void *lv_malloc_core(size_t size)
{
    return heap_caps_malloc(size, MALLOC_CAP_SPIRAM | MALLOC_CAP_8BIT);
}

void *lv_realloc_core(void *p, size_t new_size)
{
    return heap_caps_realloc(p, new_size, MALLOC_CAP_SPIRAM | MALLOC_CAP_8BIT);
}

void lv_free_core(void *p)
{
    heap_caps_free(p);
}

void lv_mem_monitor_core(lv_mem_monitor_t *mon_p)
{
}

lv_result_t lv_mem_test_core(void)
{
    return LV_RESULT_OK;
}
