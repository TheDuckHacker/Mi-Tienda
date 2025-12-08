# 🔑 Configurar Gemini en Render - Guía Paso a Paso

## 🎯 Objetivo

Configurar la API key de Gemini en Render para que tu servidor Node.js funcione con la IA.

## 📋 Paso a Paso

### 1. Obtener tu API Key de Gemini

1. Ve a: https://makersuite.google.com/app/apikey
2. Si no tienes una, haz clic en **"Create API Key"**
3. Copia la API key que te dan (algo como: `AIzaSyDn2kRpdSX4LVJhFPJswD3WoZgwp8lCtbk`)

### 2. Desplegar Servidor en Render

#### Paso 1: Crear el Servicio

1. Ve a [Render Dashboard](https://dashboard.render.com)
2. Click en **"New +"** → **"Web Service"**
3. Conecta tu repositorio de GitHub: `TheDuckHacker/Mi-Tienda`

#### Paso 2: Configurar el Servicio

**Información básica:**
- **Name:** `la-tienda-server` (o el nombre que prefieras)
- **Region:** Elige la más cercana (ej: `Oregon (US West)`)
- **Branch:** `main`

**Configuración de build:**
- **Root Directory:** `server` ⚠️ **IMPORTANTE: Debe ser `server`**
- **Environment:** `Node`
- **Build Command:** `npm install` (o déjalo vacío, Render lo detecta)
- **Start Command:** `npm start`

#### Paso 3: ⚠️ CONFIGURAR LA API KEY DE GEMINI (MUY IMPORTANTE)

1. En la página de configuración del servicio, busca la sección **"Environment Variables"**
2. Click en **"Add Environment Variable"**
3. Agrega esta variable:

   **Key:** `GEMINI_API_KEY`
   
   **Value:** `AIzaSyDn2kRpdSX4LVJhFPJswD3WoZgwp8lCtbk` (tu API key de Gemini)

4. Click en **"Save Changes"**

#### Paso 4: Desplegar

1. Click en **"Create Web Service"**
2. Render comenzará a construir automáticamente
3. Espera 2-5 minutos mientras construye
4. Una vez completado, verás una URL como: `https://la-tienda-server.onrender.com`

### 3. Verificar que Funciona

#### Probar el Endpoint de Salud

Abre en tu navegador:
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

#### Probar el Chatbot

Puedes probar el chatbot desde tu app Flutter o con una herramienta como Postman:

**URL:** `https://la-tienda-server.onrender.com/api/chatbot`

**Método:** POST

**Body (JSON):**
```json
{
  "mensaje": "Hola, ¿qué productos tienen?",
  "historial": []
}
```

**Respuesta esperada:**
```json
{
  "respuesta": "¡Hola! Soy Caserita...",
  "modelo": "gemini-2.5-flash"
}
```

### 4. Actualizar Configuración en Flutter

Una vez que tengas la URL de tu servidor en Render, actualiza `lib/config/server_config.dart`:

```dart
class ServerConfig {
  // Reemplaza con tu URL de Render
  static const String _cloudUrl = 'https://la-tienda-server.onrender.com';
  
  // ... resto del código
}
```

## 🔍 Verificar Logs en Render

Si algo no funciona:

1. Ve a tu servicio en Render Dashboard
2. Click en **"Logs"** (en el menú lateral)
3. Verás los logs en tiempo real
4. Busca errores relacionados con `GEMINI_API_KEY`

**Si ves este error:**
```
⚠️ ADVERTENCIA: GEMINI_API_KEY no está configurada. El chatbot no funcionará.
```

**Solución:**
- Verifica que agregaste la variable de entorno `GEMINI_API_KEY`
- Verifica que el valor es correcto (sin espacios al inicio/final)
- Reinicia el servicio en Render

## 📝 Resumen de Variables de Entorno en Render

En Render, debes tener estas variables:

| Variable | Valor | Descripción |
|----------|-------|-------------|
| `GEMINI_API_KEY` | `tu_api_key_aqui` | API key de Gemini (OBLIGATORIA) |
| `PORT` | `3000` | Puerto del servidor (opcional, Render lo asigna) |
| `NODE_ENV` | `production` | Entorno (opcional) |

## ✅ Checklist

- [ ] API key de Gemini obtenida
- [ ] Servicio creado en Render
- [ ] Root Directory configurado como `server`
- [ ] Variable `GEMINI_API_KEY` agregada en Render
- [ ] Servicio desplegado exitosamente
- [ ] Endpoint `/health` funciona
- [ ] Endpoint `/api/chatbot` funciona
- [ ] URL del servidor actualizada en Flutter

## 🐛 Solución de Problemas

### Error: "GEMINI_API_KEY no está configurada"

**Causa:** La variable de entorno no está configurada en Render.

**Solución:**
1. Ve a tu servicio en Render
2. **Settings** → **Environment Variables**
3. Verifica que `GEMINI_API_KEY` existe
4. Si no existe, agrégalo
5. Reinicia el servicio

### Error: "Invalid API Key"

**Causa:** La API key es incorrecta o fue revocada.

**Solución:**
1. Verifica la API key en https://makersuite.google.com/app/apikey
2. Si fue revocada, crea una nueva
3. Actualiza la variable en Render
4. Reinicia el servicio

### El servidor no inicia

**Causa:** Error en el código o configuración.

**Solución:**
1. Revisa los logs en Render
2. Verifica que `Root Directory` sea `server`
3. Verifica que `Start Command` sea `npm start`
4. Verifica que `package.json` tenga el script `start`

## 🎉 ¡Listo!

Una vez configurado, tu servidor en Render:
- ✅ Usará la API key de Gemini desde variables de entorno
- ✅ El chatbot funcionará correctamente
- ✅ Estará disponible 24/7 (si usas plan de pago) o se "dormirá" después de inactividad (plan gratuito)

