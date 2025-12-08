# 🏪 La Tienda El Jichi

Aplicación completa de gestión de tienda con panel de administración web y móvil, integrada con Appwrite y servidor Node.js para IA.

> **Repositorio:** [TheDuckHacker/Mi-Tienda](https://github.com/TheDuckHacker/Mi-Tienda)

## 📱 Características

- ✅ **Aplicación Móvil Flutter** (Android/iOS)
- ✅ **Panel Web de Administración** (Flutter Web)
- ✅ **Servidor Node.js** para chatbot con IA (Gemini)
- ✅ **Base de datos unificada** (Appwrite)
- ✅ **Gestión de productos** desde web y móvil
- ✅ **Sistema de pedidos** completo
- ✅ **Estadísticas y reportes**
- ✅ **Gestión de usuarios** con seguimiento de conexiones

## 🚀 Despliegue en Render

Este proyecto está configurado para desplegarse en Render con dos servicios:

1. **Servidor Node.js** (Chatbot con IA)
2. **Aplicación Web Flutter** (Panel de Administración)

## 📋 Requisitos Previos

- Cuenta en [Render](https://render.com)
- Cuenta en [Appwrite](https://cloud.appwrite.io)
- Cuenta en [GitHub](https://github.com)
- Flutter SDK (para desarrollo local)

## 🔧 Configuración Inicial

### 1. Subir Proyecto a GitHub

**Opción A: Usar el script automatizado (Recomendado)**

```powershell
# En PowerShell
.\SUBIR_A_GITHUB.ps1
```

**Opción B: Manualmente**

```bash
# Inicializar git (si no está inicializado)
git init

# Agregar todos los archivos
git add .

# Hacer commit inicial
git commit -m "Initial commit: La Tienda El Jichi"

# Conectar con GitHub (el repositorio ya existe)
git remote add origin https://github.com/TheDuckHacker/Mi-Tienda.git
git branch -M main
git push -u origin main
```

**⚠️ Importante:** Después de subir, haz el repositorio privado en GitHub (Settings > Danger Zone > Make private)

### 2. Configurar Variables de Entorno

Crea un archivo `.env` en la carpeta `server/` (NO subir a GitHub):

```env
GEMINI_API_KEY=tu_api_key_de_gemini
PORT=3000
```

**Nota:** Este archivo está en `.gitignore` y no se subirá a GitHub.

## 🌐 Desplegar Servidor Node.js en Render

### Paso 1: Crear Web Service en Render

1. Ve a [Render Dashboard](https://dashboard.render.com)
2. Click en **"New +"** → **"Web Service"**
3. Conecta tu repositorio de GitHub
4. Selecciona el repositorio `la_tienda_el_jichi`

### Paso 2: Configurar el Servicio

**Configuración básica:**
- **Name:** `la-tienda-server` (o el nombre que prefieras)
- **Environment:** `Node`
- **Build Command:** `cd server && npm install`
- **Start Command:** `cd server && npm start`
- **Root Directory:** `server` (o deja vacío si usas el render.yaml)

### Paso 3: Variables de Entorno

En Render, agrega las siguientes variables de entorno:

```
GEMINI_API_KEY=tu_api_key_de_gemini
PORT=3000
NODE_ENV=production
```

### Paso 4: Desplegar

1. Click en **"Create Web Service"**
2. Render comenzará a construir y desplegar automáticamente
3. Una vez completado, obtendrás una URL como: `https://la-tienda-server.onrender.com`

### Paso 5: Actualizar Configuración de Flutter

Actualiza `lib/config/server_config.dart` con la URL de Render:

```dart
static const String baseUrl = 'https://la-tienda-server.onrender.com';
```

## 🌍 Desplegar Aplicación Web Flutter en Render

### Opción 1: Usando Static Site (Recomendado)

1. En Render Dashboard, click **"New +"** → **"Static Site"**
2. Conecta tu repositorio de GitHub
3. Configuración:
   - **Name:** `la-tienda-web`
   - **Build Command:** `flutter build web --release`
   - **Publish Directory:** `build/web`

**Nota:** Render Static Sites requiere que el build se haga en GitHub Actions o similar.

### Opción 2: Usando Web Service con Docker

1. Crea un archivo `Dockerfile` en la raíz:

```dockerfile
FROM ubuntu:22.04

# Instalar dependencias
RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa

# Instalar Flutter
RUN git clone https://github.com/flutter/flutter.git -b stable /usr/local/flutter
ENV PATH="/usr/local/flutter/bin:/usr/local/flutter/bin/cache/dart-sdk/bin:${PATH}"

# Verificar instalación
RUN flutter doctor

# Copiar código
WORKDIR /app
COPY . .

# Obtener dependencias
RUN flutter pub get

# Construir para web
RUN flutter build web --release

# Servir con nginx
FROM nginx:alpine
COPY --from=0 /app/build/web /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

2. Crea `nginx.conf`:

```nginx
server {
    listen 80;
    server_name _;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

3. En Render, crea un **Web Service** con:
   - **Dockerfile Path:** `Dockerfile`
   - **Docker Context:** `.`

## 🔐 Configurar Appwrite para Web

1. Ve a tu [Appwrite Console](https://cloud.appwrite.io)
2. Selecciona tu proyecto
3. Ve a **Settings** → **Platforms**
4. Agrega una nueva plataforma **Web App**
5. Configura el dominio de Render (ej: `https://la-tienda-web.onrender.com`)
6. En **Settings** → **Webhooks**, configura CORS con tu dominio

## 📝 Estructura del Proyecto

```
la_tienda_el_jichi/
├── lib/                    # Código Flutter
│   ├── config/            # Configuración (Appwrite, temas, etc.)
│   ├── infrestructure/    # Servicios (Appwrite, chatbot, etc.)
│   ├── presentacion/      # Pantallas UI
│   └── provides/          # Providers (Riverpod)
├── server/                 # Servidor Node.js
│   ├── index.js           # Servidor principal
│   ├── package.json       # Dependencias Node.js
│   └── render.yaml        # Configuración Render
├── web/                    # Configuración web Flutter
├── android/                # Configuración Android
├── ios/                    # Configuración iOS
└── README.md              # Este archivo
```

## 🔒 Hacer el Repositorio Privado

1. Ve a tu repositorio en GitHub
2. Click en **Settings**
3. Scroll hasta **Danger Zone**
4. Click en **"Change repository visibility"**
5. Selecciona **"Make private"**
6. Confirma la acción

**Nota:** Render seguirá funcionando con repositorios privados si conectaste tu cuenta de GitHub.

## 🧪 Probar Localmente

### Servidor Node.js

```bash
cd server
npm install
npm run dev
```

El servidor estará en `http://localhost:3000`

### Aplicación Flutter

```bash
# Móvil
flutter run

# Web
flutter run -d chrome
```

## 📱 Funcionalidades del Panel de Administración

- **Gestión de Productos**: Agregar, editar, eliminar productos
- **Estadísticas**: Ventas, productos más vendidos, gráficos
- **Gestión de Pedidos**: Ver, gestionar y verificar pagos
- **Gestión de Usuarios**: Ver usuarios, conexiones y estadísticas
- **Configuración QR**: Subir QR de banco para pagos

## 🔄 Sincronización Web y Móvil

Ambas plataformas (web y móvil) comparten:
- ✅ La misma base de datos (Appwrite)
- ✅ Los mismos productos
- ✅ Los mismos pedidos
- ✅ Las mismas estadísticas
- ✅ Los mismos usuarios

**Los cambios realizados en web se reflejan inmediatamente en móvil y viceversa.**

## 🛠️ Comandos Útiles

```bash
# Limpiar build
flutter clean

# Obtener dependencias
flutter pub get

# Construir para web
flutter build web --release

# Construir para Android
flutter build apk --release

# Construir para iOS
flutter build ios --release
```

## 📞 Soporte

Si encuentras problemas:

1. Verifica que todas las variables de entorno estén configuradas
2. Revisa los logs en Render Dashboard
3. Verifica la configuración de Appwrite
4. Asegúrate de que CORS esté configurado correctamente

## 📄 Licencia

Este proyecto es privado y propietario.

## 🎯 Próximos Pasos

1. ✅ Subir proyecto a GitHub
2. ✅ Configurar servidor Node.js en Render
3. ✅ Configurar aplicación web en Render
4. ✅ Configurar Appwrite para web
5. ✅ Probar todas las funcionalidades
6. ✅ Hacer repositorio privado

---

**Desarrollado con ❤️ para La Tienda El Jichi**
