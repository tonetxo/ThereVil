package com.theremin.app.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.util.AttributeSet
import android.view.View

class FrequencyIndicator @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {
    
    private var frequency = 440f
    private val minFreq = 200f
    private val maxFreq = 2000f
    
    private val barPaint = Paint().apply {
        style = Paint.Style.FILL
        isAntiAlias = true
    }
    
    private val backgroundPaint = Paint().apply {
        color = Color.parseColor("#1E1E1E")
        style = Paint.Style.FILL
    }
    
    fun setFrequency(freq: Float) {
        frequency = freq
        invalidate()
    }
    
    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        
        val width = width.toFloat()
        val height = height.toFloat()
        
        canvas.drawRect(0f, 0f, width, height, backgroundPaint)
        
        val normalizedFreq = (frequency - minFreq) / (maxFreq - minFreq)
        val barWidth = width * normalizedFreq.coerceIn(0f, 1f)
        
        val color = interpolateColor(
            Color.parseColor("#2196F3"),
            Color.parseColor("#F44336"),
            normalizedFreq
        )
        barPaint.color = color
        
        canvas.drawRect(0f, 0f, barWidth, height, barPaint)
    }
    
    private fun interpolateColor(startColor: Int, endColor: Int, fraction: Float): Int {
        val startA = (startColor shr 24) and 0xff
        val startR = (startColor shr 16) and 0xff
        val startG = (startColor shr 8) and 0xff
        val startB = startColor and 0xff
        
        val endA = (endColor shr 24) and 0xff
        val endR = (endColor shr 16) and 0xff
        val endG = (endColor shr 8) and 0xff
        val endB = endColor and 0xff
        
        return ((startA + (fraction * (endA - startA)).toInt()) shl 24) or
                ((startR + (fraction * (endR - startR)).toInt()) shl 16) or
                ((startG + (fraction * (endG - startG)).toInt()) shl 8) or
                (startB + (fraction * (endB - startB)).toInt())
    }
}
