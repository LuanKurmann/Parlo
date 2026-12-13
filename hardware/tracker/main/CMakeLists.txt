idf_component_register(SRCS "main.c" "gps.c" "sound.c" "buttons.c" "battery.c" "sdcard.c" "probe.c" "tracker_ble.c" "course.c" "ui.c" "lvgl_memory.c"
                       INCLUDE_DIRS "."
                       PRIV_REQUIRES esp_driver_uart esp_driver_usb_serial_jtag esp_timer bt app_update
                                     esp_app_format nvs_flash json
                       # Schrift der App (Plus Jakarta Sans), siehe ui.c
                       EMBED_FILES "../../../assets/fonts/PlusJakartaSans-SemiBold.ttf"
                                   "../../../assets/fonts/PlusJakartaSans-Bold.ttf"
                                   "../../../assets/fonts/PlusJakartaSans-ExtraBold.ttf")

# Diagnose statt normalem Programm: idf.py -DGPS_PROBE=1 build
# Diagnose-Version mit Bildschirmfoto über USB: idf.py -DSCREENSHOT=1 build
if(SCREENSHOT)
    target_compile_definitions(${COMPONENT_LIB} PRIVATE SCREENSHOT=1)
endif()
if(GPS_PROBE)
    target_compile_definitions(${COMPONENT_LIB} PRIVATE GPS_PROBE=1)
endif()

# LVGL holt seine Speicherfunktionen aus main (lvgl_memory.c). Der Linker
# liest main vor lvgl und würde die Datei sonst weglassen: -u zwingt ihn,
# sie mitzunehmen.
foreach(symbol lv_mem_init lv_mem_deinit lv_malloc_core lv_realloc_core lv_free_core
               lv_mem_add_pool lv_mem_remove_pool lv_mem_monitor_core lv_mem_test_core)
    target_link_libraries(${COMPONENT_LIB} INTERFACE "-u ${symbol}")
endforeach()
