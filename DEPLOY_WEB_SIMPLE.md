# 🚀 Desplegar Página Web - Guía Simple

## ✅ Tu Página Web

**URL:** `https://la-tienda-web.onrender.com`

## ⚠️ Problema con Render

Render no tiene Flutter preinstalado, así que el build automático fallará. Tienes 3 opciones:

---

## 📦 Opción 1: Netlify (MÁS FÁCIL - Recomendado)

Netlify tiene mejor soporte para Flutter y es más simple:

### Pasos:

1. **Ve a:** https://app.netlify.com
2. **Inicia sesión** con GitHub
3. **Click en "Add new site" > "Import an existing project"**
4. **Selecciona tu repositorio:** `TheDuckHacker/Mi-Tienda`
5. **Configura el build:**
   - **Build command:** `flutter build web --release --base-href /`
   - **Publish directory:** `build/web`
   - **Base directory:** (dejar vacío)
6. **Agrega variables de entorno** (si necesitas):
   - `FLUTTER_VERSION=3.9.2`
7. **Click en "Deploy site"**

✅ **Listo!** Tu sitio estará en `https://tu-sitio.netlify.app`

---

## 🔄 Opción 2: GitHub Actions + Render

Si quieres seguir usando Render, necesitas configurar GitHub Actions:

### Pasos:

1. **Obtén tu API Key de Render:**
   - Ve a: https://dashboard.render.com/account/api-keys
   - Crea una nueva API key
   - Cópiala

2. **Agrega el secret a GitHub:**
   - Ve a tu repo: https://github.com/TheDuckHacker/Mi-Tienda
   - Settings > Secrets and variables > Actions
   - Click "New repository secret"
   - Name: `RENDER_API_KEY`
   - Value: (pega tu API key)
   - Click "Add secret"

3. **El workflow ya está creado** en `.github/workflows/deploy-web.yml`

4. **Haz un push** y se desplegará automáticamente

---

## ⚡ Opción 3: Vercel (También fácil)

Vercel también funciona bien con Flutter:

### Pasos:

1. **Ve a:** https://vercel.com
2. **Inicia sesión** con GitHub
3. **Click en "Add New Project"**
4. **Importa tu repositorio:** `TheDuckHacker/Mi-Tienda`
5. **Configura:**
   - Framework Preset: **Other**
   - Build Command: `flutter build web --release --base-href /`
   - Output Directory: `build/web`
6. **Click "Deploy"**

✅ **Listo!** Tu sitio estará en `https://tu-sitio.vercel.app`

---

## 🎯 Recomendación

**Usa Netlify** porque:
- ✅ Soporte nativo para Flutter
- ✅ Build automático más rápido
- ✅ Configuración más simple
- ✅ Plan gratuito generoso
- ✅ SSL automático

---

## 📱 Tu Stack Completo

1. **Backend/API (Render):**
   - URL: `https://mi-tienda-ae2j.onrender.com`
   - Chatbot con Gemini AI

2. **Frontend Web:**
   - Opción A: Netlify → `https://tu-sitio.netlify.app`
   - Opción B: Render → `https://la-tienda-web.onrender.com` (con GitHub Actions)
   - Opción C: Vercel → `https://tu-sitio.vercel.app`

---

## 🔧 Configuración de la App

La app ya está configurada para usar:
- ✅ Servidor API: `https://mi-tienda-ae2j.onrender.com`
- ✅ Appwrite: Configurado en `appwrite_config.dart`

No necesitas cambiar nada más.

---

## 🚀 Próximos Pasos

1. Elige una opción (recomiendo Netlify)
2. Sigue los pasos
3. Prueba tu sitio web
4. Comparte el enlace con los administradores

---

## ❓ ¿Necesitas ayuda?

Si tienes problemas:
- Verifica que Flutter esté actualizado
- Revisa los logs del build
- Asegúrate de que Appwrite tenga CORS configurado para tu dominio

