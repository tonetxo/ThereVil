package com.theremin.app

import android.os.Handler
import android.os.Looper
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
    private var lastValidFrequency = ThereminConfig.DEFAULT_FREQUENCY
    private var lastValidVolume = ThereminConfig.DEFAULT_VOLUME
    
    private val handler = Handler(Looper.getMainLooper())
    private var holdRunnable: Runnable? = null
    
    companion object {
        private const val HOLD_TIMEOUT_MS = 150L
    }
    
    fun start(): Boolean {
        if (isRunning) return true
        isRunning = nativeStart()
        return isRunning
    }
    
    fun stop() {
        if (!isRunning) return
        cancelHoldTimer()
        nativeStop()
        isRunning = false
    }
    
    fun setFrequency(frequency: Float) {
        if (!isRunning) return
        val clampedFreq = frequency.coerceIn(ThereminConfig.MIN_FREQUENCY, ThereminConfig.MAX_FREQUENCY)
        lastValidFrequency = clampedFreq
        nativeSetFrequency(clampedFreq)
        resetHoldTimer()
    }
    
    fun setVolume(volume: Float) {
        if (!isRunning) return
        val clampedVol = volume.coerceIn(ThereminConfig.MIN_VOLUME, ThereminConfig.MAX_VOLUME)
        lastValidVolume = clampedVol
        nativeSetVolume(clampedVol)
        resetHoldTimer()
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
    
    private fun resetHoldTimer() {
        cancelHoldTimer()
        holdRunnable = Runnable {
            if (isRunning) {
                nativeSetVolume(0f)
            }
        }
        handler.postDelayed(holdRunnable!!, HOLD_TIMEOUT_MS)
    }
    
    private fun cancelHoldTimer() {
        holdRunnable?.let {
            handler.removeCallbacks(it)
            holdRunnable = null
        }
    }
}
