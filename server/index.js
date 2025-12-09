const express = require('express');
const cors = require('cors');
const axios = require('axios');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());

// Configuración de Appwrite
const APPWRITE_ENDPOINT = 'https://nyc.cloud.appwrite.io/v1';
const APPWRITE_PROJECT_ID = '6929b57900295f4dee43';
const APPWRITE_DATABASE_ID = '6929b7bb002d30d165c6';
const APPWRITE_PRODUCTOS_COLLECTION_ID = '692f3025f1db0296857b';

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

// Función para cargar productos desde Appwrite
async function cargarProductosDesdeAppwrite() {
  try {
    const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections/${APPWRITE_PRODUCTOS_COLLECTION_ID}/documents`;
    
    const response = await axios.get(url, {
      headers: {
        'X-Appwrite-Project': APPWRITE_PROJECT_ID,
        'Content-Type': 'application/json',
      },
    });

    if (response.data && response.data.documents) {
      const productos = response.data.documents.map(doc => ({
        nombre: doc.nombre || '',
        precio: doc.precio || 0,
        unidad: doc.unidad || 'unidad',
        stock: doc.stock || 0,
        descripcion: doc.descripcion || '',
      }));
      
      console.log(`✅ Cargados ${productos.length} productos desde Appwrite`);
      return productos;
    }
    
    return [];
  } catch (error) {
    console.warn('⚠️ Error cargando productos desde Appwrite:', error.message);
    console.warn('   Usando lista vacía. El chatbot no tendrá información de productos.');
    return [];
  }
}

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

    console.log('📥 Recibida solicitud de chatbot');
    console.log('📥 Body:', JSON.stringify(req.body, null, 2));
    console.log('📥 Headers:', JSON.stringify(req.headers, null, 2));
    
    const { mensaje, historial = [] } = req.body;

    if (!mensaje || mensaje.trim().length === 0) {
      console.log('Error: mensaje vacío');
      return res.status(400).json({ 
        error: 'El mensaje no puede estar vacío' 
      });
    }

    // Cargar productos disponibles desde Appwrite
    console.log('📦 Cargando productos desde Appwrite...');
    const productos = await cargarProductosDesdeAppwrite();
    console.log(`📦 Productos cargados: ${JSON.stringify(productos, null, 2)}`);
    
    const productosLista = productos.length > 0
      ? productos.map(p => 
      `- ${p.nombre}: ${p.precio} Bs/${p.unidad} (Stock: ${p.stock} ${p.unidad})`
        ).join('\n')
      : 'No hay productos disponibles en el inventario en este momento.';
    
    console.log(`📋 Lista de productos para el chatbot:\n${productosLista}`);

    // Construir el contexto del chatbot con información actualizada del inventario
    const contexto = `Eres "Caserita", la asistente muy amigable y cariñosa de "Mi Tienda", una tienda de supermercado.
    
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
          
          // Si es error de API key, dar mensaje más claro
          if (errorMsg.includes('API key') || errorMsg.includes('api key') || errorMsg.includes('invalid')) {
            console.error('❌ ERROR: API key de Gemini inválida o no configurada');
            console.error('   → Verifica GEMINI_API_KEY en Render Dashboard → Environment Variables');
            return res.status(400).json({ 
              error: 'Error en la solicitud: API key no válida. Por favor, verifica la configuración de GEMINI_API_KEY en el servidor.' 
            });
          }
          
          // Continuar con siguiente modelo si es error de formato
          if (errorMsg.includes('model')) {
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
    console.log(`🌐 Servidor accesible desde red local en puerto ${PORT}`);
    console.log(`📱 Para emulador Android, usa: http://10.0.2.2:${PORT}`);
    if (GEMINI_API_KEY) {
  console.log(`📡 API Key configurada: ${GEMINI_API_KEY.substring(0, 10)}...`);
    } else {
      console.warn('⚠️ GEMINI_API_KEY no configurada');
    }
});
}

// Exportar para Vercel
module.exports = app;

