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
