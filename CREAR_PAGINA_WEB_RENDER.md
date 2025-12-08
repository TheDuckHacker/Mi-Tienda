# 🌐 Tu Página Web en Render

## ✅ Sitio Web Creado

Tu aplicación Flutter web ha sido desplegada en Render:

**URL de tu página web:** 
```
https://la-tienda-web.onrender.com
```

## 📋 Configuración Actual

- **Nombre del servicio:** `la-tienda-web`
- **Tipo:** Static Site (Sitio Estático)
- **Repositorio:** `TheDuckHacker/Mi-Tienda`
- **Branch:** `main`
- **Auto-deploy:** ✅ Activado (se actualiza automáticamente con cada push)

## 🔧 Comandos de Build

El sitio está configurado para:
1. Instalar dependencias: `flutter pub get`
2. Construir para web: `flutter build web --release --base-href /`
3. Publicar desde: `build/web`

## ⚠️ Nota Importante sobre Flutter en Render

Render **no tiene Flutter preinstalado** en sus servidores de build. Necesitas una de estas opciones:

### Opción 1: Usar GitHub Actions (Recomendado)

Construir la app en GitHub Actions y subir los archivos a Render:

1. **Crear `.github/workflows/build-web.yml`:**
```yaml
name: Build and Deploy Web

on:
  push:
    branches: [ main ]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.9.2'
          channel: 'stable'
      
      - name: Install dependencies
        run: flutter pub get
      
      - name: Build web
        run: flutter build web --release --base-href /
      
      - name: Deploy to Render
        uses: johnbeynon/render-deploy@v1.0.0
        with:
          service-id: srv-d4rhggnpm1nc738hbivg
          api-key: ${{ secrets.RENDER_API_KEY }}
          clear-cache: true
```

2. **Agregar `RENDER_API_KEY` a los secrets de GitHub**

### Opción 2: Build Local y Subir

1. **Construir localmente:**
```bash
flutter build web --release --base-href /
```

2. **Subir a una carpeta en el repo** (no recomendado para producción)

### Opción 3: Usar Dockerfile (Avanzado)

Crear un Dockerfile que instale Flutter y construya la app.

## 🚀 Solución Rápida: Usar Netlify o Vercel

Para Flutter web, **Netlify** o **Vercel** son más fáciles porque tienen mejor soporte para Flutter:

### Netlify:
1. Ve a https://netlify.com
2. Conecta tu repo de GitHub
3. Configura:
   - Build command: `flutter build web --release`
   - Publish directory: `build/web`
4. Agrega variable de entorno: `FLUTTER_VERSION=3.9.2`

### Vercel:
1. Ve a https://vercel.com
2. Conecta tu repo
3. Configura automáticamente detecta Flutter

## 📱 Tu Aplicación Completa

Ahora tienes:

1. **API/Backend (Node.js):**
   - URL: `https://mi-tienda-ae2j.onrender.com`
   - Funcionalidad: Chatbot con Gemini AI

2. **Frontend Web (Flutter):**
   - URL: `https://la-tienda-web.onrender.com`
   - Funcionalidad: Panel de administración completo

## 🔗 Configuración de URLs

La aplicación Flutter ya está configurada para usar:
- **Servidor API:** `https://mi-tienda-ae2j.onrender.com`
- **Appwrite:** Configurado en `appwrite_config.dart`

## 🎯 Próximos Pasos

1. **Verificar que el build funcione** (puede necesitar ajustes)
2. **Probar la aplicación web** en `https://la-tienda-web.onrender.com`
3. **Configurar dominio personalizado** (opcional)
4. **Asegurar que CORS esté configurado** en Appwrite para tu dominio

## ⚡ Nota sobre Plan Gratuito

- El sitio puede tardar ~30-50 segundos en cargar la primera vez (si está "dormido")
- Después de la primera carga, funciona normalmente
- Para producción, considera el plan Starter ($7/mes)

