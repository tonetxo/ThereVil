package com.theremin.app.vision

import android.content.Context
import android.graphics.Bitmap
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.config.ThereminConfig

class HandTracker(context: Context) {
    
    private var handLandmarker: HandLandmarker
    
    var onHandDetected: ((HandLandmarkerResult) -> Unit)? = null
    var onNoHandDetected: (() -> Unit)? = null
    
    init {
        val baseOptions = BaseOptions.builder()
            .setModelAssetPath("hand_landmarker.task")
            .build()
        
        val options = HandLandmarker.HandLandmarkerOptions.builder()
            .setBaseOptions(baseOptions)
            .setRunningMode(RunningMode.LIVE_STREAM)
            .setNumHands(1)
            .setMinHandDetectionConfidence(ThereminConfig.MIN_HAND_DETECTION_CONFIDENCE)
            .setMinHandPresenceConfidence(ThereminConfig.MIN_HAND_PRESENCE_CONFIDENCE)
            .setMinTrackingConfidence(ThereminConfig.MIN_HAND_TRACKING_CONFIDENCE)
            .setResultListener { result, _ ->
                if (result.landmarks().isNotEmpty()) {
                    onHandDetected?.invoke(result)
                } else {
                    onNoHandDetected?.invoke()
                }
            }
            .build()
        
        handLandmarker = HandLandmarker.createFromOptions(context, options)
    }
    
    fun processFrame(bitmap: Bitmap, timestampMs: Long) {
        val mpImage = BitmapImageBuilder(bitmap).build()
        handLandmarker.detectAsync(mpImage, timestampMs)
    }
    
    fun close() {
        handLandmarker.close()
    }
}
