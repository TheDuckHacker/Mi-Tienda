# 🔧 Configurar Render MCP Server en Cursor

El Render MCP Server te permite gestionar tu servidor en Render directamente desde Cursor usando comandos en lenguaje natural.

## 📋 Pasos para Configurar

### 1. Crear API Key de Render

1. Ve a [Render Dashboard](https://dashboard.render.com)
2. Click en tu perfil (esquina superior derecha) → **Account Settings**
3. Scroll hasta **API Keys**
4. Click en **Create API Key**
5. Dale un nombre (ej: "Cursor MCP")
6. **Copia la API key** (solo se muestra una vez)

### 2. Configurar en Cursor

#### Opción A: Crear archivo de configuración manualmente

1. Abre el archivo: `C:\Users\TU_USUARIO\.cursor\mcp.json`
   - Si no existe, créalo

2. Agrega esta configuración:

```json
{
  "mcpServers": {
    "render": {
      "url": "https://mcp.render.com/mcp",
      "headers": {
        "Authorization": "Bearer TU_API_KEY_DE_RENDER_AQUI"
      }
    }
  }
}
```

**⚠️ IMPORTANTE:** Reemplaza `TU_API_KEY_DE_RENDER_AQUI` con tu API key real.

#### Opción B: Usar el script automatizado

Ejecuta el script `configurar_render_mcp.ps1` que crearemos.

### 3. Reiniciar Cursor

Después de configurar, **reinicia Cursor** para que cargue la configuración del MCP.

### 4. Establecer Workspace

Una vez reiniciado Cursor, puedes decirme:

> "Establece mi workspace de Render a [nombre_de_tu_workspace]"

O simplemente preguntarme algo como:

> "Lista mis servicios de Render"

Y Cursor te pedirá que selecciones el workspace.

## 🎯 Comandos Útiles que Puedes Usarme

Una vez configurado, puedes pedirme cosas como:

### Crear Servicio
- "Crea un nuevo servicio web en Render llamado la-tienda-server usando el repositorio TheDuckHacker/Mi-Tienda"
- "Despliega mi servidor Node.js en Render"

### Configurar Variables de Entorno
- "Agrega la variable GEMINI_API_KEY con valor [tu_api_key] a mi servicio la-tienda-server"
- "Configura las variables de entorno para mi servidor"

### Ver Estado
- "Lista mis servicios de Render"
- "Muéstrame los logs de mi servicio la-tienda-server"
- "¿Cuál es el estado de mi servicio?"

### Verificar Despliegue
- "Muéstrame el último deploy de mi servicio"
- "¿Hay errores en los logs de mi servidor?"

## 📝 Ejemplo Completo

Una vez configurado el MCP, puedes decirme:

> "Crea un servicio web en Render llamado la-tienda-server desde el repositorio TheDuckHacker/Mi-Tienda, con root directory 'server', y agrega la variable de entorno GEMINI_API_KEY con el valor [tu_api_key]"

Y yo podré:
1. Crear el servicio
2. Configurarlo correctamente
3. Agregar la variable de entorno
4. Iniciar el despliegue

## ⚠️ Importante

- La API key de Render es muy poderosa (acceso a todos tus servicios)
- Solo compártela con aplicaciones de confianza
- Si la comprometes, revócala inmediatamente en Render Dashboard

## 🔒 Seguridad

- El archivo `mcp.json` contiene tu API key
- No lo subas a GitHub
- Está en tu carpeta de usuario, no en el proyecto

## ✅ Checklist

- [ ] API key de Render creada
- [ ] Archivo `mcp.json` configurado en Cursor
- [ ] Cursor reiniciado
- [ ] Workspace de Render establecido
- [ ] Listo para usar comandos de Render

