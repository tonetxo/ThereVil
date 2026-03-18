#!/bin/bash

# Estabilizar frecuencia con filtro temporal

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Estabilizando detección con filtro temporal...${NC}"

# Recrear SmoothFilter.kt (necesario para el filtrado)
cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/utils/SmoothFilter.kt" << 'EOF'
package com.theremin.app.utils

class SmoothFilter(private val alpha: Float = 0.15f) {
    
    private var filteredValue: Float? = null
    
    fun filter(newValue: Float): Float {
        val current = filteredValue
        
        return if (current == null) {
            filteredValue = newValue
            newValue
        } else {
            // Filtro de media móvil exponencial
            val smoothed = alpha * newValue + (1f - alpha) * current
            filteredValue = smoothed
            smoothed
        }
    }
    
    fun reset() {
        filteredValue = null
    }
}
EOF

echo -e "${GREEN}✓ SmoothFilter.kt creado${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/HandLandmarkProcessor.kt" << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange
import com.theremin.app.utils.SmoothFilter
import kotlin.math.ln

class HandLandmarkProcessor {
    
    private val fingerDetector = FingerStateDetector()
    
    // Filtros más agresivos para estabilizar
    private val distanceFilter = SmoothFilter(alpha = 0.08f)  // Muy suave (era 0.15)
    private val volumeFilter = SmoothFilter(alpha = 0.12f)    // Suave
    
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
        
        // FILTRAR la distancia RAW primero (antes de normalizar)
        val filteredDistance = distanceFilter.filter(rawDistance)
        
        // Normalizar a rango 0-1
        val normalizedDistance = mapRange(
            value = filteredDistance,
            inMin = -0.05f,
            inMax = 0.5f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        // Curva logarítmica
        val logDistance = (ln(1.0 + normalizedDistance * 9.0) / ln(10.0)).toFloat()
        
        // Mapear a frecuencia
        val frequency = mapRange(
            value = logDistance,
            inMin = 0f,
            inMax = 1f,
            outMin = 200f,
            outMax = 2000f
        ).coerceIn(200f, 2000f)
        
        onFrequencyChange?.invoke(frequency)
        
        // ALTURA → VOLUMEN
        val rawHeight = 1.0f - palmCenter.y()
        val filteredHeight = volumeFilter.filter(rawHeight)
        
        val volume = mapRange(
            value = filteredHeight,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        onVolumeChange?.invoke(volume)
        
        // Info
        val fingers = fingerStates?.getActiveFingers() ?: "✊"
        onHandInfo?.invoke("$fingers | ${"%.0f".format(frequency)}Hz")
    }
    
    fun reset() {
        distanceFilter.reset()
        volumeFilter.reset()
    }
}
EOF

echo -e "${GREEN}✓ HandLandmarkProcessor con filtros aplicados${NC}"

# También aumentar suavizado en C++ (doble capa de filtrado)
cat > "$PROJECT_DIR/app/src/main/cpp/Oscillator.h" << 'EOF'
#ifndef THEREMIN_OSCILLATOR_H
#define THEREMIN_OSCILLATOR_H

#include <cmath>
#include <atomic>
#include <memory>
#include "Waveforms.h"

class Oscillator {
public:
    Oscillator();
    
    void setSampleRate(int32_t sampleRate);
    void setFrequency(float frequency);
    void setVolume(float volume);
    void setFingerStates(bool thumb, bool index, bool middle, bool ring, bool pinky);
    void render(float* buffer, int32_t numFrames);
    
private:
    std::atomic<float> targetFrequency_{440.0f};
    std::atomic<float> targetVolume_{0.5f};
    
    float currentFrequency_{440.0f};
    float currentVolume_{0.5f};
    
    int32_t sampleRate_{48000};
    double phase_{0.0};
    
    // Estados de dedos
    std::atomic<bool> thumbActive_{true};
    std::atomic<bool> indexActive_{false};
    std::atomic<bool> middleActive_{false};
    std::atomic<bool> ringActive_{false};
    std::atomic<bool> pinkyActive_{false};
    
    // Generadores de onda
    std::unique_ptr<SineWave> sineWave_;
    std::unique_ptr<SquareWave> squareWave_;
    std::unique_ptr<SawtoothWave> sawtoothWave_;
    std::unique_ptr<TriangleWave> triangleWave_;
    std::unique_ptr<NoiseWave> noiseWave_;
    
    // SUAVIZADO MÁS FUERTE para eliminar jitter
    static constexpr float FREQUENCY_SMOOTHING = 0.9992f;  // Era 0.998f - MÁS suave
    static constexpr float VOLUME_SMOOTHING = 0.995f;      // Era 0.99f - MÁS suave
    static constexpr double TWO_PI = 2.0 * M_PI;
};

#endif
EOF

echo -e "${GREEN}✓ Oscillator con suavizado aumentado${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Estabilización Aplicada${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Sistema de filtrado de 2 capas:${NC}"
echo ""
echo "CAPA 1 (Kotlin) - Filtrado espacial:"
echo "  • Distancia: alpha=0.08 (muy suave)"
echo "  • Volumen: alpha=0.12 (suave)"
echo "  • Elimina jitter de detección de MediaPipe"
echo ""
echo "CAPA 2 (C++) - Filtrado temporal:"
echo "  • Frecuencia: 0.9992 (ultra suave)"
echo "  • Volumen: 0.995 (muy suave)"
echo "  • Elimina micro-variaciones en audio"
echo ""
echo -e "${YELLOW}Resultado esperado:${NC}"
echo "  ✓ Mano quieta = tono ESTABLE (sin temblor)"
echo "  ✓ Mantiene glissando suave"
echo "  ✓ Menos ruido de detección"
echo "  ✓ Más preciso para 'afinar'"
echo ""
echo -e "${YELLOW}Compromiso:${NC}"
echo "  • Más estable ← → Menos reactivo"
echo "  • Configuración optimizada para estabilidad"
echo ""
echo -e "${YELLOW}Si necesitas MÁS estabilidad:${NC}"
echo "Edita HandLandmarkProcessor.kt:"
echo "  distanceFilter = SmoothFilter(alpha = 0.05f)  // Aún más suave"
echo ""
echo -e "${YELLOW}Si necesitas MÁS reactividad:${NC}"
echo "Edita HandLandmarkProcessor.kt:"
echo "  distanceFilter = SmoothFilter(alpha = 0.15f)  // Más rápido"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
