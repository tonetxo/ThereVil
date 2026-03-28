package com.theremin.app

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager as AndroidSensorManager
import com.theremin.app.config.ThereminConfig
import com.theremin.app.utils.SmoothFilter
import com.theremin.app.utils.mapRange

/**
 * Controlador de sensores del Theremin (acelerómetro)
 * 
 * Esta clase implementa control de theremin mediante acelerómetro del dispositivo.
 * Actualmente NO ESTÁ CONECTADA al flujo principal de la aplicación, que usa
 * control por visión artificial (cámara + MediaPipe Hand Tracking).
 * 
 * USO FUTURO POTENCIAL:
 * - Modo de control alternativo cuando la cámara no esté disponible
 * - Combinación con visión para controles adicionales
 * - Thethermin portátil sin necesidad de cámara
 * 
 * Para activar: inyectar en MainActivity y conectar callbacks a AudioEngine.
 * 
 * @see com.theremin.app.vision.HandLandmarkProcessor para el control principal actual
 */
class ThereminSensorManager(context: Context) {
    
    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as AndroidSensorManager
    private val accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    
    private val frequencyFilter = SmoothFilter(alpha = ThereminConfig.SENSOR_FILTER_ALPHA)
    private val volumeFilter = SmoothFilter(alpha = 0.2f)
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onSensorData: ((String) -> Unit)? = null
    
    private var isActive = false
    
    private val accelerometerListener = object : SensorEventListener {
        override fun onSensorChanged(event: SensorEvent) {
            if (!isActive) return
            
            val tiltX = event.values[0]
            
            val rawFrequency = mapRange(
                value = tiltX,
                inMin = -10f,
                inMax = 10f,
                outMin = ThereminConfig.MIN_FREQUENCY,
                outMax = ThereminConfig.MAX_FREQUENCY
            ).coerceIn(ThereminConfig.MIN_FREQUENCY, ThereminConfig.MAX_FREQUENCY)
            
            val smoothedFrequency = frequencyFilter.filter(rawFrequency)
            onFrequencyChange?.invoke(smoothedFrequency)
            
            val tiltY = event.values[1]
            
            val rawVolume = mapRange(
                value = tiltY,
                inMin = -10f,
                inMax = 10f,
                outMin = ThereminConfig.MIN_VOLUME,
                outMax = ThereminConfig.MAX_VOLUME
            ).coerceIn(ThereminConfig.MIN_VOLUME, ThereminConfig.MAX_VOLUME)
            
            val smoothedVolume = volumeFilter.filter(rawVolume)
            onVolumeChange?.invoke(smoothedVolume)
            
            val direction = when {
                tiltX < -3 -> "← Izquierda"
                tiltX > 3 -> "Derecha →"
                else -> "Centro"
            }
            
            onSensorData?.invoke(
                "$direction - ${"%.1f".format(smoothedFrequency)}Hz | Vol: ${"%.0f".format(smoothedVolume * 100)}%"
            )
        }
        
        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    }
    
    fun start() {
        if (isActive) return
        
        if (accelerometer == null) {
            throw IllegalStateException("Acelerómetro no disponible")
        }
        
        sensorManager.registerListener(
            accelerometerListener,
            accelerometer,
            AndroidSensorManager.SENSOR_DELAY_GAME
        )
        
        isActive = true
    }
    
    fun stop() {
        if (!isActive) return
        
        sensorManager.unregisterListener(accelerometerListener)
        isActive = false
    }
    
    fun isRunning(): Boolean = isActive
}
