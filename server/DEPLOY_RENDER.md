# 🚀 Desplegar Servidor en Render

Guía paso a paso para desplegar tu servidor Node.js con Gemini AI en Render.

## 📋 Requisitos Previos

1. ✅ Cuenta en Render (gratis): https://render.com
2. ✅ Tu código en GitHub (o GitLab/Bitbucket)
3. ✅ Tu API Key de Gemini

---

## 🎯 Pasos para Desplegar

### Paso 1: Preparar el Código

Tu código ya está listo. Los archivos necesarios están en la carpeta `server/`:
- ✅ `index.js` - Servidor principal
- ✅ `package.json` - Dependencias
- ✅ `render.yaml` - Configuración de Render (opcional)

### Paso 2: Crear Cuenta en Render

1. Ve a https://render.com
2. Click en **"Get Started for Free"**
3. Inicia sesión con **GitHub** (recomendado) o crea cuenta con email

### Paso 3: Conectar Repositorio

1. En el dashboard de Render, click en **"New +"**
2. Selecciona **"Web Service"**
3. Conecta tu repositorio de GitHub:
   - Si es la primera vez, autoriza Render para acceder a tus repos
   - Selecciona tu repositorio `la_tienda_el_jichi`
   - Click en **"Connect"**

### Paso 4: Configurar el Servicio

Completa la configuración:

**Configuración Básica:**
- **Name**: `mi-tienda-server` (o el nombre que prefieras)
- **Region**: Selecciona la más cercana (ej: `Oregon (US West)`)
- **Branch**: `main` (o la rama que uses)
- **Root Directory**: `server` ⚠️ **IMPORTANTE**: Debe ser `server`
- **Runtime**: `Node`
- **Build Command**: `npm install`
- **Start Command**: `npm start`

**Plan:**
- Selecciona **"Free"** (gratis)

### Paso 5: Configurar Variables de Entorno

1. En la sección **"Environment Variables"**, click en **"Add Environment Variable"**
2. Agrega:
   - **Key**: `GEMINI_API_KEY`
   - **Value**: Tu API key de Gemini (la que tienes en tu `.env` local)
3. Click en **"Save Changes"**

### Paso 6: Desplegar

1. Click en **"Create Web Service"**
2. Render comenzará a desplegar tu servidor
3. Espera 2-5 minutos mientras se construye y despliega
4. Verás los logs en tiempo real

### Paso 7: Obtener la URL

Una vez desplegado, Render te dará una URL como:
```
https://mi-tienda-server.onrender.com
```

⚠️ **IMPORTANTE**: Copia esta URL, la necesitarás para Flutter.

---

## 🔧 Actualizar Flutter

Una vez que tengas tu URL de Render (ejemplo: `https://mi-tienda-server.onrender.com`):

### 1. Edita `lib/config/server_config.dart`:

```dart
class ServerConfig {
  // Reemplaza con tu URL de Render
  static const String _cloudUrl = 'https://mi-tienda-server.onrender.com';

  static String get baseUrl {
    // Si estás en modo debug y quieres probar local, descomenta:
    // if (kDebugMode) {
    //   if (Platform.isAndroid) {
    //     return 'http://10.0.2.2:3000';
    //   }
    //   return 'http://localhost:3000';
    // }

    if (_cloudUrl.contains('TU-SERVIDOR-AQUI')) {
      // Fallback a local si no está configurado
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:3000';
      }
      return 'http://localhost:3000';
    }

    return _cloudUrl;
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

### 2. Reemplaza `https://mi-tienda-server.onrender.com` con tu URL real de Render

---

## ✅ Verificar que Funciona

### 1. Probar desde el navegador:

Abre en tu navegador:
```
https://tu-servidor.onrender.com/health
```

Deberías ver:
```json
{
  "status": "ok",
  "message": "Servidor funcionando correctamente"
}
```

### 2. Probar el endpoint raíz:
```
https://tu-servidor.onrender.com/
```

Deberías ver información del servidor.

### 3. Probar desde Flutter:

1. Ejecuta tu app Flutter
2. Ve al chatbot
3. Envía un mensaje
4. Debería funcionar con la URL de Render

---

## ⚠️ Notas Importantes sobre Render

### Plan Gratuito:
- ✅ **Gratis para siempre**
- ⚠️ El servidor se "duerme" después de 15 minutos de inactividad
- ⚠️ La primera petición después de dormir puede tardar 30-60 segundos (cold start)
- ✅ Después de despertar, funciona normalmente

### Soluciones para el "Sleep":
1. **Usar el plan de pago** ($7/mes) - El servidor nunca duerme
2. **Usar un servicio de "ping"** para mantenerlo despierto:
   - https://uptimerobot.com (gratis)
   - Configura un monitor que haga ping a `/health` cada 5 minutos

### SSL/HTTPS:
- ✅ Render proporciona HTTPS automáticamente
- ✅ Tu URL ya incluye `https://`

---

## 🐛 Solución de Problemas

### Error: "Build failed"
- Verifica que `Root Directory` sea `server`
- Verifica que `package.json` esté en la carpeta `server`
- Revisa los logs de build en Render

### Error: "GEMINI_API_KEY no configurada"
- Verifica que hayas agregado la variable de entorno en Render
- Asegúrate de que el nombre sea exactamente `GEMINI_API_KEY`
- Reinicia el servicio después de agregar variables

### Error: "Cannot GET /"
- Verifica que la URL sea correcta
- Asegúrate de que el servicio esté "Live" (no "Sleeping")
- Espera unos segundos si acabas de despertar el servidor

### El servidor está "Sleeping"
- Es normal en el plan gratuito
- La primera petición puede tardar 30-60 segundos
- Considera usar UptimeRobot para mantenerlo despierto

### Error de CORS
- El servidor ya tiene CORS habilitado
- Verifica que la URL en Flutter sea correcta
- Asegúrate de usar `https://` (no `http://`)

---

## 🔄 Actualizar el Servidor

Cada vez que hagas cambios:

1. **Push a GitHub:**
   ```bash
   git add .
   git commit -m "Actualizar servidor"
   git push
   ```

2. **Render detectará automáticamente** los cambios y desplegará la nueva versión

3. **O puedes hacer deploy manual:**
   - Ve a tu servicio en Render
   - Click en **"Manual Deploy"** → **"Deploy latest commit"**

---

## 📊 Monitoreo

En Render puedes ver:
- ✅ Logs en tiempo real
- ✅ Estado del servicio (Live/Sleeping)
- ✅ Métricas de uso
- ✅ Historial de deployments

---

## 🎉 ¡Listo!

Una vez desplegado, tu servidor estará disponible en la nube y tu app Flutter podrá usarlo desde cualquier lugar.

**Recuerda:**
1. ✅ Actualizar la URL en `server_config.dart`
2. ✅ Verificar que funciona con `/health`
3. ✅ Probar el chatbot desde Flutter

¡Buena suerte! 🚀

