#include "Oscillator.h"
#include <algorithm>  // Para std::max y std::min

Oscillator::Oscillator() {}

void Oscillator::setSampleRate(int32_t sampleRate) {
    sampleRate_ = sampleRate;
}

void Oscillator::setFrequency(float frequency) {
    frequency_.store(frequency);
}

void Oscillator::setVolume(float volume) {
    // Clamp entre 0 y 1
    volume_.store(std::max(0.0f, std::min(1.0f, volume)));
}

void Oscillator::render(float* buffer, int32_t numFrames) {
    float freq = frequency_.load();
    float vol = volume_.load();
    double phaseIncrement = (freq * TWO_PI) / sampleRate_;
    
    for (int32_t i = 0; i < numFrames; ++i) {
        // Generar onda sinusoidal
        float sample = static_cast<float>(std::sin(phase_)) * vol;
        buffer[i] = sample;
        
        // Avanzar fase
        phase_ += phaseIncrement;
        
        // Mantener fase en rango [0, 2π]
        if (phase_ >= TWO_PI) {
            phase_ -= TWO_PI;
        }
    }
}
