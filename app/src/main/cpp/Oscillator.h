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
