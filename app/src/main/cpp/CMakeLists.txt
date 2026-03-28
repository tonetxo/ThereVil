cmake_minimum_required(VERSION 3.22.1)

project("theremin-audio")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Añadir Oboe desde el subdirectorio local
add_subdirectory(oboe)

# Crear librería del theremin
add_library(
    theremin-audio
    SHARED
    AudioEngine.cpp
    Oscillator.cpp
    native-lib.cpp
)

target_include_directories(
    theremin-audio
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
)

# Buscar librerías del sistema
find_library(log-lib log)
find_library(android-lib android)

# Alineamiento de 16 KB para compatibilidad con Android 15+
# Requerido por Google Play desde noviembre 2025
# La sintaxis correcta para Android NDK/LLD es -Wl,-z,max-page-size=16384
if(ANDROID)
    target_link_options(theremin-audio PRIVATE
        "-Wl,-z,max-page-size=16384"
    )
endif()

# Linkear todas las librerías
target_link_libraries(
    theremin-audio
    oboe
    ${log-lib}
    ${android-lib}
)
