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
    std::atomic<float> frequency_{440.0f};
    std::atomic<float> volume_{0.5f};
    int32_t sampleRate_{48000};
    double phase_{0.0};
    
    static constexpr double TWO_PI = 2.0 * M_PI;
};

#endif
