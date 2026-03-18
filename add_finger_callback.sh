#!/bin/bash

# Añadir callback de detección de dedos a MainActivity.kt

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"
MAIN_ACTIVITY="$PROJECT_DIR/app/src/main/java/com/theremin/app/MainActivity.kt"

echo -e "${YELLOW}Añadiendo callback onFingerStatesChange a MainActivity...${NC}"

# Verificar que el archivo existe
if [ ! -f "$MAIN_ACTIVITY" ]; then
    echo -e "${RED}Error: MainActivity.kt no encontrado en $MAIN_ACTIVITY${NC}"
    exit 1
fi

# Hacer backup
cp "$MAIN_ACTIVITY" "$MAIN_ACTIVITY.backup"
echo -e "${YELLOW}Backup creado: MainActivity.kt.backup${NC}"

# Buscar si ya existe el callback (evitar duplicados)
if grep -q "onFingerStatesChange" "$MAIN_ACTIVITY"; then
    echo -e "${YELLOW}El callback onFingerStatesChange ya existe. Saltando...${NC}"
    exit 0
fi

# Añadir el callback después de onHandInfo
# Usamos awk para encontrar la ubicación exacta y añadir el código

awk '
/onHandInfo = { info ->/ {
    print
    in_block = 1
    brace_count = 0
    next
}

in_block {
    print
    # Contar llaves para saber cuándo termina el bloque
    for (i = 1; i <= length($0); i++) {
        c = substr($0, i, 1)
        if (c == "{") brace_count++
        if (c == "}") brace_count--
    }
    
    if (brace_count < 0) {
        # Terminó el bloque onHandInfo, añadir el nuevo callback
        print ""
        print "    onFingerStatesChange = { states ->"
        print "        audioEngine.setFingerStates(states)"
        print "        runOnUiThread {"
        print "            val fingersEmoji = states.getActiveFingers()"
        print "            val currentFreq = frequencyText.text"
        print "            statusText.text = \"$fingersEmoji | $currentFreq\""
        print "        }"
        print "    }"
        in_block = 0
    }
    next
}

{ print }
' "$MAIN_ACTIVITY" > "$MAIN_ACTIVITY.tmp"

# Si el awk funcionó, reemplazar el archivo
if [ -s "$MAIN_ACTIVITY.tmp" ]; then
    mv "$MAIN_ACTIVITY.tmp" "$MAIN_ACTIVITY"
    echo -e "${GREEN}✓ Callback añadido exitosamente${NC}"
else
    echo -e "${RED}Error al procesar el archivo. Restaurando backup...${NC}"
    mv "$MAIN_ACTIVITY.backup" "$MAIN_ACTIVITY"
    rm -f "$MAIN_ACTIVITY.tmp"
    exit 1
fi

echo ""
echo -e "${GREEN}Cambios realizados:${NC}"
echo "  • Callback onFingerStatesChange añadido"
echo "  • Detecta dedos extendidos en tiempo real"
echo "  • Actualiza AudioEngine con estados de dedos"
echo "  • Muestra emojis de dedos activos en statusText"
echo ""
echo -e "${YELLOW}Backup disponible en:${NC}"
echo "  $MAIN_ACTIVITY.backup"
echo ""
echo -e "${YELLOW}En Android Studio:${NC}"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
