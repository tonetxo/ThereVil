#!/bin/bash

# Script automático para añadir switch de inversión de tono

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Detectar ubicación del proyecto
if [ -d "$PWD/app/src/main/java" ]; then
    PROJECT_DIR="$PWD"
elif [ -d "/home/tonetxo/Desenvolvemento/ThereminApp" ]; then
    PROJECT_DIR="/home/tonetxo/Desenvolvemento/ThereminApp"
else
    echo -e "${RED}Error: No encuentro el proyecto ThereminApp${NC}"
    echo "Ejecuta este script desde la raíz del proyecto Android"
    exit 1
fi

echo -e "${YELLOW}Proyecto encontrado en: $PROJECT_DIR${NC}"
echo ""

MAIN_ACTIVITY="$PROJECT_DIR/app/src/main/java/com/theremin/app/MainActivity.kt"
LAYOUT_XML="$PROJECT_DIR/app/src/main/res/layout/activity_main.xml"

# Verificar archivos
if [ ! -f "$MAIN_ACTIVITY" ]; then
    echo -e "${RED}Error: No encuentro MainActivity.kt${NC}"
    exit 1
fi

echo -e "${YELLOW}[1/3] Actualizando MainActivity.kt...${NC}"

# Backup
cp "$MAIN_ACTIVITY" "$MAIN_ACTIVITY.backup"

# 1. Añadir import si no existe
if ! grep -q "import androidx.appcompat.widget.SwitchCompat" "$MAIN_ACTIVITY"; then
    sed -i '/^import android.widget.TextView/a import androidx.appcompat.widget.SwitchCompat' "$MAIN_ACTIVITY"
    echo -e "${GREEN}  ✓ Import añadido${NC}"
fi

# 2. Añadir variable después de stopButton
if ! grep -q "private lateinit var invertSwitch: SwitchCompat" "$MAIN_ACTIVITY"; then
    sed -i '/private lateinit var stopButton: Button/a \    private lateinit var invertSwitch: SwitchCompat' "$MAIN_ACTIVITY"
    echo -e "${GREEN}  ✓ Variable declarada${NC}"
fi

# 3. Añadir findViewById en initializeViews()
if ! grep -q "invertSwitch = findViewById" "$MAIN_ACTIVITY"; then
    sed -i '/stopButton = findViewById(R.id.stopButton)/a \        invertSwitch = findViewById(R.id.invertSwitch)' "$MAIN_ACTIVITY"
    echo -e "${GREEN}  ✓ findViewById añadido${NC}"
fi

# 4. Añadir listener en setupButtons()
if ! grep -q "invertSwitch.setOnCheckedChangeListener" "$MAIN_ACTIVITY"; then
    # Buscar el cierre de setupButtons() y añadir antes
    awk '
    /private fun setupButtons/ { in_setup = 1 }
    in_setup && /^    }$/ && !done {
        print "        "
        print "        invertSwitch.setOnCheckedChangeListener { _, isChecked ->"
        print "            landmarkProcessor.isInverted = isChecked"
        print "            val mode = if (isChecked) \"cerca = agudo\" else \"lejos = agudo\""
        print "            statusText.text = \"Modo: $mode\""
        print "        }"
        done = 1
    }
    { print }
    ' "$MAIN_ACTIVITY" > "$MAIN_ACTIVITY.tmp" && mv "$MAIN_ACTIVITY.tmp" "$MAIN_ACTIVITY"
    echo -e "${GREEN}  ✓ Listener añadido${NC}"
fi

echo ""
echo -e "${YELLOW}[2/3] Creando/Actualizando activity_main.xml...${NC}"

# Si no existe el layout, crear uno básico
if [ ! -f "$LAYOUT_XML" ]; then
    echo -e "${YELLOW}  Creando layout básico...${NC}"
    mkdir -p "$(dirname "$LAYOUT_XML")"
    
    cat > "$LAYOUT_XML" << 'XMLEOF'
<?xml version="1.0" encoding="utf-8"?>
<androidx.constraintlayout.widget.ConstraintLayout
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#000000">

    <!-- Camera Preview -->
    <androidx.camera.view.PreviewView
        android:id="@+id/cameraPreview"
        android:layout_width="0dp"
        android:layout_height="0dp"
        app:layout_constraintTop_toTopOf="parent"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent" />

    <!-- Hand Skeleton Overlay -->
    <com.theremin.app.ui.HandSkeletonView
        android:id="@+id/handSkeletonView"
        android:layout_width="0dp"
        android:layout_height="0dp"
        app:layout_constraintTop_toTopOf="@id/cameraPreview"
        app:layout_constraintBottom_toBottomOf="@id/cameraPreview"
        app:layout_constraintStart_toStartOf="@id/cameraPreview"
        app:layout_constraintEnd_toEndOf="@id/cameraPreview" />

    <!-- UI Controls -->
    <com.theremin.app.ui.WaveformView
        android:id="@+id/waveformView"
        android:layout_width="200dp"
        android:layout_height="100dp"
        app:layout_constraintTop_toTopOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        android:layout_margin="16dp" />

    <com.theremin.app.ui.FrequencyIndicator
        android:id="@+id/frequencyIndicator"
        android:layout_width="200dp"
        android:layout_height="100dp"
        app:layout_constraintTop_toTopOf="parent"
        app:layout_constraintEnd_toEndOf="parent"
        android:layout_margin="16dp" />

    <TextView
        android:id="@+id/frequencyText"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="0 Hz"
        android:textColor="@android:color/white"
        android:textSize="24sp"
        app:layout_constraintTop_toBottomOf="@id/waveformView"
        app:layout_constraintStart_toStartOf="parent"
        android:layout_margin="16dp" />

    <TextView
        android:id="@+id/volumeText"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="0%"
        android:textColor="@android:color/white"
        android:textSize="24sp"
        app:layout_constraintTop_toBottomOf="@id/frequencyIndicator"
        app:layout_constraintEnd_toEndOf="parent"
        android:layout_margin="16dp" />

    <TextView
        android:id="@+id/statusText"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="Pulsa PLAY para empezar"
        android:textColor="@android:color/white"
        android:textSize="16sp"
        app:layout_constraintBottom_toTopOf="@id/playButton"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent"
        android:layout_marginBottom="16dp" />

    <androidx.appcompat.widget.SwitchCompat
        android:id="@+id/invertSwitch"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="Invertir tono"
        android:textColor="@android:color/white"
        android:checked="false"
        app:layout_constraintBottom_toTopOf="@id/statusText"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent"
        android:layout_marginBottom="8dp" />

    <Button
        android:id="@+id/playButton"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="PLAY"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toStartOf="@id/stopButton"
        android:layout_margin="16dp" />

    <Button
        android:id="@+id/stopButton"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="STOP"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintStart_toEndOf="@id/playButton"
        app:layout_constraintEnd_toEndOf="parent"
        android:layout_margin="16dp" />

</androidx.constraintlayout.widget.ConstraintLayout>
XMLEOF
    echo -e "${GREEN}  ✓ Layout creado${NC}"
else
    # Si existe, añadir el Switch si no está
    if ! grep -q "invertSwitch" "$LAYOUT_XML"; then
        cp "$LAYOUT_XML" "$LAYOUT_XML.backup"
        
        # Añadir antes del cierre de ConstraintLayout
        sed -i 's|</androidx.constraintlayout.widget.ConstraintLayout>|    <androidx.appcompat.widget.SwitchCompat\n        android:id="@+id/invertSwitch"\n        android:layout_width="wrap_content"\n        android:layout_height="wrap_content"\n        android:text="Invertir tono"\n        android:textColor="@android:color/white"\n        android:checked="false"\n        app:layout_constraintTop_toBottomOf="@id/volumeText"\n        app:layout_constraintStart_toStartOf="parent"\n        app:layout_constraintEnd_toEndOf="parent"\n        android:layout_marginTop="8dp" />\n\n</androidx.constraintlayout.widget.ConstraintLayout>|' "$LAYOUT_XML"
        
        echo -e "${GREEN}  ✓ Switch añadido al layout existente${NC}"
    else
        echo -e "${GREEN}  ✓ Switch ya existe en layout${NC}"
    fi
fi

echo ""
echo -e "${YELLOW}[3/3] HandLandmarkProcessor ya actualizado por script anterior${NC}"

# Limpiar build
rm -rf "$PROJECT_DIR/app/.cxx"
rm -rf "$PROJECT_DIR/app/build"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ✓ Switch de Inversión Instalado${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Archivos modificados:${NC}"
echo "  ✓ MainActivity.kt"
echo "  ✓ activity_main.xml"
echo "  ✓ HandLandmarkProcessor.kt (ya hecho)"
echo ""
echo -e "${YELLOW}Backups creados:${NC}"
echo "  • MainActivity.kt.backup"
echo "  • activity_main.xml.backup (si existía)"
echo ""
echo -e "${YELLOW}Funcionamiento:${NC}"
echo "  Switch OFF: Lejos = Agudo (↑) - Modo theremin normal"
echo "  Switch ON:  Cerca = Agudo (↓) - Modo invertido"
echo ""
echo "En Android Studio:"
echo "  File → Sync Project with Gradle Files"
echo "  Build → Rebuild Project"
