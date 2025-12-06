# 🚀 Cómo Iniciar el Servidor Node.js

## Pasos para iniciar el servidor:

### 1. Abre una terminal nueva (PowerShell o CMD)

### 2. Navega a la carpeta del servidor:
```powershell
cd C:\Users\Legion\la_tienda_el_jichi\server
```

### 3. Verifica que Node.js esté instalado:
```powershell
node --version
```
Deberías ver algo como: `v22.19.0`

### 4. Instala las dependencias (solo la primera vez):
```powershell
npm install
```

### 5. Crea el archivo .env (si no existe):
Crea un archivo llamado `.env` en la carpeta `server` con este contenido:
```
GEMINI_API_KEY=AIzaSyDn2kRpdSX4LVJhFPJswD3WoZgwp8lCtbk
PORT=3000
```

### 6. Inicia el servidor:
```powershell
npm start
```

O para desarrollo con auto-reload:
```powershell
npm run dev
```

### 7. Verifica que funciona:
Deberías ver en la terminal:
```
🚀 Servidor corriendo en http://localhost:3000
📡 API Key configurada: AIzaSyDn2k...
```

### 8. Prueba en el navegador:
Abre: `http://localhost:3000/health`

Deberías ver:
```json
{"status":"ok","message":"Servidor funcionando correctamente"}
```

## ⚠️ Notas Importantes:

1. **Los errores de JavaScript que ves** (StacksProvider, etc.) son de extensiones del navegador (MetaMask, wallets), **NO son del servidor**. Puedes ignorarlos.

2. **Para Android Emulator**: Si usas el emulador de Android, cambia la URL en Flutter a:
   ```dart
   final baseUrl = 'http://10.0.2.2:3000';
   ```

3. **Para dispositivo físico**: Usa la IP local de tu computadora:
   ```dart
   final baseUrl = 'http://192.168.1.XXX:3000'; // Reemplaza XXX con tu IP
   ```

4. **El servidor debe estar corriendo** antes de usar la app Flutter.

## 🔧 Solución de Problemas:

- **Error "Cannot find module"**: Ejecuta `npm install` en la carpeta server
- **Error "Port already in use"**: Cambia el puerto en `.env` a otro (ej: 3001)
- **No se conecta desde Flutter**: Verifica que el servidor esté corriendo y la URL sea correcta

