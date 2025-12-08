# 🚀 Crear Servicio en Render - Guía Manual

Como el MCP no puede crear servicios gratuitos, sigue estos pasos:

## 📋 Pasos para Crear el Servicio

### 1. Ve al Dashboard de Render

Abre: https://dashboard.render.com

### 2. Crear Nuevo Servicio

1. Click en **"New +"** (esquina superior derecha)
2. Selecciona **"Web Service"**

### 3. Conectar Repositorio

1. Si no está conectado, conecta tu cuenta de GitHub
2. Selecciona el repositorio: **TheDuckHacker/Mi-Tienda**
3. Click en **"Connect"**

### 4. Configurar el Servicio

**Información básica:**
- **Name:** `la-tienda-server`
- **Region:** `Oregon (US West)` (o la más cercana)
- **Branch:** `main`

**Configuración de Build:**
- **Root Directory:** `server` ⚠️ **MUY IMPORTANTE**
- **Environment:** `Node`
- **Build Command:** `npm install` (o déjalo vacío)
- **Start Command:** `npm start`

**Plan:**
- Selecciona **"Free"** (gratis, puede dormir después de inactividad)

### 5. ⚠️ CONFIGURAR VARIABLES DE ENTORNO (CRÍTICO)

Antes de crear el servicio, en la sección **"Environment Variables"**, agrega:

**Variable 1:**
- **Key:** `GEMINI_API_KEY`
- **Value:** `AIzaSyDn2kRpdSX4LVJhFPJswD3WoZgwp8lCtbk`

**Variable 2 (opcional):**
- **Key:** `NODE_ENV`
- **Value:** `production`

### 6. Crear el Servicio

1. Click en **"Create Web Service"**
2. Render comenzará a construir automáticamente
3. Espera 2-5 minutos

### 7. Obtener la URL

Una vez completado, verás una URL como:
```
https://la-tienda-server.onrender.com
```

## ✅ Después de Crear

Una vez que tengas el servicio creado, dime:
- "Configura GEMINI_API_KEY en mi servicio la-tienda-server"
- "Muéstrame los logs de la-tienda-server"
- "¿Cuál es el estado de mi servidor?"

Y podré ayudarte a gestionarlo desde aquí.

## 🔍 Verificar que Funciona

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

## 📝 Nota sobre el Plan Gratuito

- El servicio puede "dormir" después de 15 minutos de inactividad
- La primera petición después de dormir puede tardar ~30 segundos
- Para producción, considera el plan Starter ($7/mes) que siempre está activo

