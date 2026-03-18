#!/bin/bash

# Mejorar sensibilidad y reducir latencia del Theremin

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Mejorando sensibilidad y reduciendo latencia...${NC}"

echo ""
echo -e "${YELLOW}[1/3] Ajustando detección de dedos (más sensible)...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/FingerStateDetector.kt" << 'EOF'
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
        // REDUCIDO: Más sensible a extensión de dedos
        private const val EXTENSION_THRESHOLD = 0.08f  // Era 0.15f
        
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
        
        // MENOS ESTRICTO: Solo requiere 5% más distancia (era 10%)
        return tipToWrist > pipToWrist * 1.05f
    }
    
    private fun distance(a: NormalizedLandmark, b: NormalizedLandmark): Float {
        val dx = a.x() - b.x()
        val dy = a.y() - b.y()
        return sqrt(dx * dx + dy * dy)
    }
}
EOF

echo -e "${GREEN}✓ Detección más sensible${NC}"

echo ""
echo -e "${YELLOW}[2/3] Reduciendo latencia de cámara...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/CameraManager.kt" << 'EOF'
package com.theremin.app.vision

import android.content.Context
import android.graphics.Bitmap
import androidx.camera.core.*
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class ThereminCameraManager(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val previewView: PreviewView
) {
    
    private var cameraProvider: ProcessCameraProvider? = null
    private val cameraExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    
    var onFrameReady: ((Bitmap, Long) -> Unit)? = null
    
    fun startCamera() {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(context)
        
        cameraProviderFuture.addListener({
            cameraProvider = cameraProviderFuture.get()
            
            val preview = Preview.Builder()
                .build()
                .also {
                    it.setSurfaceProvider(previewView.surfaceProvider)
                }
            
            val imageAnalyzer = ImageAnalysis.Builder()
                // BAJA RESOLUCIÓN para reducir latencia
                .setTargetResolution(android.util.Size(640, 480))
                // Saltar frames si es necesario (prioriza velocidad)
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build()
                .also {
                    it.setAnalyzer(cameraExecutor) { imageProxy ->
                        processImageProxy(imageProxy)
                    }
                }
            
            val cameraSelector = CameraSelector.DEFAULT_BACK_CAMERA
            
            try {
                cameraProvider?.unbindAll()
                cameraProvider?.bindToLifecycle(
                    lifecycleOwner,
                    cameraSelector,
                    preview,
                    imageAnalyzer
                )
            } catch (e: Exception) {
                e.printStackTrace()
            }
            
        }, ContextCompat.getMainExecutor(context))
    }
    
    @androidx.annotation.OptIn(androidx.camera.core.ExperimentalGetImage::class)
    private fun processImageProxy(imageProxy: ImageProxy) {
        val mediaImage = imageProxy.image
        if (mediaImage != null) {
            val bitmap = imageProxy.toBitmap()
            val timestampMs = System.currentTimeMillis()
            
            onFrameReady?.invoke(bitmap, timestampMs)
        }
        
        imageProxy.close()
    }
    
    fun stopCamera() {
        cameraProvider?.unbindAll()
        cameraExecutor.shutdown()
    }
}
EOF

echo -e "${GREEN}✓ Latencia de cámara reducida (640x480)${NC}"

echo ""
echo -e "${YELLOW}[3/3] Aumentando respuesta del interpolador C++...${NC}"

cat > "$PROJECT_DIR/app/src/main/cpp/Oscillator.h" << 'EOF'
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
    std::unique_ptr<TriangleWave> triangleWave_;
    std::unique_ptr<SawtoothWave> sawtoothWave_;
    std::unique_ptr<NoiseWave> noiseWave_;
    
    // MÁS RÁPIDO: Respuesta más inmediata
    static constexpr float FREQUENCY_SMOOTHING = 0.998f;  // Era 0.9995f
    static constexpr float VOLUME_SMOOTHING = 0.99f;       // Era 0.995f
    static constexpr double TWO_PI = 2.0 * M_PI;
};

#endif
EOF

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo -e "${GREEN}✓ Interpolación más rápida${NC}"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Mejoras Aplicadas${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Cambios realizados:${NC}"
echo ""
echo "1. Detección de dedos MÁS SENSIBLE:"
echo "   • Threshold: 0.15 → 0.08"
echo "   • Ratio: 1.1x → 1.05x"
echo ""
echo "2. Latencia de cámara REDUCIDA:"
echo "   • Resolución: Full HD → 640x480"
echo "   • Menos pixeles = procesamiento más rápido"
echo ""
echo "3. Interpolación MÁS RÁPIDA:"
echo "   • Frecuencia: 0.9995 → 0.998 (más reactivo)"
echo "   • Volumen: 0.995 → 0.99 (más reactivo)"
echo ""
echo -e "${YELLOW}Resultado esperado:${NC}"
echo "  ✓ Dedos se detectan más fácilmente"
echo "  ✓ Menos retardo entre movimiento y sonido"
echo "  ✓ Cambios de tono/volumen más inmediatos"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
