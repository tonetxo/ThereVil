package com.theremin.app

import com.theremin.app.vision.FingerStates

class AudioEngine {
    
    init {
        System.loadLibrary("theremin-audio")
    }
    
    private external fun nativeStart(): Boolean
    private external fun nativeStop()
    private external fun nativeSetFrequency(frequency: Float)
    private external fun nativeSetVolume(volume: Float)
    private external fun nativeSetFingerStates(
        thumb: Boolean,
        index: Boolean,
        middle: Boolean,
        ring: Boolean,
        pinky: Boolean
    )
    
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
        if (!isRunning) return  // No enviar si está parado
        val clampedFreq = frequency.coerceIn(20f, 4000f)
        nativeSetFrequency(clampedFreq)
    }
    
    fun setVolume(volume: Float) {
        if (!isRunning) return  // No enviar si está parado
        val clampedVol = volume.coerceIn(0f, 1f)
        nativeSetVolume(clampedVol)
    }
    
    fun setFingerStates(states: FingerStates) {
        if (!isRunning) return  // No enviar si está parado
        nativeSetFingerStates(
            states.thumb,
            states.index,
            states.middle,
            states.ring,
            states.pinky
        )
    }
    
    fun isActive(): Boolean = isRunning
}
