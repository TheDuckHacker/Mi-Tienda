const axios = require('axios');
require('dotenv').config();

// Configuración de Appwrite
const APPWRITE_ENDPOINT = 'https://nyc.cloud.appwrite.io/v1';
const APPWRITE_PROJECT_ID = '6929b57900295f4dee43';
const APPWRITE_DATABASE_ID = '6929b7bb002d30d165c6';

// API Key del servidor (debe estar en .env como APPWRITE_API_KEY)
const APPWRITE_API_KEY = process.env.APPWRITE_API_KEY || 'standard_d5154d4683d8720361f7fbec684084efc7707d0e4a850361525b5ae178ffd6954633caa4243022e0afd93a9b18a3958d4eb2a966dfd93e12bae824cbf9ece1b8476b6d919a989d9c3570c8f1573c64b469a21219c0189d515318d80db392da224f5564a98ea91973e127565b01c03fa45f7a86d1bb91272ab174bde1fb05d146';

const headers = {
  'X-Appwrite-Project': APPWRITE_PROJECT_ID,
  'X-Appwrite-Key': APPWRITE_API_KEY,
  'Content-Type': 'application/json',
};

// Función para esperar (delay)
const delay = (ms) => new Promise(resolve => setTimeout(resolve, ms));

// Función para crear una colección
async function createCollection(name, permissions) {
  try {
    console.log(`\n📦 Creando colección: ${name}...`);
    
    const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections`;
    
    const response = await axios.post(url, {
      collectionId: 'unique()', // Appwrite generará un ID único
      name: name,
      permissions: permissions,
      documentSecurity: false,
      enabled: true,
    }, { headers });

    console.log(`✅ Colección "${name}" creada exitosamente`);
    console.log(`   ID: ${response.data.$id}`);
    
    // Esperar un poco para que Appwrite procese la colección
    await delay(2000);
    
    return response.data.$id;
  } catch (error) {
    if (error.response) {
      if (error.response.status === 409) {
        console.log(`⚠️  La colección "${name}" ya existe`);
        // Intentar obtener el ID de la colección existente
        try {
          const listUrl = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections`;
          const listResponse = await axios.get(listUrl, { headers });
          const existing = listResponse.data.collections.find(c => c.name === name);
          if (existing) {
            console.log(`   ID existente: ${existing.$id}`);
            return existing.$id;
          }
        } catch (e) {
          console.log(`   ⚠️  No se pudo obtener el ID de la colección existente`);
        }
        return null;
      }
      console.log(`❌ Error ${error.response.status}: ${error.response.statusText}`);
      console.log(`   Mensaje: ${JSON.stringify(error.response.data, null, 2)}`);
    } else {
      console.log(`❌ Error: ${error.message}`);
    }
    return null;
  }
}

// Función para crear un atributo
async function createAttribute(collectionId, attribute) {
  try {
    const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections/${collectionId}/attributes/${attribute.type}`;
    
    await axios.post(url, attribute.data, { headers });
    
    console.log(`   ✅ Atributo "${attribute.data.key}" creado`);
    
    // Esperar a que Appwrite procese el atributo
    await delay(1500);
    
    return true;
  } catch (error) {
    if (error.response) {
      if (error.response.status === 409) {
        console.log(`   ⚠️  Atributo "${attribute.data.key}" ya existe`);
        return true;
      }
      console.log(`   ❌ Error creando atributo "${attribute.data.key}": ${error.response.statusText}`);
    } else {
      console.log(`   ❌ Error: ${error.message}`);
    }
    return false;
  }
}

// Función principal
async function createCollections() {
  console.log('🚀 Creando colecciones en Appwrite...\n');
  console.log(`Endpoint: ${APPWRITE_ENDPOINT}`);
  console.log(`Project ID: ${APPWRITE_PROJECT_ID}`);
  console.log(`Database ID: ${APPWRITE_DATABASE_ID}`);
  console.log(`API Key: ${APPWRITE_API_KEY.substring(0, 20)}...\n`);

  const collectionIds = {};

  // 1. Crear colección USUARIOS
  const usuariosId = await createCollection('usuarios', [
    'read("any")',
    'create("users")',
    'update("users")',
    'delete("users")',
  ]);
  collectionIds.usuarios = usuariosId;

  if (usuariosId) {
    // Crear atributos de usuarios
    console.log('\n📝 Creando atributos para "usuarios"...');
    
    await createAttribute(usuariosId, {
      type: 'string',
      data: { key: 'email', size: 255, required: true, array: false, default: null }
    });
    
    await createAttribute(usuariosId, {
      type: 'string',
      data: { key: 'nombre', size: 255, required: true, array: false, default: null }
    });
    
    await createAttribute(usuariosId, {
      type: 'string',
      data: { key: 'rol', size: 50, required: true, array: false, default: 'invitado' }
    });
    
    await createAttribute(usuariosId, {
      type: 'string',
      data: { key: 'fechaCreacion', size: 255, required: true, array: false, default: null }
    });
  }

  // 2. Crear colección PRODUCTOS
  const productosId = await createCollection('productos', [
    'read("any")',
    'create("users")',
    'update("users")',
    'delete("users")',
  ]);
  collectionIds.productos = productosId;

  if (productosId) {
    // Crear atributos de productos
    console.log('\n📝 Creando atributos para "productos"...');
    
    await createAttribute(productosId, {
      type: 'string',
      data: { key: 'nombre', size: 255, required: true, array: false, default: null }
    });
    
    await createAttribute(productosId, {
      type: 'string',
      data: { key: 'descripcion', size: 500, required: false, array: false, default: null }
    });
    
    await createAttribute(productosId, {
      type: 'double',
      data: { key: 'precio', required: true, array: false, default: 0.0, min: 0 }
    });
    
    await createAttribute(productosId, {
      type: 'integer',
      data: { key: 'stock', required: true, array: false, default: 0, min: 0 }
    });
    
    await createAttribute(productosId, {
      type: 'string',
      data: { key: 'categoria', size: 100, required: true, array: false, default: null }
    });
    
    await createAttribute(productosId, {
      type: 'string',
      data: { key: 'imagen', size: 500, required: false, array: false, default: null }
    });
    
    await createAttribute(productosId, {
      type: 'string',
      data: { key: 'unidad', size: 50, required: true, array: false, default: 'unidad' }
    });
  }

  // 3. Crear colección PEDIDOS
  const pedidosId = await createCollection('pedidos', [
    'read("users")',
    'create("users")',
    'update("users")',
    'delete("users")',
  ]);
  collectionIds.pedidos = pedidosId;

  if (pedidosId) {
    // Crear atributos de pedidos
    console.log('\n📝 Creando atributos para "pedidos"...');
    
    await createAttribute(pedidosId, {
      type: 'string',
      data: { key: 'usuarioId', size: 255, required: true, array: false, default: null }
    });
    
    await createAttribute(pedidosId, {
      type: 'string',
      data: { key: 'items', size: 2000, required: true, array: false, default: null }
    });
    
    await createAttribute(pedidosId, {
      type: 'double',
      data: { key: 'total', required: true, array: false, default: 0.0, min: 0 }
    });
    
    await createAttribute(pedidosId, {
      type: 'string',
      data: { key: 'metodoPago', size: 50, required: true, array: false, default: 'efectivo' }
    });
    
    await createAttribute(pedidosId, {
      type: 'string',
      data: { key: 'estado', size: 50, required: true, array: false, default: 'reservado' }
    });
    
    await createAttribute(pedidosId, {
      type: 'string',
      data: { key: 'fechaCreacion', size: 255, required: true, array: false, default: null }
    });
  }

  // Resumen final
  console.log('\n\n📋 RESUMEN:\n');
  console.log('✅ Colecciones creadas:');
  
  if (collectionIds.usuarios) {
    console.log(`   usuarios: ${collectionIds.usuarios}`);
  }
  if (collectionIds.productos) {
    console.log(`   productos: ${collectionIds.productos}`);
  }
  if (collectionIds.pedidos) {
    console.log(`   pedidos: ${collectionIds.pedidos}`);
  }

  console.log('\n📝 Actualiza lib/config/appwrite_config.dart con estos IDs:\n');
  
  if (collectionIds.usuarios) {
    console.log(`static const String usuariosCollectionId = '${collectionIds.usuarios}';`);
  }
  if (collectionIds.productos) {
    console.log(`static const String productosCollectionId = '${collectionIds.productos}';`);
  }
  if (collectionIds.pedidos) {
    console.log(`static const String pedidosCollectionId = '${collectionIds.pedidos}';`);
  }
  
  console.log('\n✅ ¡Proceso completado!\n');
}

// Ejecutar
createCollections().catch(console.error);

