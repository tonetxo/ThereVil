package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.mapRange
import com.theremin.app.utils.SmoothFilter
import kotlin.math.ln

class HandLandmarkProcessor {
    
    // Estado de inversión
    var isInverted = false  // false = lejos agudo, true = cerca agudo
    
    private val fingerDetector = FingerStateDetector()
    
    // Filtros más agresivos para estabilizar
    private val distanceFilter = SmoothFilter(alpha = 0.08f)
    private val volumeFilter = SmoothFilter(alpha = 0.12f)
    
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
        val rawDistance = -palmCenter.z()
        
        // Filtrar la distancia RAW
        val filteredDistance = distanceFilter.filter(rawDistance)
        
        // Normalizar a rango 0-1
        val normalizedDistance = mapRange(
            value = filteredDistance,
            inMin = -0.05f,
            inMax = 0.5f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        // Curva logarítmica
        val logDistance = (ln(1.0 + normalizedDistance * 9.0) / ln(10.0)).toFloat()
        
        // ⬇️ APLICAR INVERSIÓN AQUÍ ⬇️
        val finalDistance = if (isInverted) {
            1.0f - logDistance  // Invertir: 0→1, 1→0
        } else {
            logDistance
        }
        
        // Mapear a frecuencia
        val frequency = mapRange(
            value = finalDistance,  // ← Usar finalDistance en vez de logDistance
            inMin = 0f,
            inMax = 1f,
            outMin = 200f,
            outMax = 2000f
        ).coerceIn(200f, 2000f)
        
        onFrequencyChange?.invoke(frequency)
        
        // ALTURA → VOLUMEN
        val rawHeight = 1.0f - palmCenter.y()
        val filteredHeight = volumeFilter.filter(rawHeight)
        
        val volume = mapRange(
            value = filteredHeight,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        onVolumeChange?.invoke(volume)
        
        // Info
        val fingers = fingerStates?.getActiveFingers() ?: "✊"
        val mode = if (isInverted) "↓" else "↑"
        onHandInfo?.invoke("$fingers | ${"%.0f".format(frequency)}Hz $mode")
    }
    
    fun reset() {
        distanceFilter.reset()
        volumeFilter.reset()
    }
}
