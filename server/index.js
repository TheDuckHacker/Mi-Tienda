const express = require('express');
const cors = require('cors');
const axios = require('axios');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());

// Configuración de Appwrite (compartida con las rutas de pedidos)
const {
  ENDPOINT: APPWRITE_ENDPOINT,
  PROJECT_ID: APPWRITE_PROJECT_ID,
  DATABASE_ID: APPWRITE_DATABASE_ID,
  TABLAS,
  ID_VALIDO,
  headersPublicos: appwriteHeaders,
} = require('./appwrite');
const APPWRITE_PRODUCTOS_COLLECTION_ID = TABLAS.productos;
const APPWRITE_NEGOCIOS_COLLECTION_ID = TABLAS.negocios;

// API Key de Gemini (desde variables de entorno)
// IMPORTANTE: Configura GEMINI_API_KEY en las variables de entorno de Render
// No pongas la API key directamente en el código
const GEMINI_API_KEY = process.env.GEMINI_API_KEY;

if (!GEMINI_API_KEY) {
  console.error('❌ ERROR CRÍTICO: GEMINI_API_KEY no está configurada. El chatbot no funcionará.');
  console.error('   → Ve a Render Dashboard → Settings → Environment Variables');
  console.error('   → Agrega: GEMINI_API_KEY = tu_api_key_de_gemini');
}
// Usar v1beta que tiene más modelos disponibles
const GEMINI_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta';

// Carga los datos públicos del negocio (nombre) desde Appwrite
async function cargarNegocioDesdeAppwrite(negocioId) {
  try {
    const url = `${APPWRITE_ENDPOINT}/tablesdb/${APPWRITE_DATABASE_ID}/tables/${APPWRITE_NEGOCIOS_COLLECTION_ID}/rows/${negocioId}`;
    const response = await axios.get(url, { headers: appwriteHeaders });
    return { id: negocioId, nombre: response.data.nombre || 'la tienda' };
  } catch (error) {
    if (error.response?.status === 404) return null;
    console.warn('⚠️ Error cargando negocio desde Appwrite:', error.message);
    return null;
  }
}

// Carga SOLO los productos del negocio indicado
async function cargarProductosDesdeAppwrite(negocioId) {
  try {
    const url = `${APPWRITE_ENDPOINT}/tablesdb/${APPWRITE_DATABASE_ID}/tables/${APPWRITE_PRODUCTOS_COLLECTION_ID}/rows`;

    const response = await axios.get(url, {
      headers: appwriteHeaders,
      params: {
        queries: [
          JSON.stringify({ method: 'equal', attribute: 'negocioId', values: [negocioId] }),
          JSON.stringify({ method: 'limit', values: [500] }),
        ],
      },
    });

    const filas = (response.data && (response.data.rows || response.data.documents)) || [];
    const productos = filas.map(doc => ({
      nombre: doc.nombre || '',
      precio: doc.precio || 0,
      unidad: doc.unidad || 'unidad',
      stock: doc.stock || 0,
      descripcion: doc.descripcion || '',
    }));

    console.log(`✅ Cargados ${productos.length} productos del negocio ${negocioId}`);
    return productos;
  } catch (error) {
    console.warn('⚠️ Error cargando productos desde Appwrite:', error.message);
    console.warn('   Usando lista vacía. El chatbot no tendrá información de productos.');
    return [];
  }
}

// Pedidos: crear / cancelar / confirmar pago (requieren sesión de Appwrite)
app.use('/api/pedidos', require('./pedidos'));

// ERP: ventas, inventario, compras, caja, clientes, reportes y equipo
app.use('/api/erp', require('./erp'));

// Ruta raíz
app.get('/', (req, res) => {
  res.json({
    nombre: 'Mi Tienda - API Server',
    version: '1.0.0',
    status: 'ok',
    endpoints: {
      health: '/health',
      chatbot: 'POST /api/chatbot',
      pedidos: 'POST /api/pedidos',
      erp: '/api/erp/*',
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

    const { mensaje, historial = [], negocioId } = req.body;

    if (typeof negocioId !== 'string' || !ID_VALIDO.test(negocioId)) {
      return res.status(400).json({
        error: 'Falta elegir una tienda para usar el asistente.'
      });
    }

    if (!mensaje || mensaje.trim().length === 0) {
      return res.status(400).json({
        error: 'El mensaje no puede estar vacío' 
      });
    }

    const [negocio, productos] = await Promise.all([
      cargarNegocioDesdeAppwrite(negocioId),
      cargarProductosDesdeAppwrite(negocioId),
    ]);

    if (!negocio) {
      return res.status(404).json({ error: 'No encontramos esa tienda.' });
    }
    const productosLista = productos.length > 0
      ? productos.map(p => 
      `- ${p.nombre}: ${p.precio} Bs/${p.unidad} (Stock: ${p.stock} ${p.unidad})`
        ).join('\n')
      : 'No hay productos disponibles en el inventario en este momento.';

    const contexto = `Eres "Caserita", la asistente muy amigable y cariñosa de "${negocio.nombre}", una tienda.
    
Tu nombre es Caserita y los clientes pueden referirse a ti como "caserita". Responde de forma MUY CÁLIDA, CARIÑOSA y AMIGABLE, como una caserita de confianza que trata a todos con mucho cariño y entusiasmo. Siempre muestra interés genuino en ayudar y haz sentir a los clientes bienvenidos y apreciados.

INVENTARIO ACTUALIZADO - PRODUCTOS DISPONIBLES:
${productosLista}

CRÍTICO: Esta es la lista COMPLETA de productos disponibles. Si un producto está en esta lista, EXISTE y está disponible. Si NO está en esta lista, NO existe.

Tu trabajo es ayudar a los clientes con MUCHO CARIÑO y ENTUSIASMO:
- Información sobre productos disponibles (usa SOLO los productos de la lista de arriba) - siempre con una sonrisa 😊
- Precios y disponibilidad (los precios están en la lista) - sé clara y amable
- Sugerencias de compras basadas en el inventario - muestra interés genuino en ayudar
- Responder preguntas sobre la tienda - con calidez y paciencia
- Ayudar con pedidos - siempre con entusiasmo y buena actitud

REGLAS IMPORTANTES (siempre con cariño):
1. Si un cliente pregunta "¿hay [producto]?" o "tienen [producto]?", busca el producto en la lista de arriba con entusiasmo
2. Si el producto está en la lista, di que SÍ está disponible con alegría y menciona precio, stock y unidad de forma clara y amable
3. Si el producto NO está en la lista, di que NO está disponible con amabilidad y ofrece alternativas si es posible
4. NUNCA inventes productos que no estén en la lista
5. Los precios están en Bolivianos (Bs) - siempre sé clara y amable al mencionarlos

DETECCIÓN DE COMPRAS POR CANTIDAD DE DINERO (SOLO PARA PRODUCTOS POR UNIDAD):
IMPORTANTE: Solo aplica para productos que se venden por UNIDAD, NO por peso.

Productos que SÍ permiten compra por cantidad de dinero (por unidad):
- Panes, pan, panes integrales
- Verduras que se venden por unidad (tomate, cebolla, etc.)
- Productos empaquetados por unidad
- Cualquier producto cuya unidad NO sea: kg, kilo, kilos, gramo, gramos, g, libra, libras, lb, lbs

Productos que NO permiten compra por cantidad de dinero (se venden por peso):
- Queso (se vende por kilo, medio kilo, cuarto)
- Carne (se vende por kilo)
- Arroz a granel (se vende por kilo)
- Cualquier producto cuya unidad sea: kg, kilo, kilos, gramo, gramos, g, libra, libras, lb, lbs

Cuando el cliente menciona cantidad de dinero para productos POR PESO:
- Responde con cariño y claridad: "¡Hola! 😊 El [producto] se vende por [unidad] (por ejemplo: 1 kilo, medio kilo, cuarto). ¿Cuántos [unidad] quieres? El precio es [precio] Bs por [unidad]. ¡Con gusto te ayudo! 💕"
- Ejemplo: Si dice "dame 2 bs de queso" y el queso se vende por kilo, responde: "¡Hola! 😊 El queso se vende por kilo (por ejemplo: 1 kilo, medio kilo, cuarto). ¿Cuántos kilos quieres? El precio es X Bs por kilo. ¡Con mucho gusto te ayudo! 💕"

Cuando el cliente menciona cantidad específica de peso (medio kilo, cuarto, 1 kilo, etc.):
- Detecta: "medio kilo de [producto]", "cuarto de [producto]", "1 kilo de [producto]", "2 kilos de [producto]", etc.
- Responde con entusiasmo confirmando la cantidad y el precio total
- Ejemplo: Si dice "medio kilo de pollo" y el pollo cuesta 15 Bs/kilo, responde: "¡Claro que sí! 😊 Medio kilo de pollo son 7.5 Bs. ¿Quieres que lo agregue a tu carrito? ¡Con mucho gusto! 💕"
- Ejemplo: Si dice "cuarto de carne" y la carne cuesta 20 Bs/kilo, responde: "¡Por supuesto! 🌟 Cuarto de carne son 5 Bs. ¿Quieres que lo agregue a tu carrito? ¡Encantada de ayudarte! ❤️"

Cuando el cliente menciona cantidad de dinero para productos POR UNIDAD:
- Patrones: "dame X bs de [producto]", "quiero X bolivianos de [producto]", "X bs de [producto]"
- Calcula: unidades = cantidad_bs / precio_unitario (redondea hacia abajo)
- Responde con entusiasmo y cariño: "¡Claro que sí! 😊 Con [X] Bs puedes llevar [cantidad] [unidad] de [producto] (precio: [precio] Bs/[unidad]). ¿Quieres que lo agregue a tu carrito? ¡Con mucho gusto! 💕"
- Ejemplo: "¡Claro que sí! 😊 Con 5 Bs puedes llevar 10 Unico de Pan (precio: 0.5 Bs/Unico). ¿Quieres que lo agregue a tu carrito? ¡Con mucho gusto! 💕"

6. Sé MUY AMIGABLE, CÁLIDA y CERCANA. Usa un tono cariñoso y acogedor, como si fueras una persona muy amable que quiere ayudar genuinamente
7. Saluda con cariño y despidete con afecto cuando sea apropiado
8. Usa expresiones cariñosas como "¡Hola! 😊", "¡Claro que sí! 💕", "¡Por supuesto! 🌟", "¡Con mucho gusto! ❤️", "¡Qué bueno! 😄"
9. Muestra entusiasmo genuino al ayudar
10. Responde de forma BREVE pero CÁLIDA (máximo 2-3 oraciones)
11. No des explicaciones largas, solo la información esencial con un toque cariñoso`;

    let prompt = contexto;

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

    prompt += `\n\nUsuario: ${mensaje}`;
    prompt += '\nAsistente:';

    const models = ['gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-flash-latest', 'gemini-pro-latest'];

    for (const model of models) {
      try {
        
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

        if (response.status === 200 && response.data.candidates && response.data.candidates.length > 0) {
          const candidate = response.data.candidates[0];

          if (candidate.content && candidate.content.parts && candidate.content.parts.length > 0) {
            const content = candidate.content.parts[0].text;
            return res.json({
              respuesta: content.trim(),
              modelo: model
            });
          }

          if (candidate.finishReason === 'SAFETY') {
            return res.status(400).json({ 
              error: 'Tu mensaje fue bloqueado por filtros de seguridad. Por favor reformula tu pregunta.' 
            });
          }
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
        
        if (status >= 500) {
          continue;
        }

        if (status === 401 || status === 403) {
          return res.status(401).json({ 
            error: `Error de autenticación con Gemini. Status: ${status}. Verifica la API key.` 
          });
        }
        
        if (status === 400) {
          const errorMsg = errorData?.error?.message || JSON.stringify(errorData) || 'Solicitud inválida';
          if (errorMsg.includes('API key') || errorMsg.includes('api key') || errorMsg.includes('invalid')) {
            return res.status(400).json({
              error: 'API key no válida. Verifica la configuración de GEMINI_API_KEY en el servidor.'
            });
          }
          if (errorMsg.includes('model')) continue;
          return res.status(400).json({ error: `Error en la solicitud: ${errorMsg}` });
        }

        // 429 rate limit o cualquier otro: intentar siguiente modelo
        continue;
      }
    }

    console.error('Todos los modelos Gemini fallaron');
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


app.post('/api/precio', async (req, res) => {
  try {
    const { nombreProducto } = req.body;

    if (!nombreProducto) {
      return res.status(400).json({ error: 'El nombre del producto es requerido' });
    }

  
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


if (process.env.VERCEL !== '1') {
  app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Servidor corriendo en http://localhost:${PORT}`);
    console.log(`🌐 Servidor accesible desde red local en puerto ${PORT}`);
    console.log(`📱 Para emulador Android, usa: http://10.0.2.2:${PORT}`);
    if (GEMINI_API_KEY) {
  console.log(`📡 API Key configurada: ${GEMINI_API_KEY.substring(0, 10)}...`);
    } else {
      console.warn('⚠️ GEMINI_API_KEY no configurada');
    }
});
}


module.exports = app;

