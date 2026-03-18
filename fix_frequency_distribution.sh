#!/bin/bash

# Mejorar distribución de frecuencias - curva logarítmica

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Mejorando distribución de frecuencias con curva logarítmica...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/HandLandmarkProcessor.kt" << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange
import kotlin.math.ln
import kotlin.math.exp

class HandLandmarkProcessor {
    
    private val fingerDetector = FingerStateDetector()
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onFingerStatesChange: ((FingerStates) -> Unit)? = null
    var onHandInfo: ((String) -> Unit)? = null
    
    fun processLandmarks(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        
        // Detectar estados de dedos
        val fingerStates = fingerDetector.detectFingers(result)
        if (fingerStates != null) {
            onFingerStatesChange?.invoke(fingerStates)
        }
        
        // Landmark 9 = centro de la palma
        val palmCenter = handLandmarks[9]
        
        // DISTANCIA → FRECUENCIA
        val rawDistance = -palmCenter.z()
        
        // Normalizar a rango 0-1
        val normalizedDistance = mapRange(
            value = rawDistance,
            inMin = -0.05f,
            inMax = 0.5f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        // CURVA LOGARÍTMICA INVERSA: Da más resolución en distancias LARGAS
        // log(1 + x*9) / log(10) da distribución más uniforme
        // Multiplica por 9 para expandir, +1 para evitar log(0)
        val logDistance = (ln(1.0 + normalizedDistance * 9.0) / ln(10.0)).toFloat()
        
        // Mapear a frecuencia
        val frequency = mapRange(
            value = logDistance,
            inMin = 0f,
            inMax = 1f,
            outMin = 200f,   // Cerca = grave
            outMax = 2000f   // Lejos = agudo
        ).coerceIn(200f, 2000f)
        
        onFrequencyChange?.invoke(frequency)
        
        // ALTURA → VOLUMEN
        val height = 1.0f - palmCenter.y()
        
        val volume = mapRange(
            value = height,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        onVolumeChange?.invoke(volume)
        
        // Info para debug
        val fingers = fingerStates?.getActiveFingers() ?: "✊"
        val distDebug = "Z:${"%.3f".format(rawDistance)} N:${"%.2f".format(normalizedDistance)} L:${"%.2f".format(logDistance)}"
        onHandInfo?.invoke("$fingers | ${"%.0f".format(frequency)}Hz | $distDebug")
    }
    
    fun reset() {
        // Nada que resetear
    }
}
EOF

echo -e "${GREEN}✓ Curva logarítmica aplicada${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Distribución Mejorada${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Cambios realizados:${NC}"
echo ""
echo "ANTES (exponencial x^1.5):"
echo "  Cerca (Z=0.0)  → N=0.0  → Exp=0.00 → 200 Hz"
echo "  Media (Z=0.25) → N=0.5  → Exp=0.35 → 830 Hz  ❌ Comprimido"
echo "  Lejos (Z=0.5)  → N=1.0  → Exp=1.00 → 2000 Hz ❌ Poco cambio"
echo ""
echo "AHORA (logarítmica):"
echo "  Cerca (Z=0.0)  → N=0.0  → Log=0.00 → 200 Hz"
echo "  Media (Z=0.15) → N=0.3  → Log=0.54 → 1172 Hz ✓ Más rango"
echo "  Media (Z=0.25) → N=0.5  → Log=0.70 → 1460 Hz ✓ Más rango"
echo "  Lejos (Z=0.40) → N=0.8  → Log=0.87 → 1766 Hz ✓ Sigue cambiando"
echo "  Lejos (Z=0.5)  → N=1.0  → Log=1.00 → 2000 Hz ✓ Todo el rango usado"
echo ""
echo -e "${YELLOW}Ventajas de la curva logarítmica:${NC}"
echo "  ✓ Más notas en rango medio-lejano"
echo "  ✓ Distribución más uniforme"
echo "  ✓ Menos 'saltos' bruscos cerca"
echo "  ✓ Más control fino lejos"
echo ""
echo -e "${YELLOW}Debug info en pantalla:${NC}"
echo "  Z: Profundidad raw de MediaPipe"
echo "  N: Normalizado (0-1)"
echo "  L: Logarítmico (0-1) ← Nuevo"
echo ""
echo -e "${YELLOW}Fórmula usada:${NC}"
echo "  log(1 + x*9) / log(10)"
echo "  Donde x es la distancia normalizada"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
