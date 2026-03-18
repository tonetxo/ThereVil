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
