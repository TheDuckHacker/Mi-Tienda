#!/bin/bash
set -e

echo "📦 Instalando Flutter..."
# Descargar Flutter
curl -L https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.9.2-stable.tar.xz | tar xJ

# Agregar Flutter al PATH
export PATH="$PWD/flutter/bin:$PATH"

# Verificar instalación
flutter --version

echo "📦 Instalando dependencias..."
flutter pub get

echo "🔨 Construyendo aplicación web..."
flutter build web --release --base-href /

echo "✅ Build completado!"

