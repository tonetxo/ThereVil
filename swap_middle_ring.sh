#!/bin/bash

# Intercambiar formas de onda: Medio ↔ Anular

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Intercambiando Medio (Triangle) ↔ Anular (Sawtooth)...${NC}"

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
    std::unique_ptr<SawtoothWave> sawtoothWave_;   // Ahora para MEDIO
    std::unique_ptr<TriangleWave> triangleWave_;    // Ahora para ANULAR
    std::unique_ptr<NoiseWave> noiseWave_;
    
    static constexpr float FREQUENCY_SMOOTHING = 0.998f;
    static constexpr float VOLUME_SMOOTHING = 0.99f;
    static constexpr double TWO_PI = 2.0 * M_PI;
};

#endif
EOF

cat > "$PROJECT_DIR/app/src/main/cpp/Oscillator.cpp" << 'EOF'
#include "Oscillator.h"
#include <algorithm>

Oscillator::Oscillator() {
    sineWave_ = std::make_unique<SineWave>();
    squareWave_ = std::make_unique<SquareWave>();
    sawtoothWave_ = std::make_unique<SawtoothWave>();   // Para MEDIO
    triangleWave_ = std::make_unique<TriangleWave>();    // Para ANULAR
    noiseWave_ = std::make_unique<NoiseWave>();
}

void Oscillator::setSampleRate(int32_t sampleRate) {
    sampleRate_ = sampleRate;
}

void Oscillator::setFrequency(float frequency) {
    targetFrequency_.store(frequency);
}

void Oscillator::setVolume(float volume) {
    targetVolume_.store(std::max(0.0f, std::min(1.0f, volume)));
}

void Oscillator::setFingerStates(bool thumb, bool index, bool middle, bool ring, bool pinky) {
    thumbActive_.store(thumb);
    indexActive_.store(index);
    middleActive_.store(middle);
    ringActive_.store(ring);
    pinkyActive_.store(pinky);
}

void Oscillator::render(float* buffer, int32_t numFrames) {
    float targetFreq = targetFrequency_.load();
    float targetVol = targetVolume_.load();
    
    // Leer estados de dedos
    bool thumb = thumbActive_.load();
    bool index = indexActive_.load();
    bool middle = middleActive_.load();
    bool ring = ringActive_.load();
    bool pinky = pinkyActive_.load();
    
    // Si no hay dedos activos, silencio
    if (!thumb && !index && !middle && !ring && !pinky) {
        std::fill_n(buffer, numFrames, 0.0f);
        return;
    }
    
    // Calcular ganancia total considerando las ganancias individuales
    float totalGain = 0.0f;
    if (thumb) totalGain += sineWave_->getGain();
    if (index) totalGain += squareWave_->getGain();
    if (middle) totalGain += sawtoothWave_->getGain();   // MEDIO = Sawtooth
    if (ring) totalGain += triangleWave_->getGain();     // ANULAR = Triangle
    if (pinky) totalGain += noiseWave_->getGain();
    
    // Normalizar para evitar clipping
    float normalizationFactor = 1.0f / totalGain;
    
    for (int32_t i = 0; i < numFrames; ++i) {
        // Interpolación suave de frecuencia y volumen
        currentFrequency_ = FREQUENCY_SMOOTHING * currentFrequency_ + 
                           (1.0f - FREQUENCY_SMOOTHING) * targetFreq;
        
        currentVolume_ = VOLUME_SMOOTHING * currentVolume_ + 
                        (1.0f - VOLUME_SMOOTHING) * targetVol;
        
        // Calcular incremento de fase
        double phaseIncrement = (currentFrequency_ * TWO_PI) / sampleRate_;
        
        // Mezclar formas de onda activas CON SUS GANANCIAS
        float sample = 0.0f;
        
        if (thumb) sample += sineWave_->generate(phase_) * sineWave_->getGain();
        if (index) sample += squareWave_->generate(phase_) * squareWave_->getGain();
        if (middle) sample += sawtoothWave_->generate(phase_) * sawtoothWave_->getGain();   // MEDIO
        if (ring) sample += triangleWave_->generate(phase_) * triangleWave_->getGain();     // ANULAR
        if (pinky) sample += noiseWave_->generate(phase_) * noiseWave_->getGain();
        
        // Normalizar y aplicar volumen
        buffer[i] = sample * normalizationFactor * currentVolume_;
        
        // Avanzar fase
        phase_ += phaseIncrement;
        if (phase_ >= TWO_PI) {
            phase_ -= TWO_PI;
        }
    }
}
EOF

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo -e "${GREEN}✓ Asignaciones intercambiadas${NC}"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Medio ↔ Anular Intercambiados${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Nueva asignación de formas de onda:${NC}"
echo ""
echo "  👍 Pulgar  → Sine (suave, pura) - 1.0x"
echo "  👆 Índice  → Square (brillante) - 0.7x"
echo "  🖕 Medio   → Sawtooth (rica) - 0.9x ⬅ CAMBIADO"
echo "  💍 Anular  → Triangle (cálida) - 1.2x ⬅ CAMBIADO"
echo "  🤙 Meñique → Noise (atmosférico) - 0.5x"
echo ""
echo -e "${YELLOW}Resultado:${NC}"
echo "  • Medio ahora tiene Sawtooth (antes Triangle)"
echo "  • Anular ahora tiene Triangle (antes Sawtooth)"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
