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
