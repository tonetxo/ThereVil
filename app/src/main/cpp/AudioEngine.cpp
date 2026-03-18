#include "AudioEngine.h"
#include <android/log.h>

#define LOG_TAG "ThereminAudio"
#define LOGD(...) __android_log_print(ANDROID_LOG_DEBUG, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

AudioEngine::AudioEngine() {
    oscillator_ = std::make_unique<Oscillator>();
}

AudioEngine::~AudioEngine() {
    stop();
}

bool AudioEngine::start() {
    if (isRunning_) {
        LOGD("AudioEngine already running");
        return true;
    }
    
    oboe::AudioStreamBuilder builder;
    
    oboe::Result result = builder.setDirection(oboe::Direction::Output)
        ->setPerformanceMode(oboe::PerformanceMode::LowLatency)
        ->setSharingMode(oboe::SharingMode::Exclusive)
        ->setFormat(oboe::AudioFormat::Float)
        ->setChannelCount(oboe::ChannelCount::Mono)
        ->setSampleRate(48000)
        ->setDataCallback(this)
        ->setErrorCallback(this)
        ->openStream(stream_);
    
    if (result != oboe::Result::OK) {
        LOGE("Failed to create stream: %s", oboe::convertToText(result));
        return false;
    }
    
    oscillator_->setSampleRate(stream_->getSampleRate());
    
    result = stream_->requestStart();
    if (result != oboe::Result::OK) {
        LOGE("Failed to start stream: %s", oboe::convertToText(result));
        stream_->close();
        stream_.reset();
        return false;
    }
    
    isRunning_ = true;
    LOGD("AudioEngine started successfully");
    return true;
}

void AudioEngine::stop() {
    if (!isRunning_) {
        return;
    }
    
    isRunning_ = false;
    
    if (stream_) {
        // Detener primero
        oboe::Result result = stream_->stop();
        if (result != oboe::Result::OK) {
            LOGE("Error stopping stream: %s", oboe::convertToText(result));
        }
        
        // Luego cerrar
        result = stream_->close();
        if (result != oboe::Result::OK) {
            LOGE("Error closing stream: %s", oboe::convertToText(result));
        }
        
        stream_.reset();
    }
    
    LOGD("AudioEngine stopped");
}

void AudioEngine::setFrequency(float frequency) {
    if (oscillator_) {
        oscillator_->setFrequency(frequency);
    }
}

void AudioEngine::setVolume(float volume) {
    if (oscillator_) {
        oscillator_->setVolume(volume);
    }
}

void AudioEngine::setFingerStates(bool thumb, bool index, bool middle, bool ring, bool pinky) {
    if (oscillator_) {
        oscillator_->setFingerStates(thumb, index, middle, ring, pinky);
    }
}

oboe::DataCallbackResult AudioEngine::onAudioReady(
    oboe::AudioStream *audioStream,
    void *audioData,
    int32_t numFrames) {
    
    auto *outputBuffer = static_cast<float *>(audioData);
    
    // Solo generar audio si estamos corriendo
    if (isRunning_ && oscillator_) {
        oscillator_->render(outputBuffer, numFrames);
    } else {
        // Silencio si estamos parados
        std::fill_n(outputBuffer, numFrames, 0.0f);
    }
    
    return oboe::DataCallbackResult::Continue;
}

void AudioEngine::onErrorBeforeClose(
    oboe::AudioStream *audioStream,
    oboe::Result error) {
    LOGE("Error before close: %s", oboe::convertToText(error));
}

void AudioEngine::onErrorAfterClose(
    oboe::AudioStream *audioStream,
    oboe::Result error) {
    LOGE("Error after close: %s", oboe::convertToText(error));
    
    // NO reiniciar automáticamente - dejar que MainActivity lo maneje
    isRunning_ = false;
}

void AudioEngine::restartStream() {
    LOGD("Restarting stream...");
    stop();
    start();
}
