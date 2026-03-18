package com.theremin.app.utils

class SmoothFilter(private val alpha: Float = 0.15f) {
    
    private var filteredValue: Float? = null
    
    fun filter(newValue: Float): Float {
        val current = filteredValue
        
        return if (current == null) {
            filteredValue = newValue
            newValue
        } else {
            // Filtro de media móvil exponencial
            val smoothed = alpha * newValue + (1f - alpha) * current
            filteredValue = smoothed
            smoothed
        }
    }
    
    fun reset() {
        filteredValue = null
    }
}
