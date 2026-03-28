#include "Oscillator.h"
#include "Constants.h"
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
    
    // Normalizar para evitar clipping (evitar división por cero)
    const float normalizationFactor = (totalGain > 0.0f) ? (1.0f / totalGain) : 0.0f;
    
    for (int32_t i = 0; i < numFrames; ++i) {
        // Interpolación suave de frecuencia y volumen
        currentFrequency_ = FREQUENCY_SMOOTHING * currentFrequency_ + 
                           (1.0f - FREQUENCY_SMOOTHING) * targetFreq;
        
        currentVolume_ = VOLUME_SMOOTHING * currentVolume_ + 
                        (1.0f - VOLUME_SMOOTHING) * targetVol;
        
        // Calcular incremento de fase
        double phaseIncrement = (currentFrequency_ * Theremin::TWO_PI) / sampleRate_;
        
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
        if (phase_ >= Theremin::TWO_PI) {
            phase_ -= Theremin::TWO_PI;
        }
    }
}
