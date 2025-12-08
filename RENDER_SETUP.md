# 🚀 Guía Completa de Despliegue en Render

Esta guía te ayudará a desplegar tanto el servidor Node.js como la aplicación web Flutter en Render.

## 📋 Índice

1. [Preparar el Repositorio](#1-preparar-el-repositorio)
2. [Desplegar Servidor Node.js](#2-desplegar-servidor-nodejs)
3. [Desplegar Aplicación Web Flutter](#3-desplegar-aplicación-web-flutter)
4. [Configurar Appwrite](#4-configurar-appwrite)
5. [Hacer Repositorio Privado](#5-hacer-repositorio-privado)

---

## 1. Preparar el Repositorio

### Subir a GitHub

```bash
# Si no tienes git inicializado
git init

# Agregar todos los archivos
git add .

# Commit inicial
git commit -m "Initial commit: La Tienda El Jichi"

# Crear repositorio en GitHub (ve a github.com y crea uno nuevo)
# Luego conecta:
git remote add origin https://github.com/TU_USUARIO/la_tienda_el_jichi.git
git branch -M main
git push -u origin main
```

### Verificar .gitignore

Asegúrate de que `.gitignore` incluya:
- `.env` (archivos de variables de entorno)
- `node_modules/`
- `build/`
- Archivos sensibles

---

## 2. Desplegar Servidor Node.js

### Paso 1: Crear Web Service

1. Ve a [Render Dashboard](https://dashboard.render.com)
2. Click en **"New +"** → **"Web Service"**
3. Conecta tu cuenta de GitHub si no lo has hecho
4. Selecciona el repositorio `la_tienda_el_jichi`

### Paso 2: Configuración del Servicio

**Información básica:**
- **Name:** `la-tienda-server` (o el nombre que prefieras)
- **Region:** Elige la región más cercana a tus usuarios
- **Branch:** `main` (o la rama que uses)

**Configuración de build:**
- **Root Directory:** `server` (importante!)
- **Environment:** `Node`
- **Build Command:** `npm install` (o deja vacío, Render lo detectará)
- **Start Command:** `npm start`

**Plan:**
- **Free:** Para empezar (puede "dormir" después de inactividad)
- **Starter ($7/mes):** Siempre activo, mejor para producción

### Paso 3: Variables de Entorno

En la sección **"Environment Variables"**, agrega:

```
GEMINI_API_KEY=tu_api_key_de_gemini_aqui
PORT=3000
NODE_ENV=production
```

**⚠️ IMPORTANTE:** 
- Obtén tu API key de Gemini en: https://makersuite.google.com/app/apikey
- No compartas esta clave públicamente

### Paso 4: Desplegar

1. Click en **"Create Web Service"**
2. Render comenzará a construir automáticamente
3. Espera a que termine (puede tomar 2-5 minutos)
4. Una vez completado, verás una URL como: `https://la-tienda-server.onrender.com`

### Paso 5: Verificar el Servidor

Prueba el endpoint de salud:
```
https://la-tienda-server.onrender.com/health
```

Deberías ver:
```json
{
  "status": "ok",
  "message": "Servidor funcionando correctamente"
}
```

### Paso 6: Actualizar Configuración Flutter

Actualiza `lib/config/server_config.dart`:

```dart
class ServerConfig {
  static const String baseUrl = 'https://la-tienda-server.onrender.com';
  static const String chatbotUrl = '$baseUrl/api/chatbot';
}
```

---

## 3. Desplegar Aplicación Web Flutter

### Opción A: Static Site (Más Simple)

Render no soporta directamente Flutter, pero puedes usar GitHub Actions:

1. **Crear GitHub Action** (`.github/workflows/deploy-web.yml`):

```yaml
name: Build and Deploy Flutter Web

on:
  push:
    branches: [ main ]
    paths:
      - 'lib/**'
      - 'web/**'
      - 'pubspec.yaml'

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.9.2'
          channel: 'stable'
      
      - run: flutter pub get
      - run: flutter build web --release
      
      - name: Deploy to Render
        uses: johnbeynon/render-deploy@v1.0.0
        with:
          service-id: ${{ secrets.RENDER_SERVICE_ID }}
          api-key: ${{ secrets.RENDER_API_KEY }}
          clear-cache: true
```

2. **O usar Netlify/Vercel** para la web (más fácil para Flutter)

### Opción B: Usar Netlify para Web (Recomendado)

1. Ve a [Netlify](https://netlify.com)
2. Conecta tu repositorio de GitHub
3. Configuración:
   - **Build command:** `flutter build web --release`
   - **Publish directory:** `build/web`
   - **Base directory:** `.`

4. Agrega variable de entorno en Netlify:
   - `FLUTTER_BUILD_MODE=release`

### Opción C: Usar Vercel para Web

1. Ve a [Vercel](https://vercel.com)
2. Conecta tu repositorio
3. Configuración:
   - **Framework Preset:** Other
   - **Build Command:** `flutter build web --release`
   - **Output Directory:** `build/web`

---

## 4. Configurar Appwrite

### Paso 1: Agregar Plataforma Web

1. Ve a [Appwrite Console](https://cloud.appwrite.io)
2. Selecciona tu proyecto
3. Ve a **Settings** → **Platforms**
4. Click en **"Add Platform"** → **"Web App"**
5. Configura:
   - **Name:** `La Tienda Web`
   - **Hostname:** Tu dominio de Render/Netlify (ej: `la-tienda-web.onrender.com`)
   - O usa `localhost` para desarrollo

### Paso 2: Configurar CORS

1. En Appwrite Console, ve a **Settings** → **Webhooks**
2. En la sección CORS, agrega tu dominio:
   - `https://la-tienda-web.onrender.com`
   - `https://la-tienda-web.netlify.app` (si usas Netlify)

### Paso 3: Verificar Permisos

Asegúrate de que las colecciones tengan permisos para web:
- **Read:** `users` (usuarios autenticados)
- **Write:** `users` (usuarios autenticados)
- **Admin:** `role:admin` (para todas las operaciones)

---

## 5. Hacer Repositorio Privado

### En GitHub

1. Ve a tu repositorio en GitHub
2. Click en **Settings** (en la parte superior)
3. Scroll hasta la sección **"Danger Zone"**
4. Click en **"Change repository visibility"**
5. Selecciona **"Make private"**
6. Escribe el nombre del repositorio para confirmar
7. Click en **"I understand, change repository visibility"**

### Verificar Conexión en Render

Después de hacer el repo privado:

1. Ve a Render Dashboard
2. Selecciona tu servicio
3. Ve a **Settings** → **Repository**
4. Verifica que la conexión siga activa
5. Si hay problemas, reconecta el repositorio

---

## 🔧 Configuración Adicional

### Variables de Entorno en Render

Para el servidor Node.js, asegúrate de tener:

```
GEMINI_API_KEY=tu_api_key
PORT=3000
NODE_ENV=production
```

### Health Check

El servidor tiene un endpoint de salud en `/health` que Render usa para verificar que está funcionando.

### Logs

Puedes ver los logs en tiempo real en Render Dashboard:
1. Selecciona tu servicio
2. Click en **"Logs"**
3. Verás todos los logs del servidor

---

## 🧪 Probar el Despliegue

### Servidor Node.js

```bash
# Probar endpoint de salud
curl https://la-tienda-server.onrender.com/health

# Probar chatbot (desde la app)
# Debería funcionar automáticamente
```

### Aplicación Web

1. Abre la URL de tu aplicación web
2. Inicia sesión con credenciales de administrador
3. Verifica que puedas:
   - Ver productos
   - Agregar productos
   - Ver estadísticas
   - Gestionar pedidos

---

## 🐛 Solución de Problemas

### Servidor no inicia

- Verifica que `package.json` tenga el script `start`
- Revisa los logs en Render
- Verifica las variables de entorno

### CORS Error

- Configura CORS en Appwrite
- Agrega tu dominio en la lista de permitidos

### Build falla

- Verifica que todas las dependencias estén en `package.json`
- Revisa los logs de build en Render
- Asegúrate de que el Root Directory sea `server`

### Web no carga

- Verifica que el build de Flutter se haya completado
- Revisa la consola del navegador
- Verifica la configuración de Appwrite

---

## 📝 Checklist Final

- [ ] Repositorio subido a GitHub
- [ ] Servidor Node.js desplegado en Render
- [ ] Variables de entorno configuradas
- [ ] Aplicación web desplegada (Netlify/Vercel)
- [ ] Appwrite configurado para web
- [ ] CORS configurado
- [ ] Repositorio hecho privado
- [ ] Todo funcionando correctamente

---

**¡Listo! Tu aplicación está desplegada y funcionando.** 🎉

