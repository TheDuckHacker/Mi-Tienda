# 🏪 Mi Tienda - Aplicación Flutter

Aplicación móvil para gestión de tienda/supermercado con las siguientes características:

- 📦 Catálogo de productos con inventario
- 🛒 Carrito de compras
- 💬 Chatbot con IA (Gemini)
- 📋 Pedidos para recoger en tienda
- 💳 Pagos: Efectivo o QR
- 👥 Gestión de usuarios (Admin, Cliente, Invitado)
- 📊 Panel de administración con estadísticas
- ☁️ Backend Node.js (servidor local)

## 🚀 Inicio Rápido

### Requisitos Previos

1. **Flutter SDK** (versión 3.9.2 o superior)
2. **Dart SDK**
3. **Node.js** (para el servidor backend)
4. **Cuenta de Appwrite** (para autenticación y base de datos)
5. **API Key de Google Gemini** (para el chatbot)

### Instalación

1. **Instalar dependencias de Flutter:**
```bash
flutter pub get
```

2. **Generar código de Riverpod:**
```bash
dart run build_runner build --delete-conflicting-outputs
```

3. **Configurar Appwrite:**
   - La configuración de Appwrite está en `lib/config/appwrite_config.dart`
   - Ver guías en: `CREAR_TABLAS_PASO_A_PASO.md`, `CREAR_STORAGE_PASO_A_PASO.md`, `CREAR_ADMIN.md`

4. **Configurar el servidor Node.js:**
```bash
cd server
npm install
```

6. **Ejecutar la aplicación:**
```bash
flutter run
```

## 🔐 Configuración de Seguridad

### API Key de Gemini

La API key de Gemini está configurada en:
- `lib/config/gemini_config.dart` (para el cliente Flutter)
- `server/index.js` (para el servidor Node.js)

**Nota:** Si tu repositorio es privado, puedes mantener la API key en el código. Si es público, usa variables de entorno.

### Appwrite

La configuración de Appwrite está en:
- `lib/config/appwrite_config.dart` - Configuración principal
- `lib/infrestructure/services/appwrite_service.dart` - Servicio principal
- `android/app/src/main/kotlin/.../MainApplication.kt` - Inicialización Android

## 📱 Estructura del Proyecto

```
lib/
├── config/              # Configuraciones
│   ├── theme.dart
│   ├── gemini_config.dart
│   └── models/         # Modelos de datos
├── infrestructure/     # Servicios y lógica de negocio
│   └── services/
├── presentacion/       # UI y pantallas
│   └── screens/
├── provides/           # Providers de Riverpod
└── main.dart          # Punto de entrada

server/                 # Backend Node.js
├── index.js           # Servidor Express
└── package.json
```

## 🔑 Credenciales por Defecto

- **Admin:** `admin@jichi.com` (registrarse primero)
- **Cliente:** Cualquier email (se registra como cliente)

## 📝 Notas Importantes

- El servidor Node.js debe estar corriendo localmente para que el chatbot funcione
- Para iniciar el servidor: `cd server && npm start`

## 📄 Licencia

Este proyecto es privado.

## 🤝 Contribuir

Este es un proyecto privado. No se aceptan contribuciones externas.
