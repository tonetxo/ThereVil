#ifndef THEREMIN_WAVEFORMS_H
#define THEREMIN_WAVEFORMS_H

#include <cmath>
#include <cstdlib>

class WaveformGenerator {
public:
    virtual ~WaveformGenerator() = default;
    virtual float generate(double phase) const = 0;
    virtual float getGain() const { return 1.0f; }
    
protected:
    static constexpr double TWO_PI = 2.0 * M_PI;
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
        return static_cast<float>(2.0 * (phase / TWO_PI) - 1.0);
    }
    
    float getGain() const override { return 0.9f; }
};

// Onda Triangular (Anular) - Cálida, intermedia
class TriangleWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        double normalized = phase / TWO_PI;
        return static_cast<float>(4.0 * std::abs(normalized - 0.5) - 1.0);
    }
    
    float getGain() const override { return 1.2f; }
};

// Ruido Filtrado (Meñique) - Atmosférico
class NoiseWave : public WaveformGenerator {
private:
    mutable float lastSample_{0.0f};
    static constexpr float SMOOTHING = 0.95f;
    
public:
    float generate(double phase) const override {
        float whitenoise = (static_cast<float>(rand()) / static_cast<float>(RAND_MAX)) * 2.0f - 1.0f;
        lastSample_ = SMOOTHING * lastSample_ + (1.0f - SMOOTHING) * whitenoise;
        return lastSample_;
    }
    
    float getGain() const override { return 0.5f; }
};

#endif
