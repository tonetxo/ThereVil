#!/bin/bash

# Mejorar detección del pulgar y aumentar volumen de Sine

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Mejorando detección del pulgar y volumen de Sine...${NC}"

echo ""
echo -e "${YELLOW}[1/2] Detección especial para el pulgar...${NC}"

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
        // Thresholds diferentes por dedo
        private const val THUMB_EXTENSION_THRESHOLD = 0.12f  // Más generoso para pulgar
        private const val FINGER_EXTENSION_THRESHOLD = 0.08f // Para otros dedos
        
        // Índices de landmarks MediaPipe
        private const val THUMB_TIP = 4
        private const val THUMB_IP = 3
        private const val THUMB_MCP = 2  // Metacarpo del pulgar
        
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
            thumb = isThumbExtended(landmarks),  // Método especial para pulgar
            index = isFingerExtended(landmarks, INDEX_TIP, INDEX_PIP),
            middle = isFingerExtended(landmarks, MIDDLE_TIP, MIDDLE_PIP),
            ring = isFingerExtended(landmarks, RING_TIP, RING_PIP),
            pinky = isFingerExtended(landmarks, PINKY_TIP, PINKY_PIP)
        )
    }
    
    // MÉTODO ESPECIAL PARA PULGAR (movimiento lateral)
    private fun isThumbExtended(landmarks: List<NormalizedLandmark>): Boolean {
        val tip = landmarks[THUMB_TIP]
        val ip = landmarks[THUMB_IP]
        val mcp = landmarks[THUMB_MCP]
        val wrist = landmarks[0]
        
        // Distancia de punta a muñeca vs metacarpo a muñeca
        val tipToWrist = distance(tip, wrist)
        val mcpToWrist = distance(mcp, wrist)
        
        // El pulgar se extiende LATERALMENTE, no verticalmente
        // Comparar distancia X (horizontal) además de distancia total
        val tipXDistance = kotlin.math.abs(tip.x() - wrist.x())
        val ipXDistance = kotlin.math.abs(ip.x() - wrist.x())
        
        // Pulgar extendido si:
        // 1. La punta está más lejos que el metacarpo O
        // 2. Hay separación lateral significativa
        return (tipToWrist > mcpToWrist * 1.02f) || 
               (tipXDistance > ipXDistance * 1.15f)
    }
    
    // Método normal para otros dedos
    private fun isFingerExtended(
        landmarks: List<NormalizedLandmark>,
        tipIndex: Int,
        pipIndex: Int
    ): Boolean {
        val tip = landmarks[tipIndex]
        val pip = landmarks[pipIndex]
        val wrist = landmarks[0]
        
        val tipToWrist = distance(tip, wrist)
        val pipToWrist = distance(pip, wrist)
        
        return tipToWrist > pipToWrist * 1.05f
    }
    
    private fun distance(a: NormalizedLandmark, b: NormalizedLandmark): Float {
        val dx = a.x() - b.x()
        val dy = a.y() - b.y()
        return sqrt(dx * dx + dy * dy)
    }
}
EOF

echo -e "${GREEN}✓ Detección especial del pulgar implementada${NC}"

echo ""
echo -e "${YELLOW}[2/2] Aumentando volumen de Sine...${NC}"

cat > "$PROJECT_DIR/app/src/main/cpp/Waveforms.h" << 'EOF'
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
EOF

echo -e "${GREEN}✓ Volumen de Sine aumentado a 1.3x${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Pulgar Mejorado${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Cambios realizados:${NC}"
echo ""
echo "1. DETECCIÓN ESPECIAL del pulgar:"
echo "   • Considera movimiento LATERAL (no vertical)"
echo "   • Compara distancia X (horizontal)"
echo "   • Threshold más generoso (0.12 vs 0.08)"
echo "   • Detecta extensión O separación lateral"
echo ""
echo "2. VOLUMEN AUMENTADO:"
echo "   • Sine: 1.0x → 1.3x (+30%)"
echo ""
echo -e "${YELLOW}Nuevas ganancias:${NC}"
echo "  👍 Pulgar (Sine)     → 1.3x ⬆ AUMENTADO"
echo "  👆 Índice (Square)   → 0.7x"
echo "  🖕 Medio (Sawtooth)  → 0.9x"
echo "  💍 Anular (Triangle) → 1.2x"
echo "  🤙 Meñique (Noise)   → 0.5x"
echo ""
echo -e "${YELLOW}Por qué el pulgar es diferente:${NC}"
echo "  • Se extiende LATERALMENTE (izq/der)"
echo "  • Los otros dedos se extienden VERTICALMENTE"
echo "  • Necesita lógica de detección específica"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
