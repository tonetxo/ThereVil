#!/bin/bash

# Mejorar Oscillator para glissando suave (sin cuantización)

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Mejorando Oscillator para glissando suave...${NC}"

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
    
    // Valores actuales (interpolados)
    float currentFrequency_{440.0f};
    float currentVolume_{0.5f};
    
    int32_t sampleRate_{48000};
    double phase_{0.0};
    
    // Factor de suavizado (glissando)
    static constexpr float FREQUENCY_SMOOTHING = 0.98f;  // Muy suave
    static constexpr float VOLUME_SMOOTHING = 0.95f;     // Suave
    static constexpr double TWO_PI = 2.0 * M_PI;
};

#endif
EOF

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
        // Interpolación exponencial suave (glissando)
        currentFrequency_ = FREQUENCY_SMOOTHING * currentFrequency_ + 
                           (1.0f - FREQUENCY_SMOOTHING) * targetFreq;
        
        currentVolume_ = VOLUME_SMOOTHING * currentVolume_ + 
                        (1.0f - VOLUME_SMOOTHING) * targetVol;
        
        // Calcular incremento de fase con frecuencia interpolada
        double phaseIncrement = (currentFrequency_ * TWO_PI) / sampleRate_;
        
        // Generar muestra de onda sinusoidal
        float sample = static_cast<float>(std::sin(phase_)) * currentVolume_;
        buffer[i] = sample;
        
        // Avanzar fase
        phase_ += phaseIncrement;
        
        // Mantener fase en rango [0, 2π]
        if (phase_ >= TWO_PI) {
            phase_ -= TWO_PI;
        }
    }
}
EOF

echo -e "${GREEN}✓ Oscillator mejorado con glissando suave${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${YELLOW}Cambios realizados:${NC}"
echo "  • Interpolación exponencial de frecuencia (98% smooth)"
echo "  • Interpolación exponencial de volumen (95% smooth)"
echo "  • Eliminada cuantización de parámetros"
echo "  • Transiciones continuas muestra a muestra"
echo ""
echo -e "${YELLOW}Resultado:${NC}"
echo "  ✓ Glissando suave como un theremin real"
echo "  ✓ Sin saltos bruscos de frecuencia"
echo "  ✓ Transiciones de volumen fluidas"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
