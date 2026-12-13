# Bauplan des ESP-IDF-Projekts. ESP-IDF nutzt CMake: Diese Datei
# bindet das Build-System von ESP-IDF ein und gibt dem Projekt einen Namen.
cmake_minimum_required(VERSION 3.16)
# Firmware-Version. Bei jeder neuen Version erhöhen: Die App vergleicht
# sie mit der Version auf dem ESP und bietet dann ein Update an.
set(PROJECT_VER "0.4.0")
include($ENV{IDF_PATH}/tools/cmake/project.cmake)
project(parlo_tracker)
