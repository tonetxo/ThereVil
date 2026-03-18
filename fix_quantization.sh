#!/bin/bash

# Eliminar filtrado en Kotlin - dejar interpolación solo en C++

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Eliminando doble filtrado (Kotlin + C++)...${NC}"

# 1. Actualizar HandLandmarkProcessor - eliminar SmoothFilter
cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/HandLandmarkProcessor.kt" << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange

class HandLandmarkProcessor {
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onHandInfo: ((String) -> Unit)? = null
    
    fun processLandmarks(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        
        // Landmark 9 = centro de la palma
        val palmCenter = handLandmarks[9]
        
        // DISTANCIA (coordenada Z) → FRECUENCIA
        // Sin filtrado - enviar valor directo al C++
        val distance = -palmCenter.z()
        
        val frequency = mapRange(
            value = distance,
            inMin = 0f,
            inMax = 0.3f,
            outMin = 200f,
            outMax = 2000f
        ).coerceIn(200f, 2000f)
        
        // Enviar directamente sin filtrar
        onFrequencyChange?.invoke(frequency)
        
        // ALTURA (coordenada Y) → VOLUMEN
        val height = 1.0f - palmCenter.y()
        
        val volume = mapRange(
            value = height,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        // Enviar directamente sin filtrar
        onVolumeChange?.invoke(volume)
        
        // Info
        val distanceDesc = when {
            distance < 0.1f -> "Muy cerca"
            distance < 0.2f -> "Cerca"
            distance < 0.3f -> "Media"
            else -> "Lejos"
        }
        
        onHandInfo?.invoke("$distanceDesc | ${"%.1f".format(frequency)}Hz")
    }
    
    fun reset() {
        // Sin filtros que resetear
    }
}
EOF

# 2. Aumentar agresividad de interpolación en C++ para glissando MÁS suave
cat > "$PROJECT_DIR/app/src/main/cpp/Oscillator.cpp" << 'EOF'
#include "Oscillator.h"
#include <algorithm>

Oscillator::Oscillator() {}

void Oscillator::setSampleRate(int32_t sampleRate) {
    sampleRate_ = sampleRate;
}

void Oscillator::setFrequency(float frequency) {
    targetFrequency_.store(frequency);
}

void Oscillator::setVolume(float volume) {
    targetVolume_.store(std::max(0.0f, std::min(1.0f, volume)));
}

void Oscillator::render(float* buffer, int32_t numFrames) {
    float targetFreq = targetFrequency_.load();
    float targetVol = targetVolume_.load();
    
    for (int32_t i = 0; i < numFrames; ++i) {
        // Interpolación MUY suave para glissando perfecto
        // 0.9995 = cambio extremadamente gradual
        currentFrequency_ = FREQUENCY_SMOOTHING * currentFrequency_ + 
                           (1.0f - FREQUENCY_SMOOTHING) * targetFreq;
        
        currentVolume_ = VOLUME_SMOOTHING * currentVolume_ + 
                        (1.0f - VOLUME_SMOOTHING) * targetVol;
        
        // Calcular incremento de fase
        double phaseIncrement = (currentFrequency_ * TWO_PI) / sampleRate_;
        
        // Generar muestra
        float sample = static_cast<float>(std::sin(phase_)) * currentVolume_;
        buffer[i] = sample;
        
        // Avanzar fase
        phase_ += phaseIncrement;
        
        // Normalizar fase
        if (phase_ >= TWO_PI) {
            phase_ -= TWO_PI;
        }
    }
}
EOF

cat > "$PROJECT_DIR/app/src/main/cpp/Oscillator.h" << 'EOF'
#ifndef THEREMIN_OSCILLATOR_H
#define THEREMIN_OSCILLATOR_H

#include <cmath>
#include <atomic>

class Oscillator {
public:
    Oscillator();
    
    void setSampleRate(int32_t sampleRate);
    void setFrequency(float frequency);
    void setVolume(float volume);
    void render(float* buffer, int32_t numFrames);
    
private:
    std::atomic<float> targetFrequency_{440.0f};
    std::atomic<float> targetVolume_{0.5f};
    
    float currentFrequency_{440.0f};
    float currentVolume_{0.5f};
    
    int32_t sampleRate_{48000};
    double phase_{0.0};
    
    // Glissando MUY suave (99.95% - extremadamente gradual)
    static constexpr float FREQUENCY_SMOOTHING = 0.9995f;
    static constexpr float VOLUME_SMOOTHING = 0.995f;
    static constexpr double TWO_PI = 2.0 * M_PI;
};

#endif
EOF

echo -e "${GREEN}✓ Filtrado eliminado en Kotlin${NC}"
echo -e "${GREEN}✓ Interpolación ultra-suave en C++ (99.95%)${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${YELLOW}Cambios:${NC}"
echo "  • Eliminado SmoothFilter en Kotlin"
echo "  • Valores RAW van directamente al C++"
echo "  • Interpolación ultra-suave en C++ (99.95%)"
echo "  • Glissando continuo muestra a muestra"
echo ""
echo -e "${YELLOW}Si aún cuantiza, ajusta en Oscillator.h:${NC}"
echo "  • Más suave: 0.9998f (cambio extremadamente lento)"
echo "  • Menos suave: 0.997f (cambio más rápido)"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
