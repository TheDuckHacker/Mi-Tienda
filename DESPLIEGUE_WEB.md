# 🚀 Guía de Despliegue Web - La Tienda El Jichi

Esta guía te ayudará a desplegar el panel de administración en la web, permitiendo gestionar productos desde cualquier navegador.

## 📋 Requisitos Previos

- Flutter SDK instalado (versión 3.9.2 o superior)
- Cuenta de Appwrite configurada
- Acceso a un servicio de hosting (Vercel, Netlify, Firebase Hosting, etc.)

## 🔧 Configuración

### 1. Verificar que la App Funciona en Web

Primero, prueba la aplicación localmente en modo web:

```bash
# Ejecutar en modo desarrollo web
flutter run -d chrome

# O construir para web
flutter build web
```

### 2. Configurar Appwrite para Web

Asegúrate de que tu proyecto Appwrite tenga configuradas las plataformas web:

1. Ve a tu consola de Appwrite: https://cloud.appwrite.io
2. Selecciona tu proyecto
3. Ve a **Settings** > **Platforms**
4. Agrega una nueva plataforma **Web App**
5. Configura el dominio donde desplegarás (o usa `localhost` para desarrollo)

### 3. Configurar CORS en Appwrite

Para que la aplicación web funcione correctamente:

1. En Appwrite Console, ve a **Settings** > **Webhooks**
2. Configura los dominios permitidos en CORS
3. Agrega tu dominio de producción (ej: `https://tu-dominio.com`)

## 🌐 Opciones de Despliegue

### Opción 1: Vercel (Recomendado)

1. **Instalar Vercel CLI:**
```bash
npm i -g vercel
```

2. **Construir la aplicación:**
```bash
flutter build web --release
```

3. **Desplegar:**
```bash
cd build/web
vercel
```

4. **Configurar variables de entorno** (si es necesario):
   - En el dashboard de Vercel, agrega las variables de entorno necesarias

### Opción 2: Netlify

1. **Construir la aplicación:**
```bash
flutter build web --release
```

2. **Crear archivo `netlify.toml` en la raíz:**
```toml
[build]
  publish = "build/web"
  command = "flutter build web --release"

[[redirects]]
  from = "/*"
  to = "/index.html"
  status = 200
```

3. **Desplegar:**
   - Conecta tu repositorio a Netlify
   - O usa Netlify CLI: `netlify deploy --prod --dir=build/web`

### Opción 3: Firebase Hosting

1. **Instalar Firebase CLI:**
```bash
npm install -g firebase-tools
```

2. **Inicializar Firebase:**
```bash
firebase init hosting
```

3. **Configurar `firebase.json`:**
```json
{
  "hosting": {
    "public": "build/web",
    "ignore": [
      "firebase.json",
      "**/.*",
      "**/node_modules/**"
    ],
    "rewrites": [
      {
        "source": "**",
        "destination": "/index.html"
      }
    ]
  }
}
```

4. **Construir y desplegar:**
```bash
flutter build web --release
firebase deploy
```

### Opción 4: GitHub Pages

1. **Construir la aplicación:**
```bash
flutter build web --release --base-href "/nombre-repositorio/"
```

2. **Configurar GitHub Actions:**
   - Crea `.github/workflows/deploy.yml`:
```yaml
name: Deploy Web

on:
  push:
    branches: [ main ]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.9.2'
      - run: flutter pub get
      - run: flutter build web --release --base-href "/nombre-repositorio/"
      - uses: peaceiris/actions-gh-pages@v3
        with:
          github_token: ${{ secrets.GITHUB_TOKEN }}
          publish_dir: ./build/web
```

## 🔐 Configuración de Seguridad

### Variables de Entorno

Si necesitas configurar variables de entorno para web, puedes:

1. **Crear archivo `.env`** (no versionado)
2. **Usar variables de entorno del hosting** (Vercel, Netlify, etc.)

### Configuración de Appwrite

Asegúrate de que:
- ✅ Los permisos de las colecciones permitan acceso desde web
- ✅ CORS esté configurado correctamente
- ✅ Las API keys estén configuradas (si es necesario)

## 📱 Funcionalidades Disponibles en Web

El panel de administración web incluye:

- ✅ **Gestión de Productos**: Agregar, editar y eliminar productos
- ✅ **Estadísticas**: Ver ventas, productos más vendidos, etc.
- ✅ **Gestión de Pedidos**: Ver y gestionar pedidos de clientes
- ✅ **Gestión de Usuarios**: Ver usuarios y estadísticas de conexión
- ✅ **Configuración de QR**: Subir QR de banco para pagos

## 🎨 Características Responsive

La aplicación se adapta automáticamente:

- **Pantallas grandes (>800px)**: Layout en grid de 3 columnas
- **Pantallas pequeñas**: Layout en lista vertical
- **Diseño optimizado**: Interfaz adaptada para mouse y teclado

## 🧪 Pruebas

Antes de desplegar a producción:

1. **Probar localmente:**
```bash
flutter run -d chrome
```

2. **Verificar funcionalidades:**
   - ✅ Login de administrador
   - ✅ Gestión de productos
   - ✅ Visualización de estadísticas
   - ✅ Gestión de pedidos

3. **Probar en diferentes navegadores:**
   - Chrome
   - Firefox
   - Safari
   - Edge

## 🐛 Solución de Problemas

### Error: CORS bloqueado

**Solución:** Configura CORS en Appwrite Console agregando tu dominio.

### Error: No se puede conectar a Appwrite

**Solución:** Verifica que la URL de Appwrite esté correcta en `appwrite_config.dart`.

### Error: Build falla

**Solución:** 
```bash
flutter clean
flutter pub get
flutter build web --release
```

## 📝 Notas Importantes

- La aplicación web comparte la misma base de datos que la app móvil
- Los cambios realizados en web se reflejan inmediatamente en móvil y viceversa
- Se recomienda usar HTTPS en producción
- Configura un dominio personalizado para mejor experiencia

## 🚀 Próximos Pasos

1. Desplegar la aplicación en tu hosting preferido
2. Configurar un dominio personalizado
3. Configurar SSL/HTTPS
4. Probar todas las funcionalidades en producción
5. Compartir el enlace con los administradores

## 📞 Soporte

Si encuentras problemas durante el despliegue, verifica:
- ✅ Que Flutter esté actualizado
- ✅ Que Appwrite esté configurado correctamente
- ✅ Que los permisos de las colecciones sean correctos
- ✅ Que CORS esté configurado en Appwrite

