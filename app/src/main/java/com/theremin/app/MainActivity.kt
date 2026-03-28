package com.theremin.app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import android.widget.Button
import android.widget.TextView
import androidx.appcompat.widget.SwitchCompat
import androidx.appcompat.app.AppCompatActivity
import androidx.camera.view.PreviewView
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.android.material.slider.Slider
import com.theremin.app.config.ThereminConfig
import com.theremin.app.ui.FrequencyIndicator
import com.theremin.app.ui.HandSkeletonView
import com.theremin.app.ui.WaveformView
import com.theremin.app.vision.HandLandmarkProcessor
import com.theremin.app.vision.HandTracker
import com.theremin.app.vision.ThereminCameraManager

class MainActivity : AppCompatActivity() {
    
    private lateinit var audioEngine: AudioEngine
    private lateinit var handTracker: HandTracker
    private lateinit var landmarkProcessor: HandLandmarkProcessor
    private lateinit var cameraManager: ThereminCameraManager
    
    private lateinit var previewView: PreviewView
    private lateinit var handSkeletonView: HandSkeletonView
    private lateinit var waveformView: WaveformView
    private lateinit var frequencyIndicator: FrequencyIndicator
    private lateinit var frequencyText: TextView
    private lateinit var volumeText: TextView
    private lateinit var statusText: TextView
    private lateinit var playButton: Button
    private lateinit var stopButton: Button
    private lateinit var invertSwitch: SwitchCompat
    private lateinit var tesituraSlider: Slider
    private lateinit var tesituraValueText: TextView
    private lateinit var rangeText: TextView
    
    private var isPlaying = false
    
    companion object {
        private const val PERMISSIONS_REQUEST_CODE = 100
        private val REQUIRED_PERMISSIONS = arrayOf(
            Manifest.permission.CAMERA,
            Manifest.permission.RECORD_AUDIO
        )
    }
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        
        initializeViews()
        
        if (allPermissionsGranted()) {
            initializeComponents()
        } else {
            requestPermissions()
        }
        
        setupButtons()
    }
    
    private fun initializeViews() {
        previewView = findViewById(R.id.cameraPreview)
        handSkeletonView = findViewById(R.id.handSkeletonView)
        waveformView = findViewById(R.id.waveformView)
        frequencyIndicator = findViewById(R.id.frequencyIndicator)
        frequencyText = findViewById(R.id.frequencyText)
        volumeText = findViewById(R.id.volumeText)
        statusText = findViewById(R.id.statusText)
        playButton = findViewById(R.id.playButton)
        stopButton = findViewById(R.id.stopButton)
        invertSwitch = findViewById(R.id.invertSwitch)
        tesituraSlider = findViewById(R.id.tesituraSlider)
        tesituraValueText = findViewById(R.id.tesituraValueText)
        rangeText = findViewById(R.id.rangeText)
        
        updateButtonStates()
    }
    
    private fun initializeComponents() {
        audioEngine = AudioEngine()
        
        handTracker = HandTracker(this).apply {
            onHandDetected = { result ->
                runOnUiThread {
                    handSkeletonView.updateHand(result)
                }
                landmarkProcessor.processLandmarks(result)
            }
            
            onNoHandDetected = {
                runOnUiThread {
                    handSkeletonView.updateHand(null)
                }
            }
        }
        
        landmarkProcessor = HandLandmarkProcessor().apply {
            onFrequencyChange = { freq ->
                audioEngine.setFrequency(freq)
                runOnUiThread {
                    waveformView.setFrequency(freq)
                    frequencyIndicator.setFrequency(freq)
                    frequencyText.text = "%.1f Hz".format(freq)
                }
            }
            
            onVolumeChange = { vol ->
                audioEngine.setVolume(vol)
                runOnUiThread {
                    waveformView.setVolume(vol)
                    volumeText.text = "%.0f%%".format(vol * 100)
                }
            }
            
            onHandInfo = { info ->
                runOnUiThread {
                    statusText.text = info
                }
            }

            onFingerStatesChange = { states ->
                audioEngine.setFingerStates(states)
                runOnUiThread {
                    val fingersEmoji = states.getActiveFingers()
                    val currentFreq = frequencyText.text
                    statusText.text = "$fingersEmoji | $currentFreq"
                }
            }
        }
        
        cameraManager = ThereminCameraManager(this, this, previewView).apply {
            onFrameReady = { bitmap, timestamp ->
                handTracker.processFrame(bitmap, timestamp)
            }
        }
        
        updateTesituraDisplay(ThereminConfig.DEFAULT_TESITURA)
    }
    
    private fun setupButtons() {
        playButton.setOnClickListener {
            if (!isPlaying) {
                startTheremin()
            }
        }
        
        stopButton.setOnClickListener {
            if (isPlaying) {
                stopTheremin()
            }
        }
        
        invertSwitch.setOnCheckedChangeListener { _, isChecked ->
            landmarkProcessor.isFrequencyInverted = isChecked
            val mode = if (isChecked) "cerca = agudo" else "lejos = aguda"
            statusText.text = "Modo: $mode"
        }
        
        tesituraSlider.addOnChangeListener { _, value, fromUser ->
            if (fromUser) {
                updateTesituraDisplay(value)
                landmarkProcessor.setTesitura(value)
            }
        }
    }
    
    private fun updateTesituraDisplay(tesitura: Float) {
        tesituraValueText.text = "%.1f octavas".format(tesitura)
        
        val minFreq = ThereminConfig.BASE_FREQUENCY
        val maxFreq = ThereminConfig.getMaxFrequencyForTesitura(tesitura)
        rangeText.text = "${minFreq.toInt()}-${maxFreq.toInt()} Hz"
    }
    
    private fun startTheremin() {
        if (!allPermissionsGranted()) {
            requestPermissions()
            return
        }
        
        try {
            if (audioEngine.start()) {
                cameraManager.startCamera()
                isPlaying = true
                updateButtonStates()
                statusText.text = "✋ Mueve tu mano: cerca/lejos = tono, arriba/abajo = volumen"
            } else {
                statusText.text = "Error al iniciar motor de audio"
            }
        } catch (e: Exception) {
            statusText.text = "Error: ${e.message}"
            e.printStackTrace()
        }
    }
    
    private fun stopTheremin() {
        cameraManager.stopCamera()
        audioEngine.stop()
        handSkeletonView.updateHand(null)
        landmarkProcessor.reset()
        isPlaying = false
        updateButtonStates()
        statusText.text = "Detenido"
    }
    
    private fun updateButtonStates() {
        playButton.isEnabled = !isPlaying
        stopButton.isEnabled = isPlaying
    }
    
    private fun allPermissionsGranted() = REQUIRED_PERMISSIONS.all {
        ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED
    }
    
    private fun requestPermissions() {
        ActivityCompat.requestPermissions(
            this,
            REQUIRED_PERMISSIONS,
            PERMISSIONS_REQUEST_CODE
        )
    }
    
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        
        if (requestCode == PERMISSIONS_REQUEST_CODE) {
            if (allPermissionsGranted()) {
                initializeComponents()
                statusText.text = "Permisos concedidos - Pulsa PLAY"
            } else {
                statusText.text = "Permisos necesarios: Cámara y Audio"
            }
        }
    }
    
    override fun onResume() {
        super.onResume()
        if (isPlaying && ::audioEngine.isInitialized && audioEngine.isActive()) {
            audioEngine.start()
        }
    }
    
    override fun onPause() {
        super.onPause()
        if (isPlaying && ::audioEngine.isInitialized) {
            audioEngine.stop()
        }
        if (::cameraManager.isInitialized) {
            cameraManager.stopCamera()
        }
    }
    
    override fun onDestroy() {
        super.onDestroy()
        try {
            if (::audioEngine.isInitialized) audioEngine.stop()
            if (::handTracker.isInitialized) handTracker.close()
            if (::cameraManager.isInitialized) cameraManager.stopCamera()
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "Error during cleanup", e)
        }
    }
}
