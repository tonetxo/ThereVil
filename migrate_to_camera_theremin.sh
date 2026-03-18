#!/bin/bash

# Script para migrar Theremin a control por cámara con MediaPipe
# Incluye visualización de skeleton de la mano

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Migrando a Theremin con Cámara 🎥✋${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Verificar que el proyecto existe
if [ ! -d "$PROJECT_DIR" ]; then
    echo -e "${RED}Error: Proyecto no encontrado en $PROJECT_DIR${NC}"
    exit 1
fi

cd "$PROJECT_DIR" || exit 1

echo -e "${YELLOW}[1/10] Descargando modelo de MediaPipe...${NC}"

# Crear directorio assets si no existe
mkdir -p app/src/main/assets

# Descargar modelo hand_landmarker.task
if [ ! -f "app/src/main/assets/hand_landmarker.task" ]; then
    echo "Descargando hand_landmarker.task (~11 MB)..."
    wget -q --show-progress \
        https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task \
        -O app/src/main/assets/hand_landmarker.task
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Modelo descargado${NC}"
    else
        echo -e "${RED}✗ Error al descargar modelo${NC}"
        exit 1
    fi
else
    echo -e "${GREEN}✓ Modelo ya existe${NC}"
fi

echo ""
echo -e "${YELLOW}[2/10] Actualizando build.gradle.kts...${NC}"

cat > app/build.gradle.kts << 'EOF'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.theremin.app"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.theremin.app"
        minSdk = 26
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        
        externalNativeBuild {
            cmake {
                cppFlags += listOf("-std=c++17", "-fexceptions", "-frtti")
                arguments += listOf("-DANDROID_STL=c++_shared")
            }
        }
        
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
    
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    
    kotlinOptions {
        jvmTarget = "17"
    }
    
    buildFeatures {
        viewBinding = true
    }
    
    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }
}

dependencies {
    // AndroidX Core
    implementation("androidx.core:core-ktx:1.12.0")
    implementation("androidx.appcompat:appcompat:1.6.1")
    implementation("com.google.android.material:material:1.11.0")
    implementation("androidx.constraintlayout:constraintlayout:2.1.4")
    
    // Oboe para audio
    implementation("com.google.oboe:oboe:1.8.0")
    
    // Coroutines
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3")
    
    // Lifecycle
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.7.0")
    implementation("androidx.lifecycle:lifecycle-viewmodel-ktx:2.7.0")
    
    // CameraX
    val cameraxVersion = "1.3.1"
    implementation("androidx.camera:camera-core:$cameraxVersion")
    implementation("androidx.camera:camera-camera2:$cameraxVersion")
    implementation("androidx.camera:camera-lifecycle:$cameraxVersion")
    implementation("androidx.camera:camera-view:$cameraxVersion")
    
    // MediaPipe
    implementation("com.google.mediapipe:tasks-vision:0.10.9")
    
    // Testing
    testImplementation("junit:junit:4.13.2")
    androidTestImplementation("androidx.test.ext:junit:1.1.5")
    androidTestImplementation("androidx.test.espresso:espresso-core:3.5.1")
}
EOF

echo -e "${GREEN}✓ build.gradle.kts actualizado${NC}"

echo ""
echo -e "${YELLOW}[3/10] Actualizando AndroidManifest.xml...${NC}"

cat > app/src/main/AndroidManifest.xml << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

    <!-- Permisos -->
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    
    <!-- Características -->
    <uses-feature android:name="android.hardware.camera" android:required="true" />
    <uses-feature android:name="android.hardware.camera.autofocus" android:required="false" />

    <application
        android:allowBackup="true"
        android:label="@string/app_name"
        android:supportsRtl="true"
        android:theme="@style/Theme.ThereminApp"
        tools:targetApi="31">
        
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:screenOrientation="portrait"
            android:configChanges="orientation|screenSize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

echo -e "${GREEN}✓ AndroidManifest actualizado${NC}"

echo ""
echo -e "${YELLOW}[4/10] Creando estructura de paquetes vision...${NC}"

mkdir -p app/src/main/java/com/theremin/app/vision

echo -e "${GREEN}✓ Estructura creada${NC}"

echo ""
echo -e "${YELLOW}[5/10] Creando HandTracker.kt...${NC}"

cat > app/src/main/java/com/theremin/app/vision/HandTracker.kt << 'EOF'
package com.theremin.app.vision

import android.content.Context
import android.graphics.Bitmap
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult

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
            .setMinHandDetectionConfidence(0.5f)
            .setMinHandPresenceConfidence(0.5f)
            .setMinTrackingConfidence(0.5f)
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
EOF

echo -e "${GREEN}✓ HandTracker creado${NC}"

echo ""
echo -e "${YELLOW}[6/10] Creando HandLandmarkProcessor.kt...${NC}"

cat > app/src/main/java/com/theremin/app/vision/HandLandmarkProcessor.kt << 'EOF'
package com.theremin.app.vision

import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import com.theremin.app.utils.SmoothFilter
import com.theremin.app.utils.mapRange

class HandLandmarkProcessor {
    
    private val frequencyFilter = SmoothFilter(alpha = 0.15f)
    private val volumeFilter = SmoothFilter(alpha = 0.2f)
    
    var onFrequencyChange: ((Float) -> Unit)? = null
    var onVolumeChange: ((Float) -> Unit)? = null
    var onHandInfo: ((String) -> Unit)? = null
    
    fun processLandmarks(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) return
        
        val handLandmarks = result.landmarks()[0]
        
        // Landmark 9 = centro de la palma
        val palmCenter = handLandmarks[9]
        
        // DISTANCIA (coordenada Z) → FRECUENCIA
        // Z negativo indica profundidad (más negativo = más lejos)
        val distance = -palmCenter.z()
        
        val rawFrequency = mapRange(
            value = distance,
            inMin = 0f,
            inMax = 0.3f,
            outMin = 2000f,  // Cerca = agudo
            outMax = 200f    // Lejos = grave
        ).coerceIn(200f, 2000f)
        
        val smoothedFrequency = frequencyFilter.filter(rawFrequency)
        onFrequencyChange?.invoke(smoothedFrequency)
        
        // ALTURA (coordenada Y) → VOLUMEN
        // Y normalizado: 0 = arriba, 1 = abajo
        val height = 1.0f - palmCenter.y()
        
        val rawVolume = mapRange(
            value = height,
            inMin = 0.2f,
            inMax = 0.8f,
            outMin = 0f,
            outMax = 1f
        ).coerceIn(0f, 1f)
        
        val smoothedVolume = volumeFilter.filter(rawVolume)
        onVolumeChange?.invoke(smoothedVolume)
        
        // Info para el usuario
        val distanceDesc = when {
            distance < 0.1f -> "Muy cerca"
            distance < 0.2f -> "Cerca"
            distance < 0.3f -> "Media"
            else -> "Lejos"
        }
        
        onHandInfo?.invoke("$distanceDesc | ${"%.1f".format(smoothedFrequency)}Hz")
    }
    
    fun reset() {
        frequencyFilter.reset()
        volumeFilter.reset()
    }
}
EOF

echo -e "${GREEN}✓ HandLandmarkProcessor creado${NC}"

echo ""
echo -e "${YELLOW}[7/10] Creando CameraManager.kt...${NC}"

cat > app/src/main/java/com/theremin/app/vision/CameraManager.kt << 'EOF'
package com.theremin.app.vision

import android.content.Context
import android.graphics.Bitmap
import androidx.camera.core.*
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class ThereminCameraManager(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val previewView: PreviewView
) {
    
    private var cameraProvider: ProcessCameraProvider? = null
    private val cameraExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    
    var onFrameReady: ((Bitmap, Long) -> Unit)? = null
    
    fun startCamera() {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(context)
        
        cameraProviderFuture.addListener({
            cameraProvider = cameraProviderFuture.get()
            
            val preview = Preview.Builder()
                .build()
                .also {
                    it.setSurfaceProvider(previewView.surfaceProvider)
                }
            
            val imageAnalyzer = ImageAnalysis.Builder()
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build()
                .also {
                    it.setAnalyzer(cameraExecutor) { imageProxy ->
                        processImageProxy(imageProxy)
                    }
                }
            
            val cameraSelector = CameraSelector.DEFAULT_FRONT_CAMERA
            
            try {
                cameraProvider?.unbindAll()
                cameraProvider?.bindToLifecycle(
                    lifecycleOwner,
                    cameraSelector,
                    preview,
                    imageAnalyzer
                )
            } catch (e: Exception) {
                e.printStackTrace()
            }
            
        }, ContextCompat.getMainExecutor(context))
    }
    
    @androidx.annotation.OptIn(androidx.camera.core.ExperimentalGetImage::class)
    private fun processImageProxy(imageProxy: ImageProxy) {
        val mediaImage = imageProxy.image
        if (mediaImage != null) {
            val bitmap = imageProxy.toBitmap()
            val timestampMs = System.currentTimeMillis()
            
            onFrameReady?.invoke(bitmap, timestampMs)
        }
        
        imageProxy.close()
    }
    
    fun stopCamera() {
        cameraProvider?.unbindAll()
        cameraExecutor.shutdown()
    }
}
EOF

echo -e "${GREEN}✓ CameraManager creado${NC}"

echo ""
echo -e "${YELLOW}[8/10] Creando HandSkeletonView.kt (overlay para visualización)...${NC}"

cat > app/src/main/java/com/theremin/app/ui/HandSkeletonView.kt << 'EOF'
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
    
    // Conexiones del skeleton (índices de landmarks)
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
        
        // Dibujar líneas (skeleton)
        for (connection in handConnections) {
            val start = handLandmarks[connection.first]
            val end = handLandmarks[connection.second]
            
            val startX = start.x() * imageWidth
            val startY = start.y() * imageHeight
            val endX = end.x() * imageWidth
            val endY = end.y() * imageHeight
            
            canvas.drawLine(startX, startY, endX, endY, linePaint)
        }
        
        // Dibujar puntos (landmarks)
        for (landmark in handLandmarks) {
            val x = landmark.x() * imageWidth
            val y = landmark.y() * imageHeight
            
            canvas.drawCircle(x, y, 6f, pointPaint)
        }
        
        // Destacar centro de la palma (landmark 9)
        val palmCenter = handLandmarks[9]
        val palmX = palmCenter.x() * imageWidth
        val palmY = palmCenter.y() * imageHeight
        
        canvas.drawCircle(palmX, palmY, 10f, palmCenterPaint)
    }
}
EOF

echo -e "${GREEN}✓ HandSkeletonView creado${NC}"

echo ""
echo -e "${YELLOW}[9/10] Actualizando layout activity_main.xml...${NC}"

cat > app/src/main/res/layout/activity_main.xml << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<androidx.constraintlayout.widget.ConstraintLayout 
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    xmlns:tools="http://schemas.android.com/tools"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#121212"
    tools:context=".MainActivity">

    <!-- Título -->
    <TextView
        android:id="@+id/titleText"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:layout_marginTop="16dp"
        android:text="THEREMIN 🎥✋"
        android:textColor="#00E5FF"
        android:textSize="28sp"
        android:textStyle="bold"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintTop_toTopOf="parent" />

    <!-- Container para cámara y skeleton overlay -->
    <FrameLayout
        android:id="@+id/cameraContainer"
        android:layout_width="0dp"
        android:layout_height="0dp"
        android:layout_marginTop="8dp"
        app:layout_constraintTop_toBottomOf="@id/titleText"
        app:layout_constraintBottom_toTopOf="@id/waveformView"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintHeight_percent="0.45">
        
        <!-- Preview de cámara -->
        <androidx.camera.view.PreviewView
            android:id="@+id/cameraPreview"
            android:layout_width="match_parent"
            android:layout_height="match_parent" />
        
        <!-- Overlay para dibujar skeleton -->
        <com.theremin.app.ui.HandSkeletonView
            android:id="@+id/handSkeletonView"
            android:layout_width="match_parent"
            android:layout_height="match_parent" />
            
    </FrameLayout>
    
    <!-- Visualización de onda -->
    <com.theremin.app.ui.WaveformView
        android:id="@+id/waveformView"
        android:layout_width="0dp"
        android:layout_height="120dp"
        android:layout_marginStart="16dp"
        android:layout_marginEnd="16dp"
        android:layout_marginTop="8dp"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintBottom_toTopOf="@id/frequencyIndicator" />

    <!-- Indicador de frecuencia -->
    <com.theremin.app.ui.FrequencyIndicator
        android:id="@+id/frequencyIndicator"
        android:layout_width="0dp"
        android:layout_height="30dp"
        android:layout_marginStart="16dp"
        android:layout_marginTop="8dp"
        android:layout_marginEnd="16dp"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintBottom_toTopOf="@id/infoPanel" />

    <!-- Panel de información -->
    <LinearLayout
        android:id="@+id/infoPanel"
        android:layout_width="0dp"
        android:layout_height="wrap_content"
        android:layout_marginStart="16dp"
        android:layout_marginTop="16dp"
        android:layout_marginEnd="16dp"
        android:orientation="horizontal"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintBottom_toTopOf="@id/statusText">

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:gravity="center"
            android:orientation="vertical">

            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="FRECUENCIA"
                android:textColor="#9E9E9E"
                android:textSize="12sp" />

            <TextView
                android:id="@+id/frequencyText"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginTop="4dp"
                android:text="440.0 Hz"
                android:textColor="#FFFFFF"
                android:textSize="20sp"
                android:textStyle="bold" />
        </LinearLayout>

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:gravity="center"
            android:orientation="vertical">

            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="VOLUMEN"
                android:textColor="#9E9E9E"
                android:textSize="12sp" />

            <TextView
                android:id="@+id/volumeText"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginTop="4dp"
                android:text="50%"
                android:textColor="#FFFFFF"
                android:textSize="20sp"
                android:textStyle="bold" />
        </LinearLayout>
    </LinearLayout>

    <!-- Estado -->
    <TextView
        android:id="@+id/statusText"
        android:layout_width="0dp"
        android:layout_height="wrap_content"
        android:layout_marginStart="24dp"
        android:layout_marginTop="12dp"
        android:layout_marginEnd="24dp"
        android:gravity="center"
        android:text="Pulsa PLAY y muestra tu mano"
        android:textColor="#BDBDBD"
        android:textSize="13sp"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintBottom_toTopOf="@id/controlButtons" />

    <!-- Botones -->
    <LinearLayout
        android:id="@+id/controlButtons"
        android:layout_width="0dp"
        android:layout_height="wrap_content"
        android:layout_marginStart="32dp"
        android:layout_marginEnd="32dp"
        android:layout_marginBottom="32dp"
        android:orientation="horizontal"
        android:gravity="center"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent">

        <Button
            android:id="@+id/playButton"
            android:layout_width="0dp"
            android:layout_height="56dp"
            android:layout_weight="1"
            android:layout_marginEnd="8dp"
            android:backgroundTint="#4CAF50"
            android:text="PLAY"
            android:textColor="#FFFFFF"
            android:textSize="16sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/stopButton"
            android:layout_width="0dp"
            android:layout_height="56dp"
            android:layout_weight="1"
            android:layout_marginStart="8dp"
            android:backgroundTint="#F44336"
            android:enabled="false"
            android:text="STOP"
            android:textColor="#FFFFFF"
            android:textSize="16sp"
            android:textStyle="bold" />
    </LinearLayout>

</androidx.constraintlayout.widget.ConstraintLayout>
EOF

echo -e "${GREEN}✓ Layout actualizado${NC}"

echo ""
echo -e "${YELLOW}[10/10] Actualizando MainActivity.kt...${NC}"

cat > "app/src/main/java/com/theremin/app/MainActivity.kt" << 'EOF'
package com.theremin.app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import android.widget.Button
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.camera.view.PreviewView
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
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
                    audioEngine.setVolume(0f)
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
        }
        
        cameraManager = ThereminCameraManager(this, this, previewView).apply {
            onFrameReady = { bitmap, timestamp ->
                handTracker.processFrame(bitmap, timestamp)
            }
        }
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
    
    override fun onPause() {
        super.onPause()
        if (isPlaying) {
            stopTheremin()
        }
    }
    
    override fun onDestroy() {
        super.onDestroy()
        handTracker.close()
        audioEngine.stop()
        cameraManager.stopCamera()
    }
}
EOF

echo -e "${GREEN}✓ MainActivity actualizado${NC}"

echo ""
echo -e "${YELLOW}Limpiando cache de build...${NC}"
rm -rf app/.cxx
rm -rf app/build

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Migración Completada${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${BLUE}Próximos pasos:${NC}"
echo ""
echo "1. Abre Android Studio"
echo "2. File → Sync Project with Gradle Files"
echo "3. Espera a que descargue dependencias (MediaPipe, CameraX)"
echo "4. Build → Rebuild Project"
echo "5. Conecta tu dispositivo Android"
echo "6. Run → Run 'app'"
echo ""
echo -e "${YELLOW}Cómo usar:${NC}"
echo ""
echo "  • Pulsa PLAY"
echo "  • Pon tu mano frente a la cámara frontal"
echo "  • ACERCA/ALEJA la mano → Cambia TONO (agudo/grave)"
echo "  • SUBE/BAJA la mano → Cambia VOLUMEN"
echo "  • Verás el skeleton de tu mano en cyan"
echo "  • El punto magenta es el centro de la palma (control principal)"
echo ""
echo -e "${GREEN}¡Disfruta tu Theremin visual! 🎥✋🎵${NC}"
echo ""
