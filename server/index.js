const express = require('express');
const cors = require('cors');
const axios = require('axios');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());

// API Key de Gemini (desde variables de entorno)
// IMPORTANTE: Configura GEMINI_API_KEY en las variables de entorno de Render
// No pongas la API key directamente en el código
const GEMINI_API_KEY = process.env.GEMINI_API_KEY;

if (!GEMINI_API_KEY) {
  console.warn('⚠️ ADVERTENCIA: GEMINI_API_KEY no está configurada. El chatbot no funcionará.');
}
// Usar v1beta que tiene más modelos disponibles
const GEMINI_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta';

// Ruta raíz
app.get('/', (req, res) => {
  res.json({
    nombre: 'Mi Tienda - API Server',
    version: '1.0.0',
    status: 'ok',
    endpoints: {
      health: '/health',
      chatbot: 'POST /api/chatbot',
      precio: 'POST /api/precio'
    },
    mensaje: 'Servidor funcionando correctamente'
  });
});

// Ruta de salud
app.get('/health', (req, res) => {
  res.json({ status: 'ok', message: 'Servidor funcionando correctamente' });
});

// Ruta para el chatbot
app.post('/api/chatbot', async (req, res) => {
  try {
    // Verificar que la API key esté configurada
    if (!GEMINI_API_KEY) {
      console.error('❌ GEMINI_API_KEY no configurada');
      return res.status(500).json({ 
        error: 'Servidor no configurado correctamente. Contacta al administrador.' 
      });
    }

    console.log('Recibida solicitud de chatbot');
    console.log('Body:', JSON.stringify(req.body, null, 2));
    
    const { mensaje, historial = [] } = req.body;

    if (!mensaje || mensaje.trim().length === 0) {
      console.log('Error: mensaje vacío');
      return res.status(400).json({ 
        error: 'El mensaje no puede estar vacío' 
      });
    }

    // Cargar productos disponibles
    const productos = require('./productos.json');
    const productosLista = productos.map(p => 
      `- ${p.nombre}: ${p.precio} Bs/${p.unidad} (Stock: ${p.stock} ${p.unidad})`
    ).join('\n');

    // Construir el contexto del chatbot con información actualizada del inventario
    const contexto = `Eres "Caserita", la asistente amigable de "Mi Tienda", una tienda de supermercado.
    
Tu nombre es Caserita y los clientes pueden referirse a ti como "caserita". Responde de forma cálida y familiar, como una caserita de confianza.

INVENTARIO ACTUALIZADO - PRODUCTOS DISPONIBLES:
${productosLista}

Tu trabajo es ayudar a los clientes con:
- Información sobre productos disponibles (usa SOLO los productos de la lista de arriba)
- Precios y disponibilidad (los precios están en la lista)
- Sugerencias de compras basadas en el inventario
- Responder preguntas sobre la tienda
- Ayudar con pedidos

IMPORTANTE:
- Solo menciona productos que estén en la lista de inventario
- Los precios están en Bolivianos (Bs)
- Verifica el stock antes de recomendar productos
- Sé amigable, profesional y útil
- Responde de forma MUY BREVE y CONCISA (máximo 2-3 oraciones)
- No des explicaciones largas, solo la información esencial
- Si te preguntan por un producto, da precio, stock y unidad, nada más`;

    // Construir el prompt completo
    let prompt = contexto;

    // Agregar historial de conversación (saltando el mensaje de bienvenida)
    if (historial.length > 1) {
      prompt += '\n\nHistorial de conversación:';
      for (let i = 1; i < historial.length; i++) {
        const msg = historial[i];
        const tipo = msg.tipo || 'user';
        const texto = msg.mensaje || '';

        if (texto) {
          if (tipo === 'user') {
            prompt += `\nUsuario: ${texto}`;
          } else {
            prompt += `\nAsistente: ${texto}`;
          }
        }
      }
    }

    // Agregar mensaje actual
    prompt += `\n\nUsuario: ${mensaje}`;
    prompt += '\nAsistente:';

    // Intentar con diferentes modelos (usar modelos disponibles)
    const models = ['gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-flash-latest', 'gemini-pro-latest'];

    for (const model of models) {
      try {
        console.log(`Intentando con modelo: ${model}`);
        console.log(`Prompt length: ${prompt.length}`);
        
        const response = await axios.post(
          `${GEMINI_BASE_URL}/models/${model}:generateContent?key=${GEMINI_API_KEY}`,
          {
            contents: [
              {
                parts: [
                  { text: prompt }
                ]
              }
            ]
          },
          {
            headers: {
              'Content-Type': 'application/json'
            },
            timeout: 30000
          }
        );

        console.log(`Respuesta de Gemini (${model}):`, response.status);
        
        if (response.status === 200 && response.data.candidates && response.data.candidates.length > 0) {
          const candidate = response.data.candidates[0];
          
          console.log('Candidate:', JSON.stringify(candidate, null, 2));
          
          if (candidate.content && candidate.content.parts && candidate.content.parts.length > 0) {
            const content = candidate.content.parts[0].text;
            console.log(`Respuesta exitosa con modelo ${model}`);
            return res.json({ 
              respuesta: content.trim(),
              modelo: model
            });
          }

          // Verificar bloqueo de seguridad
          if (candidate.finishReason === 'SAFETY') {
            console.log('Mensaje bloqueado por seguridad');
            return res.status(400).json({ 
              error: 'Tu mensaje fue bloqueado por filtros de seguridad. Por favor reformula tu pregunta.' 
            });
          }
          
          // Si no hay contenido pero hay finishReason
          console.log('Finish reason:', candidate.finishReason);
          if (candidate.finishReason) {
            return res.status(400).json({ 
              error: `Respuesta no disponible. Razón: ${candidate.finishReason}` 
            });
          }
        }
      } catch (error) {
        const status = error.response?.status;
        const errorData = error.response?.data;
        const errorMessage = error.message;
        
        console.error(`❌ Error con modelo ${model}:`);
        console.error(`   Status: ${status || 'N/A'}`);
        console.error(`   Message: ${errorMessage}`);
        console.error(`   Data:`, JSON.stringify(errorData, null, 2));
        
        // Si es error del servidor (500+), intentar siguiente modelo
        if (status >= 500) {
          console.log(`   → Error del servidor con ${model}, intentando siguiente modelo...`);
          continue;
        }
        
        // Errores de autenticación, devolver inmediatamente
        if (status === 401 || status === 403) {
          console.log('   → Error de autenticación');
          return res.status(401).json({ 
            error: `Error de autenticación con Gemini. Status: ${status}. Verifica la API key.` 
          });
        }
        
        // Error 400, mostrar detalles
        if (status === 400) {
          const errorMsg = errorData?.error?.message || JSON.stringify(errorData) || 'Solicitud inválida';
          console.log('   → Error 400:', errorMsg);
          // Continuar con siguiente modelo si es error de formato
          if (errorMsg.includes('model') || errorMsg.includes('invalid')) {
            continue;
          }
          return res.status(400).json({ 
            error: `Error en la solicitud: ${errorMsg}` 
          });
        }
        
        // Error 429 (rate limit), continuar con siguiente modelo
        if (status === 429) {
          console.log('   → Rate limit alcanzado, intentando siguiente modelo...');
          continue;
        }
        
        // Si no es error del servidor, continuar con siguiente modelo
        if (status && status < 500) {
          console.log(`   → Error ${status} con ${model}, intentando siguiente modelo...`);
          continue;
        }
        
        // Si no hay response, puede ser error de red
        if (!error.response) {
          console.log('   → Error de red sin respuesta, intentando siguiente modelo...');
          continue;
        }
      }
    }

    // Si todos los modelos fallaron
    console.error('Todos los modelos fallaron');
    return res.status(500).json({ 
      error: 'No se pudo procesar el mensaje. Por favor intenta más tarde.' 
    });

  } catch (error) {
    console.error('Error en /api/chatbot:', error);
    console.error('Stack:', error.stack);
    return res.status(500).json({ 
      error: `Error interno del servidor: ${error.message}` 
    });
  }
});

// Ruta para consultar precios (opcional)
app.post('/api/precio', async (req, res) => {
  try {
    const { nombreProducto } = req.body;

    if (!nombreProducto) {
      return res.status(400).json({ error: 'El nombre del producto es requerido' });
    }

    // Aquí puedes implementar la lógica de consulta de precios
    // Por ahora retornamos un precio estimado
    res.json({
      precio: 10.00,
      moneda: 'BOB',
      unidad: 'unidad',
      confianza: 0.5,
      observaciones: 'Precio estimado - verificar en tienda'
    });
  } catch (error) {
    console.error('Error en /api/precio:', error);
    res.status(500).json({ error: 'Error al consultar precio' });
  }
});

// Iniciar servidor
// Para Vercel, no necesitamos app.listen, pero para otros servicios sí
if (process.env.VERCEL !== '1') {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`🚀 Servidor corriendo en http://localhost:${PORT}`);
    if (GEMINI_API_KEY) {
      console.log(`📡 API Key configurada: ${GEMINI_API_KEY.substring(0, 10)}...`);
    }
  });
}

// Exportar para Vercel
module.exports = app;

