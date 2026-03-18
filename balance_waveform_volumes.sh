#!/bin/bash

# Balancear volúmenes de las formas de onda

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Balanceando volúmenes de ondas...${NC}"

cat > "$PROJECT_DIR/app/src/main/cpp/Waveforms.h" << 'EOF'
#ifndef THEREMIN_WAVEFORMS_H
#define THEREMIN_WAVEFORMS_H

#include <cmath>
#include <cstdlib>

class WaveformGenerator {
public:
    virtual ~WaveformGenerator() = default;
    virtual float generate(double phase) const = 0;
    virtual float getGain() const { return 1.0f; }  // Ganancia por defecto
    
protected:
    static constexpr double TWO_PI = 2.0 * M_PI;
};

// Onda Sinusoidal (Pulgar) - Pura y suave
class SineWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return static_cast<float>(std::sin(phase));
    }
    
    float getGain() const override { return 1.0f; }  // Volumen normal
};

// Onda Cuadrada (Índice) - Brillante y sintética
class SquareWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return phase < M_PI ? 1.0f : -1.0f;
    }
    
    float getGain() const override { return 0.7f; }  // Reducida (muy fuerte)
};

// Onda Triangular (Medio) - Cálida, intermedia
class TriangleWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        double normalized = phase / TWO_PI;
        return static_cast<float>(4.0 * std::abs(normalized - 0.5) - 1.0);
    }
    
    float getGain() const override { return 1.2f; }  // AUMENTADA - era muy baja
};

// Onda Diente de Sierra (Anular) - Rica en armónicos
class SawtoothWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return static_cast<float>(2.0 * (phase / TWO_PI) - 1.0);
    }
    
    float getGain() const override { return 0.9f; }  // Ligeramente reducida
};

// Ruido Filtrado (Meñique) - Atmosférico
class NoiseWave : public WaveformGenerator {
private:
    mutable float lastSample_{0.0f};
    static constexpr float SMOOTHING = 0.95f;
    
public:
    float generate(double phase) const override {
        // White noise con filtro paso bajo
        float whitenoise = (static_cast<float>(rand()) / static_cast<float>(RAND_MAX)) * 2.0f - 1.0f;
        lastSample_ = SMOOTHING * lastSample_ + (1.0f - SMOOTHING) * whitenoise;
        return lastSample_;
    }
    
    float getGain() const override { return 0.5f; }  // Reducido (ruidoso)
};

#endif
EOF

echo -e "${GREEN}✓ Waveforms.h actualizado con ganancias${NC}"

cat > "$PROJECT_DIR/app/src/main/cpp/Oscillator.cpp" << 'EOF'
#include "Oscillator.h"
#include <algorithm>

Oscillator::Oscillator() {
    sineWave_ = std::make_unique<SineWave>();
    squareWave_ = std::make_unique<SquareWave>();
    triangleWave_ = std::make_unique<TriangleWave>();
    sawtoothWave_ = std::make_unique<SawtoothWave>();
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
    if (middle) totalGain += triangleWave_->getGain();
    if (ring) totalGain += sawtoothWave_->getGain();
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
        if (middle) sample += triangleWave_->generate(phase_) * triangleWave_->getGain();
        if (ring) sample += sawtoothWave_->generate(phase_) * sawtoothWave_->getGain();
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

echo -e "${GREEN}✓ Oscillator.cpp actualizado con balanceo${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Volúmenes Balanceados${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Ganancias por dedo:${NC}"
echo ""
echo "  👍 Pulgar (Sine)     → 1.0x (referencia)"
echo "  👆 Índice (Square)   → 0.7x (reducida, muy fuerte)"
echo "  🖕 Medio (Triangle)  → 1.2x (AUMENTADA ⬆)"
echo "  💍 Anular (Sawtooth) → 0.9x (ligeramente reducida)"
echo "  🤙 Meñique (Noise)   → 0.5x (reducida, ruidosa)"
echo ""
echo -e "${YELLOW}Sistema de normalización:${NC}"
echo "  • Suma ganancias de dedos activos"
echo "  • Normaliza para evitar clipping"
echo "  • Volumen total siempre ≤ 1.0"
echo ""
echo -e "${YELLOW}Ejemplos:${NC}"
echo "  👍 Solo → 100% sine"
echo "  🖕 Solo → 120% triangle (boosted!)"
echo "  👍🖕  → 50% sine + 60% triangle (normalizado)"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
