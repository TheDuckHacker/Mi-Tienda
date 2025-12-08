# 🐌 Solución: Chatbot Tarda en Responder

## 🔍 Problemas Identificados

### 1. Plan Gratuito de Render (Principal Causa)

El plan **gratuito** de Render tiene una limitación importante:
- ⚠️ El servicio "duerme" después de **15 minutos de inactividad**
- ⚠️ La **primera petición** después de dormir tarda **~50 segundos** en despertar
- ⚠️ Esto es normal y esperado en el plan gratuito

### 2. Timeout de Gemini

El código tiene un timeout de 30 segundos para las peticiones a Gemini, lo cual puede ser largo si el servidor está "dormido".

### 3. Múltiples Intentos de Modelos

El código intenta con varios modelos de Gemini (`gemini-2.5-flash`, `gemini-2.0-flash`, etc.), lo que puede aumentar el tiempo de respuesta si el primero falla.

## ✅ Soluciones

### Solución 1: Actualizar a Plan Starter (Recomendado)

El plan **Starter ($7/mes)** elimina el problema del "sueño":
- ✅ El servidor **siempre está activo**
- ✅ Respuestas **inmediatas** (1-3 segundos)
- ✅ Sin demoras de "despertar"

**Cómo actualizar:**
1. Ve a: https://dashboard.render.com/web/srv-d4rhc8ngi27c73fbbmc0
2. Click en **"Settings"**
3. En **"Plan"**, selecciona **"Starter"**
4. Agrega tu método de pago
5. Click **"Save Changes"**

### Solución 2: Mantener el Servidor Activo (Gratis)

Puedes usar un servicio de "ping" para mantener el servidor activo:

**Opción A: UptimeRobot (Gratis)**
1. Ve a: https://uptimerobot.com
2. Crea una cuenta gratuita
3. Agrega un monitor HTTP(S)
4. URL: `https://mi-tienda-ae2j.onrender.com/health`
5. Intervalo: Cada 5 minutos
6. Esto mantendrá el servidor despierto

**Opción B: Cron Job en GitHub Actions**
Crea `.github/workflows/keep-alive.yml`:
```yaml
name: Keep Server Alive

on:
  schedule:
    - cron: '*/5 * * * *'  # Cada 5 minutos
  workflow_dispatch:

jobs:
  ping:
    runs-on: ubuntu-latest
    steps:
      - name: Ping server
        run: |
          curl -f https://mi-tienda-ae2j.onrender.com/health || exit 0
```

### Solución 3: Optimizar el Código del Chatbot

Puedes optimizar el código para reducir el tiempo de respuesta:

1. **Usar solo un modelo** (el más rápido):
```javascript
const models = ['gemini-2.5-flash']; // Solo el más rápido
```

2. **Reducir timeout**:
```javascript
timeout: 15000  // 15 segundos en lugar de 30
```

3. **Agregar caché** para respuestas comunes

### Solución 4: Mostrar Indicador de Carga

Mejora la experiencia del usuario mostrando un indicador mientras espera:

En tu app Flutter, ya deberías tener un indicador de "escribiendo..." que muestra que el chatbot está procesando.

## 📊 Tiempos Esperados

### Plan Gratuito:
- **Primera petición** (servidor dormido): **~50 segundos**
- **Peticiones siguientes** (servidor activo): **3-10 segundos**

### Plan Starter:
- **Todas las peticiones**: **1-5 segundos**

## 🎯 Recomendación

Para **producción**, te recomiendo:
1. ✅ **Actualizar a plan Starter** ($7/mes) - La mejor solución
2. ✅ **O usar UptimeRobot** (gratis) para mantener el servidor activo

Para **desarrollo/pruebas**, el plan gratuito está bien, solo acepta que la primera petición puede tardar ~50 segundos.

## 🔧 Verificar el Estado del Servidor

Puedes verificar si el servidor está activo visitando:
```
https://mi-tienda-ae2j.onrender.com/health
```

Si responde rápido (< 1 segundo), está activo.
Si tarda ~50 segundos, está "dormido" y se está despertando.

## 📝 Nota Importante

El comportamiento de "dormir" es **normal** en el plan gratuito de Render. No es un error, es una limitación del plan. Para eliminar esta limitación, necesitas actualizar a un plan de pago.

---

**¿Quieres que te ayude a configurar UptimeRobot o actualizar el plan?**

