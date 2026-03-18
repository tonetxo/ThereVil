#!/bin/bash

# Mejorar rango de frecuencia - expandir mapeo de profundidad

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Expandiendo rango de frecuencia...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/HandLandmarkProcessor.kt" << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange
import kotlin.math.pow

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
        // Z es profundidad (más negativo = más lejos)
        val rawDistance = -palmCenter.z()
        
        // RANGO EXPANDIDO: 0.0 a 0.5 (antes era 0.0 a 0.3)
        // Esto cubre mucho más rango de movimiento
        val normalizedDistance = mapRange(
            value = rawDistance,
            inMin = -0.05f,   // Permite valores ligeramente negativos
            inMax = 0.5f,     // Rango mucho mayor (antes 0.3)
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        // CURVA EXPONENCIAL: Da más sensibilidad en todo el rango
        // x^1.5 hace que los cambios sean más progresivos
        val exponentialDistance = normalizedDistance.pow(1.5f)
        
        // Mapear a frecuencia
        val frequency = mapRange(
            value = exponentialDistance,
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
        val distDebug = "Z:${"%.3f".format(rawDistance)} D:${"%.2f".format(normalizedDistance)}"
        onHandInfo?.invoke("$fingers | ${"%.0f".format(frequency)}Hz | $distDebug")
    }
    
    fun reset() {
        // Nada que resetear
    }
}
EOF

echo -e "${GREEN}✓ Rango de frecuencia expandido${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Rango de Frecuencia Mejorado${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Cambios realizados:${NC}"
echo ""
echo "1. RANGO EXPANDIDO de profundidad:"
echo "   • Antes: 0.0 → 0.3"
echo "   • Ahora: -0.05 → 0.5"
echo "   • 66% más rango de movimiento"
echo ""
echo "2. CURVA EXPONENCIAL (x^1.5):"
echo "   • Evita aglomeración en extremos"
echo "   • Distribución más uniforme"
echo "   • Más sensible en rango medio"
echo ""
echo "3. DEBUG INFO añadido:"
echo "   • Muestra valor Z raw"
echo "   • Muestra distancia normalizada"
echo "   • Te ayuda a calibrar"
echo ""
echo -e "${YELLOW}Resultado esperado:${NC}"
echo "  ✓ Mano cerca (Z≈0.0) → 200 Hz"
echo "  ✓ Mano media (Z≈0.25) → ~800 Hz"
echo "  ✓ Mano lejos (Z≈0.5) → 2000 Hz"
echo ""
echo -e "${YELLOW}Calibración opcional:${NC}"
echo "Después de compilar, mira el statusText para ver:"
echo "  - Z: valor raw de profundidad"
echo "  - D: valor normalizado (0-1)"
echo ""
echo "Si sigues sin recorrido suficiente, ajusta:"
echo "  inMax = 0.5f → 0.7f (aún más rango)"
echo "  exponential: 1.5f → 1.2f (más lineal)"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
