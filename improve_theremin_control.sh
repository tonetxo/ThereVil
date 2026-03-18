#!/bin/bash

# Script para mejorar el control del Theremin
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Mejorando control del Theremin...${NC}"
echo ""

echo -e "${YELLOW}[1/1] Actualizando SensorManager.kt...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/SensorManager.kt" << 'EOF'
package com.theremin.app

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager as AndroidSensorManager
import com.theremin.app.utils.SmoothFilter
import com.theremin.app.utils.mapRange

class ThereminSensorManager(context: Context) {
    
    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as AndroidSensorManager
    private val accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    
    private val frequencyFilter = SmoothFilter(alpha = 0.15f)
    private val volumeFilter = SmoothFilter(alpha = 0.2f)
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onSensorData: ((String) -> Unit)? = null
    
    private var isActive = false
    
    private val accelerometerListener = object : SensorEventListener {
        override fun onSensorChanged(event: SensorEvent) {
            if (!isActive) return
            
            // Eje X: inclinación lateral (izquierda/derecha)
            // Controla la FRECUENCIA (tono)
            val tiltX = event.values[0]
            
            // Mapear inclinación lateral a frecuencia
            // Izquierda (-10) = grave (200Hz)
            // Derecha (+10) = agudo (2000Hz)
            val rawFrequency = mapRange(
                value = tiltX,
                inMin = -10f,
                inMax = 10f,
                outMin = 200f,
                outMax = 2000f
            ).coerceIn(200f, 2000f)
            
            val smoothedFrequency = frequencyFilter.filter(rawFrequency)
            onFrequencyChange?.invoke(smoothedFrequency)
            
            // Eje Y: inclinación vertical (arriba/abajo)
            // Controla el VOLUMEN
            val tiltY = event.values[1]
            
            val rawVolume = mapRange(
                value = tiltY,
                inMin = -10f,
                inMax = 10f,
                outMin = 0f,
                outMax = 1f
            ).coerceIn(0f, 1f)
            
            val smoothedVolume = volumeFilter.filter(rawVolume)
            onVolumeChange?.invoke(smoothedVolume)
            
            // Información para el usuario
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
EOF

echo -e "${GREEN}✓ SensorManager actualizado${NC}"

echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}  ✓ Control mejorado${NC}"
echo -e "${GREEN}================================${NC}"
echo ""
echo -e "${YELLOW}Nuevos controles:${NC}"
echo "  • Inclinar IZQUIERDA/DERECHA → Cambia TONO (grave/agudo)"
echo "  • Inclinar ARRIBA/ABAJO → Cambia VOLUMEN (bajo/alto)"
echo ""
echo -e "${YELLOW}En Android Studio:${NC}"
echo "  1. File → Sync Project with Gradle Files"
echo "  2. Build → Rebuild Project"
echo "  3. Run en tu dispositivo"
echo ""
