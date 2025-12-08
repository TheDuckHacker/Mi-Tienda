# 🔧 Configurar CORS en Appwrite para Vercel

## ⚠️ Error Actual

Tu aplicación web muestra: `ClientFailed to fetch` porque Appwrite no permite peticiones desde tu dominio de Vercel.

## ✅ Solución: Configurar CORS en Appwrite

### Pasos:

1. **Ve a Appwrite Console:**
   - Abre: https://cloud.appwrite.io
   - Inicia sesión con tu cuenta

2. **Selecciona tu Proyecto:**
   - Proyecto: `6929b57900295f4dee43` (Mi Tienda)

3. **Ve a Settings:**
   - Click en **"Settings"** en el menú lateral
   - O ve directamente a: https://cloud.appwrite.io/console/project-6929b57900295f4dee43/settings

4. **Configura Dominios:**
   - Busca la sección **"Platforms"** o **"Web Platforms"**
   - O busca **"CORS"** o **"Allowed Origins"**

5. **Agrega tu Dominio de Vercel:**
   - Click en **"Add Platform"** o **"Add Domain"**
   - Agrega estos dominios:
     ```
     https://latiendaeljichi.vercel.app
     https://latiendaeljichi-*.vercel.app
     https://*.vercel.app
     ```
   - O si tienes un dominio personalizado:
     ```
     https://tu-dominio.com
     ```

6. **Guarda los Cambios:**
   - Click en **"Save"** o **"Update"**

## 🔍 Verificar Configuración

Después de configurar, verifica que:
- ✅ El dominio de Vercel esté en la lista de dominios permitidos
- ✅ El protocolo sea `https://` (no `http://`)
- ✅ No haya espacios extra en las URLs

## 📝 Nota Importante

Si usas múltiples dominios (producción, preview, etc.), agrega todos:
- `https://latiendaeljichi.vercel.app` (producción)
- `https://latiendaeljichi-*.vercel.app` (previews de Vercel)
- `https://*.vercel.app` (todos los subdominios de Vercel)

## 🚀 Después de Configurar

1. Espera 1-2 minutos para que los cambios se propaguen
2. Recarga tu página web en Vercel
3. Intenta iniciar sesión de nuevo
4. El error debería desaparecer

---

**¿No encuentras la opción de CORS?** En algunas versiones de Appwrite, está en:
- Settings > Platforms > Web App
- O Settings > Security > Allowed Origins

