#!/bin/bash

# Invertir mapeo de tono: cerca=agudo, lejos=grave (como theremin real)

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Invirtiendo mapeo de tono...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/HandLandmarkProcessor.kt" << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.SmoothFilter
import com.theremin.app.utils.mapRange

class HandLandmarkProcessor {
    
    private val frequencyFilter = SmoothFilter(alpha = 0.15f)
    private val volumeFilter = SmoothFilter(alpha = 0.2f)
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onHandInfo: ((String) -> Unit)? = null
    
    fun processLandmarks(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        
        // Landmark 9 = centro de la palma
        val palmCenter = handLandmarks[9]
        
        // DISTANCIA (coordenada Z) → FRECUENCIA
        // Z negativo indica profundidad (más negativo = más lejos)
        val distance = -palmCenter.z()
        
        // INVERTIDO: Lejos = grave, Cerca = agudo (como theremin real)
        val rawFrequency = mapRange(
            value = distance,
            inMin = 0f,      // Cerca
            inMax = 0.3f,    // Lejos
            outMin = 200f,   // Cerca = grave
            outMax = 2000f   // Lejos = agudo
        ).coerceIn(200f, 2000f)
        
        val smoothedFrequency = frequencyFilter.filter(rawFrequency)
        onFrequencyChange?.invoke(smoothedFrequency)
        
        // ALTURA (coordenada Y) → VOLUMEN
        // Y normalizado: 0 = arriba, 1 = abajo
        val height = 1.0f - palmCenter.y()
        
        val rawVolume = mapRange(
            value = height,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        val smoothedVolume = volumeFilter.filter(rawVolume)
        onVolumeChange?.invoke(smoothedVolume)
        
        // Info para el usuario
        val distanceDesc = when {
            distance < 0.1f -> "Muy cerca"
            distance < 0.2f -> "Cerca"
            distance < 0.3f -> "Media"
            else -> "Lejos"
        }
        
        onHandInfo?.invoke("$distanceDesc | ${"%.1f".format(smoothedFrequency)}Hz")
    }
    
    fun reset() {
        frequencyFilter.reset()
        volumeFilter.reset()
    }
}
EOF

echo -e "${GREEN}✓ Tono invertido${NC}"
echo ""
echo -e "${YELLOW}Nuevo comportamiento:${NC}"
echo "  • CERCA → Grave (200 Hz)"
echo "  • LEJOS → Agudo (2000 Hz)"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
