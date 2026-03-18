#!/bin/bash

# Script para arreglar errores de compilación
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo -e "${YELLOW}Arreglando errores de compilación...${NC}"
echo ""

# 1. Arreglar Oscillator.cpp - añadir #include <algorithm>
echo -e "${YELLOW}[1/2] Arreglando Oscillator.cpp...${NC}"

cat > "$PROJECT_DIR/app/src/main/cpp/Oscillator.cpp" << 'EOF'
#include "Oscillator.h"
#include <algorithm>  // Para std::max y std::min

Oscillator::Oscillator() {}

void Oscillator::setSampleRate(int32_t sampleRate) {
    sampleRate_ = sampleRate;
}

void Oscillator::setFrequency(float frequency) {
    frequency_.store(frequency);
}

void Oscillator::setVolume(float volume) {
    // Clamp entre 0 y 1
    volume_.store(std::max(0.0f, std::min(1.0f, volume)));
}

void Oscillator::render(float* buffer, int32_t numFrames) {
    float freq = frequency_.load();
    float vol = volume_.load();
    double phaseIncrement = (freq * TWO_PI) / sampleRate_;
    
    for (int32_t i = 0; i < numFrames; ++i) {
        // Generar onda sinusoidal
        float sample = static_cast<float>(std::sin(phase_)) * vol;
        buffer[i] = sample;
        
        // Avanzar fase
        phase_ += phaseIncrement;
        
        // Mantener fase en rango [0, 2π]
        if (phase_ >= TWO_PI) {
            phase_ -= TWO_PI;
        }
    }
}
EOF

echo -e "${GREEN}✓ Oscillator.cpp arreglado${NC}"

# 2. Simplificar AndroidManifest - quitar iconos por ahora
echo -e "${YELLOW}[2/2] Simplificando AndroidManifest...${NC}"

cat > "$PROJECT_DIR/app/src/main/AndroidManifest.xml" << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    
    <uses-feature 
        android:name="android.hardware.sensor.proximity" 
        android:required="true" />
    <uses-feature 
        android:name="android.hardware.sensor.accelerometer" 
        android:required="true" />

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

echo -e "${GREEN}✓ AndroidManifest simplificado${NC}"

# 3. Limpiar build
echo ""
echo -e "${YELLOW}[3/3] Limpiando build anterior...${NC}"
cd "$PROJECT_DIR" || exit
rm -rf app/.cxx
rm -rf app/build

echo -e "${GREEN}✓ Build limpiada${NC}"

echo ""
echo -e "${GREEN}==============================${NC}"
echo -e "${GREEN}  ✓ Errores corregidos${NC}"
echo -e "${GREEN}==============================${NC}"
echo ""
echo -e "${YELLOW}Ahora en Android Studio:${NC}"
echo "1. File → Sync Project with Gradle Files"
echo "2. Build → Rebuild Project"
echo ""
