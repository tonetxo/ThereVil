#!/bin/bash

# Arreglar rotación del skeleton

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Arreglando rotación del skeleton...${NC}"

cat > "$PROJECT_DIR/app/src/main/java/com/theremin/app/ui/HandSkeletonView.kt" << 'EOF'
package com.theremin.app.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.util.AttributeSet
import android.view.View
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult

class HandSkeletonView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {
    
    private var landmarkerResult: HandLandmarkerResult? = null
    
    private val pointPaint = Paint().apply {
        color = Color.parseColor("#00E5FF")
        strokeWidth = 12f
        style = Paint.Style.FILL
        isAntiAlias = true
    }
    
    private val linePaint = Paint().apply {
        color = Color.parseColor("#00E5FF")
        strokeWidth = 8f
        style = Paint.Style.STROKE
        isAntiAlias = true
        alpha = 180
    }
    
    private val palmCenterPaint = Paint().apply {
        color = Color.parseColor("#FF00E5")
        strokeWidth = 20f
        style = Paint.Style.FILL
        isAntiAlias = true
    }
    
    // Conexiones del skeleton
    private val handConnections = listOf(
        // Pulgar
        Pair(0, 1), Pair(1, 2), Pair(2, 3), Pair(3, 4),
        // Índice
        Pair(0, 5), Pair(5, 6), Pair(6, 7), Pair(7, 8),
        // Medio
        Pair(0, 9), Pair(9, 10), Pair(10, 11), Pair(11, 12),
        // Anular
        Pair(0, 13), Pair(13, 14), Pair(14, 15), Pair(15, 16),
        // Meñique
        Pair(0, 17), Pair(17, 18), Pair(18, 19), Pair(19, 20),
        // Palma
        Pair(5, 9), Pair(9, 13), Pair(13, 17)
    )
    
    fun updateHand(result: HandLandmarkerResult?) {
        landmarkerResult = result
        invalidate()
    }
    
    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        
        val result = landmarkerResult ?: return
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        val imageWidth = width.toFloat()
        val imageHeight = height.toFloat()
        
        // Guardar estado del canvas
        canvas.save()
        
        // ROTAR 90° en sentido horario para cámara trasera en portrait
        // El centro de rotación es el centro de la view
        canvas.rotate(90f, imageWidth / 2, imageHeight / 2)
        
        // Ajustar escala porque después de rotar las dimensiones están invertidas
        val scaleFactor = imageWidth / imageHeight
        canvas.scale(scaleFactor, 1f / scaleFactor, imageWidth / 2, imageHeight / 2)
        
        // Dibujar líneas (skeleton)
        for (connection in handConnections) {
            val start = handLandmarks[connection.first]
            val end = handLandmarks[connection.second]
            
            val startX = start.x() * imageHeight  // Usar imageHeight porque está rotado
            val startY = start.y() * imageWidth   // Usar imageWidth porque está rotado
            val endX = end.x() * imageHeight
            val endY = end.y() * imageWidth
            
            canvas.drawLine(startX, startY, endX, endY, linePaint)
        }
        
        // Dibujar puntos (landmarks)
        for (landmark in handLandmarks) {
            val x = landmark.x() * imageHeight
            val y = landmark.y() * imageWidth
            
            canvas.drawCircle(x, y, 6f, pointPaint)
        }
        
        // Destacar centro de la palma (landmark 9)
        val palmCenter = handLandmarks[9]
        val palmX = palmCenter.x() * imageHeight
        val palmY = palmCenter.y() * imageWidth
        
        canvas.drawCircle(palmX, palmY, 10f, palmCenterPaint)
        
        // Restaurar canvas
        canvas.restore()
    }
}
EOF

echo -e "${GREEN}✓ Skeleton arreglado${NC}"
echo ""
echo -e "${YELLOW}Si la rotación aún no es correcta, prueba:${NC}"
echo "  - Cambiar 90f a -90f (rotar en sentido contrario)"
echo "  - Cambiar 90f a 180f o 270f (otras orientaciones)"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
