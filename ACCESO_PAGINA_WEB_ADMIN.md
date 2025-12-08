# 🌐 Acceso a la Página Web del Administrador

## ✅ Tu Página Web del Administrador

**URL:** `https://la-tienda-web.onrender.com`

> ⚠️ **Nota:** Esta URL estará disponible una vez que despliegues la aplicación. Sigue los pasos abajo.

## 📱 ¿Qué incluye la página web?

Tu aplicación Flutter web incluye **TODO** lo que tienes en la app móvil:

### 🔐 Inicio de Sesión
- Pantalla de login con email y contraseña
- Registro de nuevos usuarios
- Login como invitado
- **Detección automática de administrador** - Si tu email tiene rol "admin", te redirige al panel de administración

### 👨‍💼 Panel de Administración
Una vez que inicies sesión como administrador, verás:

1. **📦 Gestión de Productos**
   - Agregar productos
   - Editar productos
   - Eliminar productos
   - Subir imágenes
   - Gestionar stock

2. **📊 Estadísticas**
   - Ventas totales
   - Productos más vendidos
   - Gráficos de ventas
   - Estadísticas de pedidos
   - Opción de limpiar/resetear estadísticas

3. **👥 Gestión de Usuarios**
   - Ver todos los usuarios
   - Filtrar por rol (admin, cliente, invitado)
   - Filtrar por conexión (conectados, últimas 24h, últimos 7 días)
   - Ver estadísticas de sesiones
   - Eliminar sesiones de usuarios

4. **🛒 Gestión de Pedidos**
   - Ver todos los pedidos
   - Cambiar estado de pedidos
   - Verificar pagos
   - Gestionar entregas

5. **💳 Configuración de QR**
   - Subir QR de banco para pagos
   - Configurar información de pago

## 🚀 Cómo Desplegar la Página Web

### Opción 1: Netlify (MÁS FÁCIL - Recomendado)

1. **Ve a:** https://app.netlify.com
2. **Inicia sesión** con GitHub
3. **Click en "Add new site" > "Import an existing project"**
4. **Selecciona:** `TheDuckHacker/Mi-Tienda`
5. **Configura:**
   - **Build command:** `flutter build web --release --base-href /`
   - **Publish directory:** `build/web`
6. **Click "Deploy site"**

✅ **Listo!** Tu sitio estará en `https://tu-sitio.netlify.app`

### Opción 2: Vercel (También fácil)

1. **Ve a:** https://vercel.com
2. **Inicia sesión** con GitHub
3. **Click "Add New Project"**
4. **Importa:** `TheDuckHacker/Mi-Tienda`
5. **Configura:**
   - Framework: **Other**
   - Build Command: `flutter build web --release --base-href /`
   - Output Directory: `build/web`
6. **Click "Deploy"**

✅ **Listo!** Tu sitio estará en `https://tu-sitio.vercel.app`

## 🔑 Cómo Iniciar Sesión como Administrador

1. **Abre tu página web** (después de desplegarla)
2. **Click en "Iniciar Sesión"**
3. **Ingresa tus credenciales:**
   - **Email:** Tu email de administrador (ej: `admin@jichi.com`)
   - **Contraseña:** Tu contraseña
4. **Click "Iniciar Sesión"**

Si tu usuario tiene rol "admin" en Appwrite, automáticamente serás redirigido al **Panel de Administración**.

## 🆕 Crear Usuario Administrador

Si no tienes un usuario administrador:

1. **En la página web, click en "Registrarse"**
2. **Ingresa:**
   - Email: `admin@jichi.com` (o el que prefieras)
   - Contraseña: (la que quieras)
3. **Click "Registrarse"**

> ⚠️ **Importante:** El primer usuario que se registre con `admin@jichi.com` será creado automáticamente como administrador.

## 🔧 Configuración Actual

La aplicación ya está configurada para:

- ✅ **Servidor API (Chatbot):** `https://mi-tienda-ae2j.onrender.com`
- ✅ **Appwrite:** Configurado en `appwrite_config.dart`
- ✅ **Detección de plataforma web:** Automática
- ✅ **URL del servidor en web:** Usa automáticamente la URL de Render

## 📱 Diseño Responsive

La página web se adapta automáticamente:

- **Pantallas grandes (>800px):** Layout en grid de 3 columnas
- **Pantallas pequeñas:** Layout en lista vertical
- **Diseño optimizado:** Interfaz adaptada para mouse y teclado

## 🎯 Funcionalidades Disponibles

### ✅ Lo que SÍ funciona en web:
- Login/Registro
- Panel de administración completo
- Gestión de productos
- Estadísticas
- Gestión de usuarios
- Gestión de pedidos
- Configuración de QR
- Chatbot (conectado al servidor en Render)

### ⚠️ Lo que NO funciona en web:
- Cámara para escanear QR (necesitas subir la imagen)
- Notificaciones push (solo en móvil)
- Algunas funciones nativas del dispositivo

## 🐛 Solución de Problemas

### No puedo iniciar sesión
- Verifica que tu email y contraseña sean correctos
- Asegúrate de que tu usuario tenga rol "admin" en Appwrite
- Revisa la consola del navegador (F12) para ver errores

### No me redirige al panel de administración
- Verifica en Appwrite Console que tu usuario tenga `rol: "admin"`
- Cierra sesión y vuelve a iniciar sesión
- Limpia la caché del navegador

### El chatbot no funciona
- Verifica que el servidor esté activo: `https://mi-tienda-ae2j.onrender.com/health`
- Revisa que la API key de Gemini esté configurada en Render
- Espera ~50 segundos si es la primera petición (plan gratuito "duerme")

### CORS Error
- Asegúrate de configurar CORS en Appwrite Console
- Agrega tu dominio web a la lista de dominios permitidos

## 📞 Próximos Pasos

1. ✅ Despliega la aplicación en Netlify o Vercel
2. ✅ Accede a tu página web
3. ✅ Inicia sesión como administrador
4. ✅ Prueba todas las funcionalidades
5. ✅ Comparte el enlace con otros administradores

## 🔒 Seguridad

- ✅ La autenticación se maneja con Appwrite (seguro)
- ✅ Los datos están encriptados
- ✅ Solo usuarios con rol "admin" pueden acceder al panel
- ✅ Usa HTTPS en producción (automático en Netlify/Vercel)

---

**¡Tu página web del administrador está lista! Solo necesitas desplegarla.** 🚀

