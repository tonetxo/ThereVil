package com.theremin.app.utils

class SmoothFilter(private val alpha: Float = 0.1f) {
    
    private var smoothedValue = 0f
    private var isInitialized = false
    
    fun filter(newValue: Float): Float {
        if (!isInitialized) {
            smoothedValue = newValue
            isInitialized = true
            return smoothedValue
        }
        
        smoothedValue = alpha * newValue + (1 - alpha) * smoothedValue
        return smoothedValue
    }
    
    fun reset() {
        smoothedValue = 0f
        isInitialized = false
    }
}
