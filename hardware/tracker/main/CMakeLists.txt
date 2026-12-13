idf_component_register(SRCS "main.c" "gps.c" "sound.c" "buttons.c" "battery.c" "sdcard.c" "probe.c"
                       INCLUDE_DIRS "."
                       PRIV_REQUIRES esp_driver_uart esp_timer)

# Diagnose statt normalem Programm: idf.py -DGPS_PROBE=1 build
if(GPS_PROBE)
    target_compile_definitions(${COMPONENT_LIB} PRIVATE GPS_PROBE=1)
endif()
