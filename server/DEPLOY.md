# 🚀 Guía de Despliegue del Servidor a la Nube

Esta guía te ayudará a desplegar tu servidor Node.js con Gemini AI a la nube.

## 📋 Opciones de Despliegue

### Opción 1: Vercel (Recomendado - Más Fácil) ⭐

**Ventajas:**
- ✅ Gratis para proyectos personales
- ✅ Despliegue automático desde GitHub
- ✅ SSL automático (HTTPS)
- ✅ Muy fácil de configurar

**Pasos:**

1. **Instalar Vercel CLI:**
   ```bash
   npm install -g vercel
   ```

2. **Iniciar sesión en Vercel:**
   ```bash
   vercel login
   ```

3. **Desplegar desde la carpeta server:**
   ```bash
   cd server
   vercel
   ```

4. **Configurar variables de entorno:**
   - Ve a https://vercel.com/dashboard
   - Selecciona tu proyecto
   - Ve a Settings → Environment Variables
   - Agrega: `GEMINI_API_KEY` con tu API key

5. **Obtener la URL:**
   - Vercel te dará una URL como: `https://tu-proyecto.vercel.app`
   - Copia esta URL

---

### Opción 2: Railway (Muy Fácil) 🚂

**Ventajas:**
- ✅ Gratis con $5 de crédito mensual
- ✅ Despliegue automático desde GitHub
- ✅ SSL automático

**Pasos:**

1. **Crear cuenta en Railway:**
   - Ve a https://railway.app
   - Inicia sesión con GitHub

2. **Crear nuevo proyecto:**
   - Click en "New Project"
   - Selecciona "Deploy from GitHub repo"
   - Selecciona tu repositorio

3. **Configurar:**
   - Root Directory: `server`
   - Build Command: (dejar vacío)
   - Start Command: `npm start`

4. **Configurar variables:**
   - Ve a Variables
   - Agrega: `GEMINI_API_KEY` con tu API key

5. **Obtener la URL:**
   - Railway te dará una URL como: `https://tu-proyecto.up.railway.app`

---

### Opción 3: Render (Gratis) 🎨

**Ventajas:**
- ✅ Plan gratuito disponible
- ✅ SSL automático
- ✅ Despliegue automático

**Pasos:**

1. **Crear cuenta en Render:**
   - Ve a https://render.com
   - Inicia sesión con GitHub

2. **Crear nuevo Web Service:**
   - Click en "New" → "Web Service"
   - Conecta tu repositorio de GitHub
   - Configura:
     - **Name**: mi-tienda-server
     - **Root Directory**: server
     - **Environment**: Node
     - **Build Command**: `npm install`
     - **Start Command**: `npm start`

3. **Configurar variables de entorno:**
   - En la sección "Environment Variables"
   - Agrega: `GEMINI_API_KEY` con tu API key

4. **Obtener la URL:**
   - Render te dará una URL como: `https://mi-tienda-server.onrender.com`

---

## 🔧 Actualizar Flutter para Usar la URL de la Nube

Una vez que tengas tu URL (ejemplo: `https://tu-servidor.vercel.app`):

1. **Edita `lib/config/server_config.dart`:**

```dart
class ServerConfig {
  // URL de tu servidor en la nube
  static const String baseUrl = 'https://tu-servidor.vercel.app';
  
  // O usa esta URL si prefieres detectar automáticamente:
  static String get baseUrl {
    // Para producción, usar siempre la URL de la nube
    const String cloudUrl = 'https://tu-servidor.vercel.app';
    
    // Si estás en modo debug y quieres probar local, descomenta:
    // if (kDebugMode) {
    //   return 'http://localhost:3000';
    // }
    
    return cloudUrl;
  }

  static String get chatbotUrl => '$baseUrl/api/chatbot';
  
  static void printCurrentConfig() {
    if (kDebugMode) {
      print('📡 ServerConfig - baseUrl: $baseUrl');
      print('📡 ServerConfig - chatbotUrl: $chatbotUrl');
    }
  }
}
```

2. **Reemplaza `tu-servidor.vercel.app` con tu URL real**

---

## ✅ Verificar que Funciona

1. **Probar el endpoint de health:**
   ```
   https://tu-servidor.vercel.app/health
   ```
   Deberías ver: `{"status":"ok","message":"Servidor funcionando correctamente"}`

2. **Probar desde Flutter:**
   - Ejecuta la app
   - Ve al chatbot
   - Envía un mensaje
   - Debería funcionar con la URL de la nube

---

## 🔐 Seguridad

**IMPORTANTE:** Nunca subas tu `.env` a GitHub. El archivo `.gitignore` ya está configurado para ignorarlo.

Siempre configura las variables de entorno en la plataforma de despliegue:
- ✅ Vercel: Settings → Environment Variables
- ✅ Railway: Variables tab
- ✅ Render: Environment tab

---

## 🐛 Solución de Problemas

### Error: "GEMINI_API_KEY no configurada"
- Verifica que hayas agregado la variable de entorno en la plataforma
- Reinicia el servicio después de agregar variables

### Error: "Cannot GET /"
- Verifica que la URL sea correcta
- Asegúrate de que el servidor esté desplegado

### Error de CORS
- El servidor ya tiene CORS habilitado con `app.use(cors())`
- Si persiste, verifica que la URL en Flutter sea correcta

---

## 📝 Notas

- **Vercel** es la opción más recomendada por su simplicidad
- Todas las opciones ofrecen HTTPS automático
- El servidor está listo para producción
- Recuerda actualizar la URL en `server_config.dart` después del despliegue

