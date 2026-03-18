package com.theremin.app.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.util.AttributeSet
import android.view.View
import kotlin.math.sin
import kotlin.math.PI

class WaveformView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {
    
    private var frequency = 440f
    private var volume = 0.5f
    
    private val wavePaint = Paint().apply {
        color = Color.parseColor("#00E5FF")
        strokeWidth = 5f
        style = Paint.Style.STROKE
        isAntiAlias = true
        strokeCap = Paint.Cap.ROUND
    }
    
    private val centerLinePaint = Paint().apply {
        color = Color.parseColor("#424242")
        strokeWidth = 2f
        style = Paint.Style.STROKE
        isAntiAlias = true
    }
    
    private val path = Path()
    
    fun setFrequency(freq: Float) {
        frequency = freq
        invalidate()
    }
    
    fun setVolume(vol: Float) {
        volume = vol
        invalidate()
    }
    
    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        
        val width = width.toFloat()
        val height = height.toFloat()
        val centerY = height / 2f
        
        canvas.drawLine(0f, centerY, width, centerY, centerLinePaint)
        
        val amplitude = (height / 2f) * volume * 0.8f
        val wavelength = width / (frequency / 100f).coerceAtLeast(0.5f)
        
        path.reset()
        
        var firstPoint = true
        var x = 0f
        while (x <= width) {
            val y = centerY + amplitude * sin(2 * PI * x / wavelength).toFloat()
            
            if (firstPoint) {
                path.moveTo(x, y)
                firstPoint = false
            } else {
                path.lineTo(x, y)
            }
            
            x += 4f
        }
        
        canvas.drawPath(path, wavePaint)
    }
}
