#!/bin/bash
# Script para construir la aplicación Flutter para web

echo "📦 Instalando dependencias de Flutter..."
flutter pub get

echo "🔨 Construyendo aplicación Flutter para web..."
flutter build web --release --base-href /

echo "✅ Build completado en build/web/"

