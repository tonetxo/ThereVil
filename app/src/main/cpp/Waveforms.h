#ifndef THEREMIN_WAVEFORMS_H
#define THEREMIN_WAVEFORMS_H

#include <cmath>
#include <cstdlib>
#include <random>
#include <atomic>
#include "Constants.h"

class WaveformGenerator {
public:
    virtual ~WaveformGenerator() = default;
    virtual float generate(double phase) const = 0;
    virtual float getGain() const { return 1.0f; }
};

// Onda Sinusoidal (Pulgar) - Pura y suave
class SineWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return static_cast<float>(std::sin(phase));
    }
    
    float getGain() const override { return 1.3f; }  // AUMENTADA de 1.0 a 1.3
};

// Onda Cuadrada (Índice) - Brillante y sintética
class SquareWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return phase < M_PI ? 1.0f : -1.0f;
    }
    
    float getGain() const override { return 0.7f; }
};

// Onda Diente de Sierra (Medio) - Rica en armónicos
class SawtoothWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return static_cast<float>(2.0 * (phase / Theremin::TWO_PI) - 1.0);
    }
    
    float getGain() const override { return 0.9f; }
};

// Onda Triangular (Anular) - Cálida, intermedia
class TriangleWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        double normalized = phase / Theremin::TWO_PI;
        return static_cast<float>(4.0 * std::abs(normalized - 0.5) - 1.0);
    }
    
    float getGain() const override { return 1.2f; }
};

// Ruido Filtrado (Meñique) - Atmosférico
class NoiseWave : public WaveformGenerator {
private:
    mutable std::atomic<float> lastSample_{0.0f};
    static constexpr float SMOOTHING = 0.95f;
    
public:
    float generate(double phase) const override {
        static thread_local std::mt19937 generator(std::random_device{}());
        static thread_local std::uniform_real_distribution<float> distribution(-1.0f, 1.0f);
        
        float whitenoise = distribution(generator);
        float current = lastSample_.load();
        float smoothed = SMOOTHING * current + (1.0f - SMOOTHING) * whitenoise;
        lastSample_.store(smoothed);
        return smoothed;
    }
    
    float getGain() const override { return 0.5f; }
};

#endif
