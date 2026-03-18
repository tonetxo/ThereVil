#!/bin/bash

# Cambiar a cámara trasera

PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"

echo "Cambiando a cámara trasera..."

# Editar CameraManager.kt - cambiar DEFAULT_FRONT_CAMERA por DEFAULT_BACK_CAMERA
sed -i 's/CameraSelector.DEFAULT_FRONT_CAMERA/CameraSelector.DEFAULT_BACK_CAMERA/g' \
    "$PROJECT_DIR/app/src/main/java/com/theremin/app/vision/CameraManager.kt"

echo "✓ Cambiado a cámara trasera"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
