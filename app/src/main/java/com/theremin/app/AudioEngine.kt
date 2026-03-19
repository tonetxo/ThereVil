package com.theremin.app

import com.theremin.app.config.ThereminConfig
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
        if (!isRunning) return
        val clampedFreq = frequency.coerceIn(ThereminConfig.MIN_FREQUENCY, ThereminConfig.MAX_FREQUENCY)
        nativeSetFrequency(clampedFreq)
    }
    
    fun setVolume(volume: Float) {
        if (!isRunning) return
        val clampedVol = volume.coerceIn(ThereminConfig.MIN_VOLUME, ThereminConfig.MAX_VOLUME)
        nativeSetVolume(clampedVol)
    }
    
    fun setFingerStates(states: FingerStates) {
        if (!isRunning) return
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
