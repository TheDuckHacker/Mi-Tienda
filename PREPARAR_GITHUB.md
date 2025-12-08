# 🚀 Preparar Proyecto para GitHub

Este documento explica cómo preparar y subir el proyecto a GitHub de forma limpia.

## ✅ Archivos Eliminados (No se subirán)

Los siguientes archivos han sido eliminados o están en `.gitignore`:

- ❌ `build/` - Carpeta de build (se regenera automáticamente)
- ❌ `descargas_appwrite/` - Archivos de descarga temporales
- ❌ `EJECUTAR_EN_BLUESTACKS.ps1` - Script de desarrollo local
- ❌ `HABILITAR_ADB_BLUESTACKS.md` - Documentación específica de desarrollo
- ❌ `SOLUCIONAR_ERROR_DDS.ps1` - Script de solución de errores
- ❌ `SOLUCION_ERROR_DDS.md` - Documentación de errores específicos
- ❌ `android/local.properties` - Configuración local de Android
- ❌ `la_tienda_el_jichi.iml` - Archivo de IntelliJ
- ❌ `server/productos.json` - Archivo de datos de prueba
- ❌ `server/test-appwrite-productos.js` - Script de test
- ❌ `server/node_modules/` - Dependencias de Node.js (se instalan en Render)

## 📝 Comandos para Subir a GitHub

### 1. Verificar Estado

```bash
git status
```

### 2. Agregar Archivos

```bash
# Agregar todos los archivos (respetando .gitignore)
git add .
```

### 3. Hacer Commit

```bash
git commit -m "Initial commit: La Tienda El Jichi - Aplicación completa con panel web y móvil"
```

### 4. Conectar con GitHub

```bash
# Agregar el repositorio remoto
git remote add origin https://github.com/TheDuckHacker/Mi-Tienda.git

# Verificar que se agregó correctamente
git remote -v
```

### 5. Subir a GitHub

```bash
# Cambiar a rama main (si no estás en ella)
git branch -M main

# Subir el código
git push -u origin main
```

## 🔒 Hacer Repositorio Privado

Después de subir el código:

1. Ve a https://github.com/TheDuckHacker/Mi-Tienda
2. Click en **Settings** (en la parte superior)
3. Scroll hasta **"Danger Zone"**
4. Click en **"Change repository visibility"**
5. Selecciona **"Make private"**
6. Confirma la acción

## ⚠️ Importante

- ✅ El archivo `.gitignore` está configurado correctamente
- ✅ Los archivos sensibles (`.env`, `local.properties`) NO se subirán
- ✅ Las carpetas de build NO se subirán
- ✅ Los `node_modules` NO se subirán

## 📋 Checklist Antes de Subir

- [x] Archivos innecesarios eliminados
- [x] `.gitignore` actualizado
- [x] `README.md` completo
- [x] Documentación de despliegue incluida
- [ ] Verificar que no hay archivos sensibles
- [ ] Hacer commit inicial
- [ ] Subir a GitHub
- [ ] Hacer repositorio privado

## 🎯 Siguiente Paso: Desplegar en Render

Una vez subido a GitHub, sigue las instrucciones en `RENDER_SETUP.md` para desplegar en Render.

