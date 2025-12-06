# Servidor Node.js - La Tienda El Jichi

Servidor backend para la aplicación Flutter de La Tienda El Jichi.

## 🚀 Instalación

1. Instalar dependencias:
```bash
npm install
```

2. Configurar variables de entorno:
   - El archivo `.env` ya está configurado con la API key
   - Puedes modificar el puerto si es necesario

3. Iniciar el servidor:
```bash
# Modo desarrollo (con auto-reload)
npm run dev

# Modo producción
npm start
```

El servidor estará disponible en `http://localhost:3000`

## 📡 Endpoints

### GET /health
Verifica que el servidor esté funcionando.

**Respuesta:**
```json
{
  "status": "ok",
  "message": "Servidor funcionando correctamente"
}
```

### POST /api/chatbot
Envía un mensaje al chatbot y recibe una respuesta.

**Body:**
```json
{
  "mensaje": "¿Qué productos tienen?",
  "historial": [
    {
      "tipo": "bot",
      "mensaje": "¡Hola! ¿En qué puedo ayudarte?"
    },
    {
      "tipo": "user",
      "mensaje": "Hola"
    }
  ]
}
```

**Respuesta:**
```json
{
  "respuesta": "Tenemos varios productos disponibles...",
  "modelo": "gemini-1.5-flash"
}
```

### POST /api/precio
Consulta el precio de un producto (opcional).

**Body:**
```json
{
  "nombreProducto": "Soda Cola"
}
```

## 🔧 Configuración

- **Puerto:** Configurado en `.env` (por defecto 3000)
- **API Key:** Configurada en `.env`

## 📝 Notas

- El servidor usa CORS para permitir peticiones desde Flutter
- La API key de Gemini está protegida en el servidor
- El servidor intenta con múltiples modelos de Gemini como fallback

