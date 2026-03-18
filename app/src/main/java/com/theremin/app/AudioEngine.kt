package com.theremin.app

class AudioEngine {
    
    init {
        System.loadLibrary("theremin-audio")
    }
    
    private external fun nativeStart(): Boolean
    private external fun nativeStop()
    private external fun nativeSetFrequency(frequency: Float)
    private external fun nativeSetVolume(volume: Float)
    
    private var isRunning = false
    
    fun start(): Boolean {
        if (isRunning) return true
        isRunning = nativeStart()
        return isRunning
    }
    
    fun stop() {
        if (!isRunning) return
        nativeStop()
        isRunning = false
    }
    
    fun setFrequency(frequency: Float) {
        val clampedFreq = frequency.coerceIn(20f, 4000f)
        nativeSetFrequency(clampedFreq)
    }
    
    fun setVolume(volume: Float) {
        val clampedVol = volume.coerceIn(0f, 1f)
        nativeSetVolume(clampedVol)
    }
    
    fun isActive(): Boolean = isRunning
}
