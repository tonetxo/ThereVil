#!/bin/bash

# Limpieza completa de proyecto Android y eliminación de backups

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${YELLOW}Limpiando proyecto y eliminando archivos .backup...${NC}"
echo ""

# Ejecutar desde el directorio del proyecto
if [ ! -f "settings.gradle.kts" ] && [ ! -f "settings.gradle" ]; then
    echo -e "${RED}Error: Ejecuta este script desde la raíz del proyecto ThereminApp${NC}"
    exit 1
fi

echo -e "${YELLOW}[1/5] Buscando archivos .backup...${NC}"
find . -name "*.backup" -type f 2>/dev/null

echo ""
echo -e "${YELLOW}[2/5] Eliminando archivos .backup...${NC}"
find . -name "*.backup" -type f -delete 2>/dev/null
echo -e "${GREEN}✓ Archivos .backup eliminados${NC}"

echo ""
echo -e "${YELLOW}[3/5] Limpiando build directories...${NC}"
rm -rf app/.cxx
rm -rf app/build
rm -rf build
rm -rf .gradle
echo -e "${GREEN}✓ Build directories eliminados${NC}"

echo ""
echo -e "${YELLOW}[4/5] Invalidando caché de Gradle...${NC}"
./gradlew clean 2>/dev/null || echo "Saltando gradlew clean"
echo -e "${GREEN}✓ Caché limpiada${NC}"

echo ""
echo -e "${YELLOW}[5/5] Verificando que no quedan .backup...${NC}"
REMAINING=$(find . -name "*.backup" -type f 2>/dev/null | wc -l)
if [ "$REMAINING" -eq 0 ]; then
    echo -e "${GREEN}✓ No quedan archivos .backup${NC}"
else
    echo -e "${RED}✗ Aún quedan $REMAINING archivos .backup${NC}"
    find . -name "*.backup" -type f 2>/dev/null
fi

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Limpieza Completa${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "En Android Studio:"
echo "  1. File → Invalidate Caches → Invalidate and Restart"
echo "  2. Build → Clean Project"
echo "  3. Build → Rebuild Project"
