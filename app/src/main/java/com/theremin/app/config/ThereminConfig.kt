package com.theremin.app.config

object ThereminConfig {
    
    // RANGOS DE FRECUENCIA
    const val MIN_FREQUENCY = 200f
    const val MAX_FREQUENCY = 2000f
    const val DEFAULT_FREQUENCY = 440f
    
    // TESITURA (rango de octavas desde frecuencia base)
    const val MIN_TESITURA = 1.5f    // 1.5 octavas
    const val MAX_TESITURA = 3.0f    // 3 octavas
    const val DEFAULT_TESITURA = 2.0f // 2 octavas (una octava completa)
    const val BASE_FREQUENCY = 220f   // Frecuencia base (A3)
    
    // RANGOS DE VOLUMEN
    const val MIN_VOLUME = 0f
    const val MAX_VOLUME = 1f
    const val DEFAULT_VOLUME = 0.5f
    
    // PARÁMETROS DE VISIÓN (cámara)
    const val CAMERA_WIDTH = 640
    const val CAMERA_HEIGHT = 480
    
    // PARÁMETROS DE DETECCIÓN DE MANO
    const val MIN_HAND_DETECTION_CONFIDENCE = 0.5f
    const val MIN_HAND_PRESENCE_CONFIDENCE = 0.5f
    const val MIN_HAND_TRACKING_CONFIDENCE = 0.5f
    
    // FILTROS DE SUAVIZADO (alpha: 0-1, más alto = más sensible)
    const val DISTANCE_FILTER_ALPHA = 0.08f    // Filtro de distancia (frecuencia)
    const val VOLUME_FILTER_ALPHA = 0.12f       // Filtro de volumen
    const val SENSOR_FILTER_ALPHA = 0.15f       // Filtro para sensores
    
    // DISTANCIA A FRECUENCIA
    const val DISTANCE_MIN = -0.05f
    const val DISTANCE_MAX = 0.5f
    
    // ALTURA A VOLUMEN
    const val HEIGHT_MIN = 0.2f
    const val HEIGHT_MAX = 0.8f
    
    // MAPEO DE FRECUENCIA (desde distancia normalizada)
    const val FREQ_FROM_DISTANCE_MIN = MIN_FREQUENCY
    const val FREQ_FROM_DISTANCE_MAX = MAX_FREQUENCY
    
    // Función auxiliar para calcular frecuencia máxima según tesitura
    fun getMaxFrequencyForTesitura(tesitura: Float): Float {
        return BASE_FREQUENCY * kotlin.math.pow(2.0, tesitura.toDouble()).toFloat()
    }
}