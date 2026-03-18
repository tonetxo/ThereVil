#!/bin/bash

# Script para añadir Oboe al proyecto Theremin
# Uso: ./fix_oboe.sh

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"
OBOE_DIR="$PROJECT_DIR/app/src/main/cpp/oboe"

echo -e "${YELLOW}Arreglando dependencia Oboe...${NC}"
echo ""

# Ir al directorio del proyecto
cd "$PROJECT_DIR" || exit 1

# Descargar Oboe si no existe
if [ ! -d "$OBOE_DIR" ]; then
    echo -e "${YELLOW}[1/3] Descargando Oboe desde GitHub...${NC}"
    cd "$PROJECT_DIR/app/src/main/cpp" || exit 1
    
    git clone --depth 1 --branch 1.8.0 https://github.com/google/oboe.git
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Oboe descargado${NC}"
    else
        echo -e "${RED}✗ Error al descargar Oboe${NC}"
        exit 1
    fi
else
    echo -e "${GREEN}✓ Oboe ya existe${NC}"
fi

echo ""
echo -e "${YELLOW}[2/3] Actualizando CMakeLists.txt...${NC}"

# Crear nuevo CMakeLists.txt
cat > "$PROJECT_DIR/app/src/main/cpp/CMakeLists.txt" << 'EOF'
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

# Linkear todas las librerías
target_link_libraries(
    theremin-audio
    oboe
    ${log-lib}
    ${android-lib}
)
EOF

echo -e "${GREEN}✓ CMakeLists.txt actualizado${NC}"

echo ""
echo -e "${YELLOW}[3/3] Limpiando cache de CMake...${NC}"

# Limpiar cache de CMake
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo -e "${GREEN}✓ Cache limpiada${NC}"

echo ""
echo -e "${GREEN}=================================="
echo "  ✓ Oboe configurado correctamente"
echo -e "==================================${NC}"
echo ""
echo -e "${YELLOW}Próximos pasos en Android Studio:${NC}"
echo "1. File → Sync Project with Gradle Files"
echo "2. Build → Rebuild Project"
echo ""
echo -e "${GREEN}¡Listo!${NC}"
