#ifndef THEREMIN_AUDIOENGINE_H
#define THEREMIN_AUDIOENGINE_H

#include <oboe/Oboe.h>
#include <atomic>
#include <memory>
#include "Oscillator.h"

class AudioEngine : public oboe::AudioStreamDataCallback,
                    public oboe::AudioStreamErrorCallback {
public:
    AudioEngine();
    ~AudioEngine();
    
    bool start();
    void stop();
    void setFrequency(float frequency);
    void setVolume(float volume);
    void setFingerStates(bool thumb, bool index, bool middle, bool ring, bool pinky);
    
    oboe::DataCallbackResult onAudioReady(
        oboe::AudioStream *audioStream,
        void *audioData,
        int32_t numFrames) override;
    
    void onErrorBeforeClose(
        oboe::AudioStream *audioStream,
        oboe::Result error) override;
    
    void onErrorAfterClose(
        oboe::AudioStream *audioStream,
        oboe::Result error) override;

private:
    std::shared_ptr<oboe::AudioStream> stream_;
    std::unique_ptr<Oscillator> oscillator_;
    std::atomic<bool> isRunning_{false};
    
    void restartStream();
};

#endif
