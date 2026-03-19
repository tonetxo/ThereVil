package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.config.ThereminConfig
import com.theremin.app.utils.mapRange
import com.theremin.app.utils.SmoothFilter
import kotlin.math.ln
import kotlin.math.pow

class HandLandmarkProcessor {
    
    var isFrequencyInverted = false
    private var tesitura: Float = ThereminConfig.DEFAULT_TESITURA
    
    private val fingerDetector = FingerStateDetector()
    
    private val distanceFilter = SmoothFilter(alpha = ThereminConfig.DISTANCE_FILTER_ALPHA)
    private val volumeFilter = SmoothFilter(alpha = ThereminConfig.VOLUME_FILTER_ALPHA)
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onFingerStatesChange: ((FingerStates) -> Unit)? = null
    var onHandInfo: ((String) -> Unit)? = null
    
    fun setTesitura(value: Float) {
        tesitura = value.coerceIn(ThereminConfig.MIN_TESITURA, ThereminConfig.MAX_TESITURA)
    }
    
    fun processLandmarks(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        
        val fingerStates = fingerDetector.detectFingers(result)
        if (fingerStates != null) {
            onFingerStatesChange?.invoke(fingerStates)
        }
        
        val palmCenter = handLandmarks[9]
        
        val rawDistance = -palmCenter.z()
        val filteredDistance = distanceFilter.filter(rawDistance)
        
        val normalizedDistance = mapRange(
            value = filteredDistance,
            inMin = ThereminConfig.DISTANCE_MIN,
            inMax = ThereminConfig.DISTANCE_MAX,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        val logDistance = (ln(1.0 + normalizedDistance * 9.0) / ln(10.0)).toFloat()
        
        val finalDistance = if (isFrequencyInverted) {
            1.0f - logDistance
        } else {
            logDistance
        }
        
        val minFreq = ThereminConfig.BASE_FREQUENCY
        val maxFreq = ThereminConfig.BASE_FREQUENCY * 2.0.pow(tesitura.toDouble()).toFloat()
        
        val frequency = mapRange(
            value = finalDistance,
            inMin = 0f,
            inMax = 1f,
            outMin = minFreq,
            outMax = maxFreq
        ).coerceIn(minFreq, maxFreq)
        
        onFrequencyChange?.invoke(frequency)
        
        val rawHeight = 1.0f - palmCenter.y()
        val filteredHeight = volumeFilter.filter(rawHeight)
        
        val volume = mapRange(
            value = filteredHeight,
            inMin = ThereminConfig.HEIGHT_MIN,
            inMax = ThereminConfig.HEIGHT_MAX,
            outMin = ThereminConfig.MIN_VOLUME,
            outMax = ThereminConfig.MAX_VOLUME
        ).coerceIn(ThereminConfig.MIN_VOLUME, ThereminConfig.MAX_VOLUME)
        
        onVolumeChange?.invoke(volume)
        
        val fingers = fingerStates?.getActiveFingers() ?: "✊"
        val mode = if (isFrequencyInverted) "↓" else "↑"
        onHandInfo?.invoke("$fingers | ${"%.0f".format(frequency)}Hz $mode")
    }
    
    fun reset() {
        distanceFilter.reset()
        volumeFilter.reset()
    }
}