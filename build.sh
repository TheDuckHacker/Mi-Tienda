#!/bin/bash
set -e

echo "📦 Instalando Flutter..."
# Descargar Flutter usando git (más confiable)
if [ ! -d "flutter" ]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git
fi

# Agregar Flutter al PATH
export PATH="$PWD/flutter/bin:$PATH"

# Verificar instalación
flutter --version

echo "📦 Instalando dependencias..."
flutter pub get

echo "🔨 Construyendo aplicación web..."
flutter build web --release --base-href /

echo "✅ Build completado!"
