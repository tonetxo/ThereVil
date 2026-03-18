#!/bin/bash

# Arreglar reinicio de audio al cambiar de ventana o pausar

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Arreglando gestión de ciclo de vida del audio...${NC}"

echo ""
echo -e "${YELLOW}[1/3] Actualizando MainActivity con lifecycle callbacks...${NC}"

# Crear snippet para añadir a MainActivity
cat > /tmp/mainactivity_lifecycle_snippet.txt << 'EOF'
// AÑADIR en MainActivity.kt después de onCreate():

override fun onResume() {
    super.onResume()
    // Reiniciar audio cuando vuelve al foco
    if (!audioEngine.isActive()) {
        audioEngine.start()
    }
}

override fun onPause() {
    super.onPause()
    // Detener audio cuando pierde el foco
    audioEngine.stop()
}

override fun onDestroy() {
    super.onDestroy()
    audioEngine.stop()
    handTracker.close()
    cameraManager.stopCamera()
}
EOF

echo -e "${YELLOW}Ver snippet en: /tmp/mainactivity_lifecycle_snippet.txt${NC}"
echo -e "${YELLOW}(Esto hay que añadirlo manualmente a MainActivity.kt)${NC}"

echo ""
echo -e "${YELLOW}[2/3] Mejorando AudioEngine para gestión robusta...${NC}"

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
EOF

echo -e "${GREEN}✓ AudioEngine.cpp actualizado${NC}"

echo ""
echo -e "${YELLOW}[3/3] Actualizando AudioEngine.kt con método isActive()...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/AudioEngine.kt" << 'EOF'
package com.theremin.app

import com.theremin.app.vision.FingerStates

class AudioEngine {
    
    init {
        System.loadLibrary("theremin-audio")
    }
    
    private external fun nativeStart(): Boolean
    private external fun nativeStop()
    private external fun nativeSetFrequency(frequency: Float)
    private external fun nativeSetVolume(volume: Float)
    private external fun nativeSetFingerStates(
        thumb: Boolean,
        index: Boolean,
        middle: Boolean,
        ring: Boolean,
        pinky: Boolean
    )
    
    private var isRunning = false
    
    fun start(): Boolean {
        if (isRunning) return true
        isRunning = nativeStart()
        return isRunning
    }
    
    fun stop() {
        if (!isRunning) return
        nativeStop()
        isRunning = false
    }
    
    fun setFrequency(frequency: Float) {
        if (!isRunning) return  // No enviar si está parado
        val clampedFreq = frequency.coerceIn(20f, 4000f)
        nativeSetFrequency(clampedFreq)
    }
    
    fun setVolume(volume: Float) {
        if (!isRunning) return  // No enviar si está parado
        val clampedVol = volume.coerceIn(0f, 1f)
        nativeSetVolume(clampedVol)
    }
    
    fun setFingerStates(states: FingerStates) {
        if (!isRunning) return  // No enviar si está parado
        nativeSetFingerStates(
            states.thumb,
            states.index,
            states.middle,
            states.ring,
            states.pinky
        )
    }
    
    fun isActive(): Boolean = isRunning
}
EOF

echo -e "${GREEN}✓ AudioEngine.kt actualizado${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Gestión de Ciclo de Vida Arreglada${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Cambios realizados:${NC}"
echo ""
echo "1. AudioEngine.cpp:"
echo "   • Stop más robusto (stop → close → reset)"
echo "   • No reinicia automáticamente en errores"
echo "   • Silencio en callback si isRunning=false"
echo ""
echo "2. AudioEngine.kt:"
echo "   • isActive() público para checks"
echo "   • No envía datos si está parado"
echo ""
echo "3. MainActivity (MANUAL):"
echo "   • onResume() → start()"
echo "   • onPause() → stop()"
echo "   • onDestroy() → cleanup completo"
echo ""
echo -e "${RED}⚠ IMPORTANTE - PASO MANUAL REQUERIDO:${NC}"
echo ""
echo "Edita MainActivity.kt y añade estos métodos:"
echo ""
cat /tmp/mainactivity_lifecycle_snippet.txt
echo ""
echo -e "${YELLOW}Ubicación: Después de onCreate()${NC}"
echo ""
echo "Luego:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
