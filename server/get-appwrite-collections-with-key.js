const axios = require('axios');
require('dotenv').config();

// Configuración de Appwrite
const APPWRITE_ENDPOINT = 'https://nyc.cloud.appwrite.io/v1';
const APPWRITE_PROJECT_ID = '6929b579002d30d165c6';
const APPWRITE_DATABASE_ID = '6929b7bb002d30d165c6';

// API Key del servidor (debe estar en .env como APPWRITE_API_KEY)
const APPWRITE_API_KEY = process.env.APPWRITE_API_KEY;

async function getCollections() {
  try {
    console.log('🔍 Conectando a Appwrite con API Key...\n');
    
    if (!APPWRITE_API_KEY) {
      console.log('❌ APPWRITE_API_KEY no está configurada en .env');
      console.log('\n📝 Para obtener una API Key del servidor:');
      console.log('   1. Ve a: https://cloud.appwrite.io');
      console.log('   2. Inicia sesión');
      console.log('   3. Ve a: Settings → API Keys');
      console.log('   4. Crea una nueva API Key con permisos de lectura');
      console.log('   5. Agrega al archivo server/.env:');
      console.log('      APPWRITE_API_KEY=tu_api_key_aqui\n');
      return;
    }

    console.log(`Endpoint: ${APPWRITE_ENDPOINT}`);
    console.log(`Project ID: ${APPWRITE_PROJECT_ID}`);
    console.log(`Database ID: ${APPWRITE_DATABASE_ID}`);
    console.log(`API Key: ${APPWRITE_API_KEY.substring(0, 10)}...\n`);

    const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections`;
    
    console.log('📡 Obteniendo colecciones...\n');

    const response = await axios.get(url, {
      headers: {
        'X-Appwrite-Project': APPWRITE_PROJECT_ID,
        'X-Appwrite-Key': APPWRITE_API_KEY,
        'Content-Type': 'application/json',
      },
    });

    if (response.data && response.data.collections) {
      console.log('✅ Colecciones encontradas:\n');
      
      const collections = response.data.collections;
      const collectionMap = {};
      
      collections.forEach(collection => {
        console.log(`📦 ${collection.name}`);
        console.log(`   ID: ${collection.$id}`);
        console.log(`   Database ID: ${collection.databaseId}`);
        console.log('');
        
        collectionMap[collection.name.toLowerCase()] = collection.$id;
      });

      console.log('\n📋 IDs para actualizar en appwrite_config.dart:\n');
      
      if (collectionMap['usuarios']) {
        console.log(`static const String usuariosCollectionId = '${collectionMap['usuarios']}';`);
      }
      if (collectionMap['productos']) {
        console.log(`static const String productosCollectionId = '${collectionMap['productos']}';`);
      }
      if (collectionMap['pedidos']) {
        console.log(`static const String pedidosCollectionId = '${collectionMap['pedidos']}';`);
      }
      
      console.log('\n✅ Copia estos valores a lib/config/appwrite_config.dart\n');
      
      return collections;
    } else {
      console.log('⚠️  No se encontraron colecciones');
    }

  } catch (error) {
    if (error.response) {
      console.log(`❌ Error ${error.response.status}: ${error.response.statusText}`);
      console.log(`Mensaje: ${JSON.stringify(error.response.data, null, 2)}\n`);
      
      if (error.response.status === 401 || error.response.status === 403) {
        console.log('⚠️  La API Key no tiene los permisos necesarios.');
        console.log('💡 Asegúrate de que la API Key tenga permisos de lectura en Databases.\n');
      }
    } else {
      console.log(`❌ Error de conexión: ${error.message}\n`);
    }
  }
}

// Ejecutar
getCollections();








