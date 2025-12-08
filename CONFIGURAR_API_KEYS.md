# 🔑 Configuración de API Keys

## 📋 Resumen

Este proyecto usa API keys en dos lugares:

1. **Servidor Node.js (Render)**: ✅ Ya configurado correctamente con variables de entorno
2. **Aplicación Flutter**: Usa API key para servicios directos de Gemini

## 🖥️ Servidor Node.js (Render)

### ✅ Configuración Correcta

El servidor ya está configurado para usar variables de entorno:

```javascript
// server/index.js
const GEMINI_API_KEY = process.env.GEMINI_API_KEY;
```

### 🔧 Configurar en Render

1. Ve a tu servicio en Render Dashboard
2. **Settings** → **Environment Variables**
3. Agrega:
   ```
   GEMINI_API_KEY=tu_api_key_de_gemini_aqui
   ```
4. Reinicia el servicio

**✅ El servidor NO tiene la API key en el código - está seguro**

## 📱 Aplicación Flutter

### Desarrollo Local

La aplicación Flutter tiene la API key para desarrollo local. Para producción:

**Opción 1: Compilar con variable de entorno (Recomendado)**

```bash
flutter run --dart-define=GEMINI_API_KEY=tu_api_key_aqui
```

**Opción 2: Usar el valor por defecto (Solo desarrollo)**

El código tiene un valor por defecto para desarrollo local, pero **NO debe usarse en producción**.

### Producción (Web/Móvil)

Para producción, compila con la variable de entorno:

```bash
# Web
flutter build web --release --dart-define=GEMINI_API_KEY=tu_api_key

# Android
flutter build apk --release --dart-define=GEMINI_API_KEY=tu_api_key

# iOS
flutter build ios --release --dart-define=GEMINI_API_KEY=tu_api_key
```

## 🔒 Seguridad

### ✅ Lo que está bien:

- Servidor Node.js usa `process.env.GEMINI_API_KEY` ✅
- La API key NO está hardcodeada en el servidor ✅
- Variables de entorno configuradas en Render ✅

### ⚠️ Consideraciones:

- La API key en Flutter es para desarrollo local
- En producción, usa `--dart-define` para compilar
- El valor por defecto en el código es solo para desarrollo

## 🎯 Servicios que Usan Gemini

### En el Servidor (Node.js):
- ✅ Chatbot principal (`/api/chatbot`)
- ✅ Usa variables de entorno correctamente

### En Flutter:
- `GeminiService` - Consulta de precios
- `RecetasService` - Generación de recetas
- `ImageDetectionService` - Detección de imágenes

**Nota:** Estos servicios de Flutter llaman directamente a Gemini. En el futuro, podrían redirigirse al servidor Node.js para mayor seguridad.

## 📝 Checklist

- [x] Servidor Node.js configurado con variables de entorno
- [x] API key configurada en Render
- [ ] API key configurada para compilación de Flutter (producción)
- [x] Repositorio privado en GitHub
- [x] Archivos sensibles en .gitignore

## 🚀 Para Desplegar

1. **Servidor Node.js en Render:**
   - Configura `GEMINI_API_KEY` en variables de entorno
   - ✅ Listo

2. **Aplicación Flutter:**
   - Para desarrollo: Funciona con el valor por defecto
   - Para producción: Compila con `--dart-define=GEMINI_API_KEY=...`

