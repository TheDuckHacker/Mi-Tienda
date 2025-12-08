# Configuración de Sesiones de Usuarios

Este documento explica cómo configurar la colección de sesiones en Appwrite para rastrear las conexiones de usuarios.

## 📋 Pasos para Configurar

### 1. Crear la Colección de Sesiones en Appwrite

1. Ve a tu consola de Appwrite: https://cloud.appwrite.io
2. Selecciona tu proyecto
3. Ve a **Databases** > Selecciona tu base de datos
4. Haz clic en **Create Collection**
5. Nombre de la colección: `sesiones`
6. Copia el **Collection ID** generado

### 2. Configurar los Atributos de la Colección

Agrega los siguientes atributos a la colección `sesiones`:

#### Atributo: `usuarioId`
- **Tipo**: String
- **Tamaño**: 36
- **Requerido**: Sí
- **Array**: No

#### Atributo: `fechaInicio`
- **Tipo**: DateTime
- **Requerido**: Sí
- **Array**: No

#### Atributo: `fechaFin`
- **Tipo**: DateTime
- **Requerido**: No
- **Array**: No

#### Atributo: `tipoSesion`
- **Tipo**: String
- **Tamaño**: 20
- **Requerido**: Sí
- **Array**: No
- **Valores permitidos**: `email`, `anonimo`

#### Atributo: `activa`
- **Tipo**: Boolean
- **Requerido**: Sí
- **Valor por defecto**: `true`
- **Array**: No

### 3. Configurar Índices

Crea los siguientes índices para mejorar el rendimiento:

1. **Índice 1**:
   - Atributo: `usuarioId`
   - Tipo: Key
   - Orden: ASC

2. **Índice 2**:
   - Atributo: `fechaInicio`
   - Tipo: Key
   - Orden: DESC

3. **Índice 3**:
   - Atributo: `activa`
   - Tipo: Key
   - Orden: ASC

4. **Índice Compuesto**:
   - Atributos: `usuarioId`, `fechaInicio`
   - Tipo: Key
   - Orden: ASC, DESC

### 4. Configurar Permisos

Configura los permisos de la colección:

- **Read**: 
  - `users` (todos los usuarios autenticados pueden leer sus propias sesiones)
  - `role:admin` (los administradores pueden leer todas las sesiones)

- **Create**:
  - `users` (todos los usuarios pueden crear sesiones)

- **Update**:
  - `users` (los usuarios pueden actualizar sus propias sesiones)
  - `role:admin` (los administradores pueden actualizar todas las sesiones)

- **Delete**:
  - `role:admin` (solo los administradores pueden eliminar sesiones)

### 5. Actualizar el ID de la Colección en el Código

1. Abre el archivo `lib/config/appwrite_config.dart`
2. Reemplaza el valor de `sesionesCollectionId` con el ID que copiaste:

```dart
static const String sesionesCollectionId = 'TU_COLLECTION_ID_AQUI';
```

## ✅ Verificación

Una vez configurado, la aplicación debería:

1. ✅ Registrar automáticamente cada inicio de sesión
2. ✅ Cerrar sesiones cuando el usuario cierra sesión
3. ✅ Mostrar estadísticas de conexiones en la pantalla de gestión de usuarios
4. ✅ Permitir filtrar usuarios por conexión (Conectados, Últimas 24h, Últimos 7d)

## 🔍 Funcionalidades Disponibles

### Para Administradores

- **Ver usuarios conectados**: Filtro "Conectados" muestra usuarios con sesiones activas
- **Ver actividad reciente**: Filtros "Últimas 24h" y "Últimos 7d" muestran usuarios que se conectaron en esos períodos
- **Estadísticas por usuario**: Cada usuario muestra:
  - Estado de conexión (conectado/desconectado)
  - Última conexión
  - Total de sesiones
  - Sesiones en los últimos 7 días

### Estadísticas Generales

En la parte superior de la pantalla de usuarios, verás:
- **Total**: Total de usuarios según los filtros aplicados
- **Conectados**: Usuarios con sesiones activas
- **Últimas 24h**: Usuarios que se conectaron en las últimas 24 horas

## 📝 Notas

- Las sesiones se registran automáticamente cuando un usuario inicia sesión
- Las sesiones se cierran automáticamente cuando un usuario cierra sesión
- Las sesiones anónimas también se registran
- Los datos de sesión se mantienen para análisis histórico

