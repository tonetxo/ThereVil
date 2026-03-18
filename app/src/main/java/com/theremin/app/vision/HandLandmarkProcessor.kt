package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange

class HandLandmarkProcessor {
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onHandInfo: ((String) -> Unit)? = null
    
    fun processLandmarks(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        
        // Landmark 9 = centro de la palma
        val palmCenter = handLandmarks[9]
        
        // DISTANCIA (coordenada Z) → FRECUENCIA
        // Sin filtrado - enviar valor directo al C++
        val distance = -palmCenter.z()
        
        val frequency = mapRange(
            value = distance,
            inMin = 0f,
            inMax = 0.3f,
            outMin = 200f,
            outMax = 2000f
        ).coerceIn(200f, 2000f)
        
        // Enviar directamente sin filtrar
        onFrequencyChange?.invoke(frequency)
        
        // ALTURA (coordenada Y) → VOLUMEN
        val height = 1.0f - palmCenter.y()
        
        val volume = mapRange(
            value = height,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        // Enviar directamente sin filtrar
        onVolumeChange?.invoke(volume)
        
        // Info
        val distanceDesc = when {
            distance < 0.1f -> "Muy cerca"
            distance < 0.2f -> "Cerca"
            distance < 0.3f -> "Media"
            else -> "Lejos"
        }
        
        onHandInfo?.invoke("$distanceDesc | ${"%.1f".format(frequency)}Hz")
    }
    
    fun reset() {
        // Sin filtros que resetear
    }
}
