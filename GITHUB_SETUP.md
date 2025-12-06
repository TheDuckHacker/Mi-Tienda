# 📤 Guía para Subir el Proyecto a GitHub

## 🎯 Pasos para Subir tu Código a GitHub

### Paso 1: Inicializar Git (si no está inicializado)

Abre PowerShell en la carpeta del proyecto y ejecuta:

```powershell
git init
```

### Paso 2: Agregar todos los archivos

```powershell
git add .
```

### Paso 3: Hacer el primer commit

```powershell
git commit -m "Initial commit: La Tienda El Jichi - App Flutter con servidor Node.js"
```

### Paso 4: Crear Repositorio en GitHub

1. Ve a https://github.com
2. Inicia sesión (o crea cuenta si no tienes)
3. Click en el botón **"+"** (arriba derecha) → **"New repository"**
4. Completa:
   - **Repository name**: `la_tienda_el_jichi` (o el nombre que prefieras)
   - **Description**: "Aplicación Flutter para tienda/supermercado con IA"
   - **Visibility**: 
     - ✅ **Private** (recomendado - para proteger tu código)
     - O **Public** (si quieres que sea público)
   - ⚠️ **NO marques** "Add a README file" (ya tienes archivos)
   - ⚠️ **NO marques** "Add .gitignore" (ya tienes uno)
5. Click en **"Create repository"**

### Paso 5: Conectar y Subir

GitHub te mostrará comandos. Ejecuta estos en PowerShell:

```powershell
# Reemplaza TU_USUARIO con tu usuario de GitHub
git remote add origin https://github.com/TU_USUARIO/la_tienda_el_jichi.git
git branch -M main
git push -u origin main
```

**Si te pide autenticación:**
- GitHub ya no acepta contraseñas, necesitas un **Personal Access Token**
- Ve a: https://github.com/settings/tokens
- Click en **"Generate new token"** → **"Generate new token (classic)"**
- Dale un nombre (ej: "Mi Tienda")
- Selecciona el scope: **`repo`** (todos los permisos de repositorio)
- Click en **"Generate token"**
- **Copia el token** (solo se muestra una vez)
- Cuando Git te pida contraseña, usa el **token** en lugar de la contraseña

### Paso 6: Verificar

Ve a tu repositorio en GitHub y deberías ver todos tus archivos.

---

## ⚠️ Importante: Archivos Sensibles

El archivo `.gitignore` ya está configurado para **NO subir**:
- ✅ `.env` (variables de entorno)
- ✅ `server/.env` (API keys)
- ✅ `node_modules/` (dependencias)
- ✅ Archivos de build

**NUNCA subas:**
- ❌ Tu API key de Gemini
- ❌ Credenciales de Appwrite
- ❌ Archivos `.env`

---

## 🔄 Actualizar Código en el Futuro

Cada vez que hagas cambios:

```powershell
git add .
git commit -m "Descripción de los cambios"
git push
```

---

## ✅ Listo para Render

Una vez que tu código esté en GitHub, puedes:
1. Ir a Render
2. Conectar tu repositorio
3. Desplegar el servidor

¡Eso es todo! 🚀

