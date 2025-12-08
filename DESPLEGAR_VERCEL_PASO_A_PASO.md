# 🚀 Desplegar en Vercel - Guía Paso a Paso

## ✅ Configuración Lista

He preparado todo para que despliegues en Vercel. Solo sigue estos pasos:

## 📋 Pasos para Desplegar

### 1. Ve a Vercel
Abre tu navegador y ve a: **https://vercel.com**

### 2. Inicia Sesión
- Click en **"Sign Up"** o **"Log In"**
- Selecciona **"Continue with GitHub"**
- Autoriza a Vercel para acceder a tus repositorios

### 3. Crear Nuevo Proyecto
- Click en **"Add New..."** o **"New Project"**
- Verás una lista de tus repositorios de GitHub

### 4. Importar Tu Repositorio
- Busca y selecciona: **`TheDuckHacker/Mi-Tienda`**
- Click en **"Import"**

### 5. Configurar el Proyecto

Vercel detectará automáticamente la configuración del archivo `vercel.json`, pero verifica que esté así:

**Configuración del Proyecto:**
- **Framework Preset:** `Other` o `None`
- **Root Directory:** (dejar vacío o `./`)
- **Build Command:** `flutter build web --release --base-href /`
- **Output Directory:** `build/web`
- **Install Command:** `flutter pub get` (opcional, Vercel lo detecta)

**Variables de Entorno (si las necesitas):**
- Por ahora no necesitas agregar variables de entorno
- La app usa Appwrite que ya está configurado

### 6. Desplegar
- Click en **"Deploy"**
- Espera 3-5 minutos mientras Vercel:
  - Instala Flutter
  - Ejecuta `flutter pub get`
  - Ejecuta `flutter build web --release --base-href /`
  - Despliega los archivos

### 7. ¡Listo!
Una vez completado, verás:
- ✅ **URL de producción:** `https://mi-tienda-XXXXX.vercel.app`
- ✅ Tu página web estará funcionando

## 🎯 Después del Despliegue

### Acceder a tu Página Web
1. Abre la URL que Vercel te dio
2. Verás la pantalla de **Login**
3. Inicia sesión con tu cuenta de administrador
4. Serás redirigido al **Panel de Administración**

### Configurar Dominio Personalizado (Opcional)
1. En el dashboard de Vercel, ve a tu proyecto
2. Click en **"Settings"** > **"Domains"**
3. Agrega tu dominio personalizado (ej: `admin.mitienda.com`)

## 🔧 Configuración Automática

He creado el archivo `vercel.json` con la configuración correcta:
- ✅ Build command configurado
- ✅ Output directory configurado
- ✅ Rewrites para SPA (Single Page Application)
- ✅ Todo listo para Flutter Web

## ⚠️ Notas Importantes

### Flutter en Vercel
- Vercel **SÍ soporta Flutter** automáticamente
- Detecta el proyecto Flutter y configura todo
- El build puede tardar 3-5 minutos la primera vez

### Variables de Entorno
Si necesitas agregar variables de entorno más adelante:
1. Ve a **Settings** > **Environment Variables**
2. Agrega las variables necesarias
3. Vercel reconstruirá automáticamente

### Actualizaciones Automáticas
- Cada vez que hagas `git push` a `main`, Vercel desplegará automáticamente
- Puedes ver el progreso en el dashboard de Vercel

## 🐛 Solución de Problemas

### Error: "Flutter not found"
- Vercel debería instalar Flutter automáticamente
- Si falla, verifica que el `vercel.json` esté en la raíz del proyecto

### Error: "Build failed"
- Revisa los logs en Vercel
- Verifica que todas las dependencias estén en `pubspec.yaml`
- Asegúrate de que el comando de build sea correcto

### La página no carga
- Verifica que el `Output Directory` sea `build/web`
- Revisa que el `vercel.json` tenga los rewrites correctos

## 📱 Tu Stack Completo

Después del despliegue tendrás:

1. **Backend/API (Render):**
   - URL: `https://mi-tienda-ae2j.onrender.com`
   - Chatbot con Gemini AI

2. **Frontend Web (Vercel):**
   - URL: `https://mi-tienda-XXXXX.vercel.app`
   - Panel de administración completo

## 🎉 ¡Listo para Desplegar!

Todo está configurado. Solo sigue los pasos arriba y en 5 minutos tendrás tu página web funcionando.

---

**¿Necesitas ayuda durante el despliegue?** Revisa los logs en Vercel o consulta la documentación.

