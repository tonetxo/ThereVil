#!/bin/bash

# Arreglar AudioEngine.cpp - añadir método setFingerStates

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Arreglando AudioEngine.cpp...${NC}"

cat > "$PROJECT_DIR/app/src/main/cpp/AudioEngine.cpp" << 'EOF'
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
    
    if (stream_) {
        stream_->stop();
        stream_->close();
        stream_.reset();
    }
    
    isRunning_ = false;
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
    
    if (oscillator_) {
        oscillator_->render(outputBuffer, numFrames);
    } else {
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
    
    if (isRunning_) {
        restartStream();
    }
}

void AudioEngine::restartStream() {
    LOGD("Restarting stream...");
    stop();
    start();
}
EOF

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo -e "${GREEN}✓ AudioEngine.cpp arreglado${NC}"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
