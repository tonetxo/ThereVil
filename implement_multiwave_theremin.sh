#!/bin/bash

# Implementar Theremin Multi-Onda: Una forma de onda por dedo

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Theremin Multi-Onda: 5 Formas de Onda${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

cd "$PROJECT_DIR" || exit 1

echo -e "${YELLOW}[1/8] Creando generadores de formas de onda (C++)...${NC}"

cat > app/src/main/cpp/Waveforms.h << 'EOF'
#ifndef THEREMIN_WAVEFORMS_H
#define THEREMIN_WAVEFORMS_H

#include <cmath>
#include <cstdlib>

class WaveformGenerator {
public:
    virtual ~WaveformGenerator() = default;
    virtual float generate(double phase) const = 0;
    
protected:
    static constexpr double TWO_PI = 2.0 * M_PI;
};

// Onda Sinusoidal (Pulgar) - Pura y suave
class SineWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return static_cast<float>(std::sin(phase));
    }
};

// Onda Cuadrada (Índice) - Brillante y sintética
class SquareWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return phase < M_PI ? 1.0f : -1.0f;
    }
};

// Onda Triangular (Medio) - Cálida, intermedia
class TriangleWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        double normalized = phase / TWO_PI;
        return static_cast<float>(4.0 * std::abs(normalized - 0.5) - 1.0);
    }
};

// Onda Diente de Sierra (Anular) - Rica en armónicos
class SawtoothWave : public WaveformGenerator {
public:
    float generate(double phase) const override {
        return static_cast<float>(2.0 * (phase / TWO_PI) - 1.0);
    }
};

// Ruido Filtrado (Meñique) - Atmosférico
class NoiseWave : public WaveformGenerator {
private:
    mutable float lastSample_{0.0f};
    static constexpr float SMOOTHING = 0.95f;
    
public:
    float generate(double phase) const override {
        // White noise con filtro paso bajo
        float whitenoise = (static_cast<float>(rand()) / RAND_MAX) * 2.0f - 1.0f;
        lastSample_ = SMOOTHING * lastSample_ + (1.0f - SMOOTHING) * whitenoise;
        return lastSample_;
    }
};

#endif
EOF

echo -e "${GREEN}✓ Waveforms.h creado${NC}"

echo ""
echo -e "${YELLOW}[2/8] Actualizando Oscillator.h para multi-onda...${NC}"

cat > app/src/main/cpp/Oscillator.h << 'EOF'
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
    
    // Estados de dedos (atomic para thread-safety)
    std::atomic<bool> thumbActive_{true};   // Por defecto, sine activo
    std::atomic<bool> indexActive_{false};
    std::atomic<bool> middleActive_{false};
    std::atomic<bool> ringActive_{false};
    std::atomic<bool> pinkyActive_{false};
    
    // Generadores de onda
    std::unique_ptr<SineWave> sineWave_;
    std::unique_ptr<SquareWave> squareWave_;
    std::unique_ptr<TriangleWave> triangleWave_;
    std::unique_ptr<SawtoothWave> sawtoothWave_;
    std::unique_ptr<NoiseWave> noiseWave_;
    
    static constexpr float FREQUENCY_SMOOTHING = 0.9995f;
    static constexpr float VOLUME_SMOOTHING = 0.995f;
    static constexpr double TWO_PI = 2.0 * M_PI;
};

#endif
EOF

echo -e "${GREEN}✓ Oscillator.h actualizado${NC}"

echo ""
echo -e "${YELLOW}[3/8] Actualizando Oscillator.cpp con mixing de ondas...${NC}"

cat > app/src/main/cpp/Oscillator.cpp << 'EOF'
#include "Oscillator.h"
#include <algorithm>

Oscillator::Oscillator() {
    sineWave_ = std::make_unique<SineWave>();
    squareWave_ = std::make_unique<SquareWave>();
    triangleWave_ = std::make_unique<TriangleWave>();
    sawtoothWave_ = std::make_unique<SawtoothWave>();
    noiseWave_ = std::make_unique<NoiseWave>();
}

void Oscillator::setSampleRate(int32_t sampleRate) {
    sampleRate_ = sampleRate;
}

void Oscillator::setFrequency(float frequency) {
    targetFrequency_.store(frequency);
}

void Oscillator::setVolume(float volume) {
    targetVolume_.store(std::max(0.0f, std::min(1.0f, volume)));
}

void Oscillator::setFingerStates(bool thumb, bool index, bool middle, bool ring, bool pinky) {
    thumbActive_.store(thumb);
    indexActive_.store(index);
    middleActive_.store(middle);
    ringActive_.store(ring);
    pinkyActive_.store(pinky);
}

void Oscillator::render(float* buffer, int32_t numFrames) {
    float targetFreq = targetFrequency_.load();
    float targetVol = targetVolume_.load();
    
    // Leer estados de dedos
    bool thumb = thumbActive_.load();
    bool index = indexActive_.load();
    bool middle = middleActive_.load();
    bool ring = ringActive_.load();
    bool pinky = pinkyActive_.load();
    
    // Contar dedos activos
    int activeFingers = 0;
    if (thumb) activeFingers++;
    if (index) activeFingers++;
    if (middle) activeFingers++;
    if (ring) activeFingers++;
    if (pinky) activeFingers++;
    
    // Si no hay dedos activos, silencio
    if (activeFingers == 0) {
        std::fill_n(buffer, numFrames, 0.0f);
        return;
    }
    
    // Ganancia para normalizar volumen
    float mixGain = 1.0f / activeFingers;
    
    for (int32_t i = 0; i < numFrames; ++i) {
        // Interpolación suave de frecuencia y volumen
        currentFrequency_ = FREQUENCY_SMOOTHING * currentFrequency_ + 
                           (1.0f - FREQUENCY_SMOOTHING) * targetFreq;
        
        currentVolume_ = VOLUME_SMOOTHING * currentVolume_ + 
                        (1.0f - VOLUME_SMOOTHING) * targetVol;
        
        // Calcular incremento de fase
        double phaseIncrement = (currentFrequency_ * TWO_PI) / sampleRate_;
        
        // Mezclar formas de onda activas
        float sample = 0.0f;
        
        if (thumb) sample += sineWave_->generate(phase_) * mixGain;
        if (index) sample += squareWave_->generate(phase_) * mixGain;
        if (middle) sample += triangleWave_->generate(phase_) * mixGain;
        if (ring) sample += sawtoothWave_->generate(phase_) * mixGain;
        if (pinky) sample += noiseWave_->generate(phase_) * mixGain;
        
        // Aplicar volumen
        buffer[i] = sample * currentVolume_;
        
        // Avanzar fase
        phase_ += phaseIncrement;
        if (phase_ >= TWO_PI) {
            phase_ -= TWO_PI;
        }
    }
}
EOF

echo -e "${GREEN}✓ Oscillator.cpp actualizado${NC}"

echo ""
echo -e "${YELLOW}[4/8] Actualizando native-lib.cpp con JNI para dedos...${NC}"

cat > app/src/main/cpp/native-lib.cpp << 'EOF'
#include <jni.h>
#include <memory>
#include "AudioEngine.h"

static std::unique_ptr<AudioEngine> audioEngine;

extern "C" {

JNIEXPORT jboolean JNICALL
Java_com_theremin_app_AudioEngine_nativeStart(JNIEnv* env, jobject) {
    if (!audioEngine) {
        audioEngine = std::make_unique<AudioEngine>();
    }
    return audioEngine->start();
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeStop(JNIEnv* env, jobject) {
    if (audioEngine) {
        audioEngine->stop();
    }
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeSetFrequency(
    JNIEnv* env, jobject, jfloat frequency) {
    if (audioEngine) {
        audioEngine->setFrequency(frequency);
    }
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeSetVolume(
    JNIEnv* env, jobject, jfloat volume) {
    if (audioEngine) {
        audioEngine->setVolume(volume);
    }
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeSetFingerStates(
    JNIEnv* env, jobject, jboolean thumb, jboolean index, 
    jboolean middle, jboolean ring, jboolean pinky) {
    if (audioEngine) {
        audioEngine->setFingerStates(thumb, index, middle, ring, pinky);
    }
}

}
EOF

echo -e "${GREEN}✓ native-lib.cpp actualizado${NC}"

echo ""
echo -e "${YELLOW}[5/8] Actualizando AudioEngine.h...${NC}"

cat > app/src/main/cpp/AudioEngine.h << 'EOF'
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
EOF

echo -e "${GREEN}✓ AudioEngine.h actualizado${NC}"

echo ""
echo -e "${YELLOW}[6/8] Creando FingerStateDetector.kt...${NC}"

mkdir -p app/src/main/java/com/theremin/app/vision

cat > app/src/main/java/com/theremin/app/vision/FingerStateDetector.kt << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.components.containers.NormalizedLandmark
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import kotlin.math.sqrt

data class FingerStates(
    val thumb: Boolean,
    val index: Boolean,
    val middle: Boolean,
    val ring: Boolean,
    val pinky: Boolean
) {
    fun activeCount(): Int {
        var count = 0
        if (thumb) count++
        if (index) count++
        if (middle) count++
        if (ring) count++
        if (pinky) count++
        return count
    }
    
    fun getActiveFingers(): String {
        val fingers = mutableListOf<String>()
        if (thumb) fingers.add("👍")
        if (index) fingers.add("👆")
        if (middle) fingers.add("🖕")
        if (ring) fingers.add("💍")
        if (pinky) fingers.add("🤙")
        return if (fingers.isEmpty()) "✊" else fingers.joinToString("")
    }
}

class FingerStateDetector {
    
    companion object {
        private const val EXTENSION_THRESHOLD = 0.15f
        
        // Índices de landmarks MediaPipe
        private const val THUMB_TIP = 4
        private const val THUMB_IP = 3
        
        private const val INDEX_TIP = 8
        private const val INDEX_PIP = 6
        
        private const val MIDDLE_TIP = 12
        private const val MIDDLE_PIP = 10
        
        private const val RING_TIP = 16
        private const val RING_PIP = 14
        
        private const val PINKY_TIP = 20
        private const val PINKY_PIP = 18
    }
    
    fun detectFingers(result: HandLandmarkerResult): FingerStates? {
        if (result.landmarks().isEmpty()) return null
        
        val landmarks = result.landmarks()[0]
        
        return FingerStates(
            thumb = isFingerExtended(landmarks, THUMB_TIP, THUMB_IP),
            index = isFingerExtended(landmarks, INDEX_TIP, INDEX_PIP),
            middle = isFingerExtended(landmarks, MIDDLE_TIP, MIDDLE_PIP),
            ring = isFingerExtended(landmarks, RING_TIP, RING_PIP),
            pinky = isFingerExtended(landmarks, PINKY_TIP, PINKY_PIP)
        )
    }
    
    private fun isFingerExtended(
        landmarks: List<NormalizedLandmark>,
        tipIndex: Int,
        pipIndex: Int
    ): Boolean {
        val tip = landmarks[tipIndex]
        val pip = landmarks[pipIndex]
        val wrist = landmarks[0]
        
        // Distancia de la punta al wrist vs articulación al wrist
        val tipToWrist = distance(tip, wrist)
        val pipToWrist = distance(pip, wrist)
        
        // Dedo extendido si la punta está más lejos que la articulación
        return tipToWrist > pipToWrist * 1.1f
    }
    
    private fun distance(a: NormalizedLandmark, b: NormalizedLandmark): Float {
        val dx = a.x() - b.x()
        val dy = a.y() - b.y()
        return sqrt(dx * dx + dy * dy)
    }
}
EOF

echo -e "${GREEN}✓ FingerStateDetector.kt creado${NC}"

echo ""
echo -e "${YELLOW}[7/8] Actualizando HandLandmarkProcessor.kt...${NC}"

cat > app/src/main/java/com/theremin/app/vision/HandLandmarkProcessor.kt << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange

class HandLandmarkProcessor {
    
    private val fingerDetector = FingerStateDetector()
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onFingerStatesChange: ((FingerStates) -> Unit)? = null
    var onHandInfo: ((String) -> Unit)? = null
    
    fun processLandmarks(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        
        // Detectar estados de dedos
        val fingerStates = fingerDetector.detectFingers(result)
        if (fingerStates != null) {
            onFingerStatesChange?.invoke(fingerStates)
        }
        
        // Landmark 9 = centro de la palma
        val palmCenter = handLandmarks[9]
        
        // DISTANCIA → FRECUENCIA
        val distance = -palmCenter.z()
        
        val frequency = mapRange(
            value = distance,
            inMin = 0f,
            inMax = 0.3f,
            outMin = 200f,
            outMax = 2000f
        ).coerceIn(200f, 2000f)
        
        onFrequencyChange?.invoke(frequency)
        
        // ALTURA → VOLUMEN
        val height = 1.0f - palmCenter.y()
        
        val volume = mapRange(
            value = height,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        onVolumeChange?.invoke(volume)
        
        // Info
        val fingers = fingerStates?.getActiveFingers() ?: "✊"
        onHandInfo?.invoke("$fingers | ${"%.1f".format(frequency)}Hz")
    }
    
    fun reset() {
        // Nada que resetear
    }
}
EOF

echo -e "${GREEN}✓ HandLandmarkProcessor.kt actualizado${NC}"

echo ""
echo -e "${YELLOW}[8/8] Actualizando AudioEngine.kt y MainActivity.kt...${NC}"

cat > app/src/main/java/com/theremin/app/AudioEngine.kt << 'EOF'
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
        val clampedFreq = frequency.coerceIn(20f, 4000f)
        nativeSetFrequency(clampedFreq)
    }
    
    fun setVolume(volume: Float) {
        val clampedVol = volume.coerceIn(0f, 1f)
        nativeSetVolume(clampedVol)
    }
    
    fun setFingerStates(states: FingerStates) {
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

# Actualizar solo el fragmento relevante de MainActivity
cat >> /tmp/mainactivity_snippet.txt << 'EOF'

// En MainActivity.onCreate(), añadir después de landmarkProcessor.onVolumeChange:

landmarkProcessor.onFingerStatesChange = { states ->
    audioEngine.setFingerStates(states)
    // UI update si quieres mostrar dedos activos
}
EOF

echo -e "${GREEN}✓ AudioEngine.kt actualizado${NC}"
echo -e "${YELLOW}  Nota: Añade manualmente el callback onFingerStatesChange en MainActivity${NC}"
echo -e "${YELLOW}  (Ver /tmp/mainactivity_snippet.txt)${NC}"

# Limpiar build
rm -rf app/.cxx
rm -rf app/build

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Theremin Multi-Onda Implementado${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${BLUE}Formas de onda asignadas:${NC}"
echo "  👍 Pulgar  → Sine (suave, pura)"
echo "  👆 Índice  → Square (brillante)"
echo "  🖕 Medio   → Triangle (cálida)"
echo "  💍 Anular  → Sawtooth (rica)"
echo "  🤙 Meñique → Noise (atmosférico)"
echo ""
echo -e "${YELLOW}Ejemplos de combinaciones:${NC}"
echo "  ✋ Todos   → Sintetizador complejo"
echo "  👆🖕      → Órgano (square + triangle)"
echo "  👍        → Flauta pura"
echo "  ✊        → Silencio"
echo ""
echo -e "${BLUE}Próximos pasos:${NC}"
echo "1. Android Studio → File → Sync Project"
echo "2. Build → Rebuild Project"
echo "3. Añade el callback en MainActivity (ver /tmp/mainactivity_snippet.txt)"
echo "4. Run en tu dispositivo"
echo ""
echo -e "${GREEN}¡Experimenta con diferentes combinaciones de dedos! 🎵✋${NC}"
