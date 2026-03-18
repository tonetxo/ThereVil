package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange
import kotlin.math.pow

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
        // Z es profundidad (más negativo = más lejos)
        val rawDistance = -palmCenter.z()
        
        // RANGO EXPANDIDO: 0.0 a 0.5 (antes era 0.0 a 0.3)
        // Esto cubre mucho más rango de movimiento
        val normalizedDistance = mapRange(
            value = rawDistance,
            inMin = -0.05f,   // Permite valores ligeramente negativos
            inMax = 0.5f,     // Rango mucho mayor (antes 0.3)
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        // CURVA EXPONENCIAL: Da más sensibilidad en todo el rango
        // x^1.5 hace que los cambios sean más progresivos
        val exponentialDistance = normalizedDistance.pow(1.5f)
        
        // Mapear a frecuencia
        val frequency = mapRange(
            value = exponentialDistance,
            inMin = 0f,
            inMax = 1f,
            outMin = 200f,   // Cerca = grave
            outMax = 2000f   // Lejos = agudo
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
        
        // Info para debug
        val fingers = fingerStates?.getActiveFingers() ?: "✊"
        val distDebug = "Z:${"%.3f".format(rawDistance)} D:${"%.2f".format(normalizedDistance)}"
        onHandInfo?.invoke("$fingers | ${"%.0f".format(frequency)}Hz | $distDebug")
    }
    
    fun reset() {
        // Nada que resetear
    }
}
