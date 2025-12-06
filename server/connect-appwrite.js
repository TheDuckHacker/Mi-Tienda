const axios = require('axios');
require('dotenv').config();

// Configuración de Appwrite
const APPWRITE_ENDPOINT = 'https://nyc.cloud.appwrite.io/v1';
const APPWRITE_PROJECT_ID = '6929b57900295f4dee43';
const APPWRITE_DATABASE_ID = '6929b7bb002d30d165c6';
const APPWRITE_STORAGE_BUCKET_ID = '6929cb0a0003e85954ee';

console.log('🔗 Conectando a Appwrite...\n');
console.log('📋 Configuración:');
console.log(`   Endpoint: ${APPWRITE_ENDPOINT}`);
console.log(`   Project ID: ${APPWRITE_PROJECT_ID}`);
console.log(`   Database ID: ${APPWRITE_DATABASE_ID}`);
console.log(`   Storage Bucket ID: ${APPWRITE_STORAGE_BUCKET_ID}\n`);

// Intentar diferentes métodos para obtener las colecciones
async function connectToAppwrite() {
  try {
    // Método 1: Intentar con API Key del servidor (si está configurada)
    const APPWRITE_API_KEY = process.env.APPWRITE_API_KEY;
    
    if (APPWRITE_API_KEY) {
      console.log('🔑 Intentando con API Key del servidor...\n');
      
      try {
        const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections`;
        const response = await axios.get(url, {
          headers: {
            'X-Appwrite-Project': APPWRITE_PROJECT_ID,
            'X-Appwrite-Key': APPWRITE_API_KEY,
            'Content-Type': 'application/json',
          },
        });

        if (response.data && response.data.collections) {
          console.log('✅ Colecciones obtenidas exitosamente:\n');
          
          const collections = response.data.collections;
          const collectionMap = {};
          
          collections.forEach(collection => {
            console.log(`📦 ${collection.name}`);
            console.log(`   ID: ${collection.$id}`);
            console.log(`   Database ID: ${collection.databaseId}`);
            console.log('');
            
            collectionMap[collection.name.toLowerCase()] = collection.$id;
          });

          console.log('\n📋 Código para actualizar appwrite_config.dart:\n');
          console.log('```dart');
          if (collectionMap['usuarios']) {
            console.log(`static const String usuariosCollectionId = '${collectionMap['usuarios']}';`);
          }
          if (collectionMap['productos']) {
            console.log(`static const String productosCollectionId = '${collectionMap['productos']}';`);
          }
          if (collectionMap['pedidos']) {
            console.log(`static const String pedidosCollectionId = '${collectionMap['pedidos']}';`);
          }
          console.log('```\n');
          
          return collections;
        }
      } catch (error) {
        if (error.response) {
          console.log(`❌ Error ${error.response.status}: ${error.response.statusText}`);
          if (error.response.status === 401 || error.response.status === 403) {
            console.log('⚠️  La API Key no tiene los permisos necesarios.\n');
          }
        }
      }
    } else {
      console.log('⚠️  No se encontró APPWRITE_API_KEY en .env\n');
    }

    // Método 2: Verificar conexión básica
    console.log('📡 Verificando conexión básica...\n');
    
    try {
      // Intentar acceder al health endpoint
      const healthUrl = `${APPWRITE_ENDPOINT}/health`;
      const healthResponse = await axios.get(healthUrl, { timeout: 5000 });
      console.log('✅ Endpoint responde correctamente');
      console.log(`   Status: ${healthResponse.status}\n`);
    } catch (error) {
      if (error.response) {
        console.log(`✅ Endpoint responde (Status: ${error.response.status})`);
        console.log('   El endpoint está funcionando correctamente\n');
      } else {
        console.log(`❌ Error de conexión: ${error.message}\n`);
      }
    }

    // Método 3: Intentar acceder a colecciones específicas por nombre
    console.log('🔍 Intentando acceder a colecciones por nombre...\n');
    
    const collectionNames = ['usuarios', 'productos', 'pedidos'];
    
    for (const name of collectionNames) {
      try {
        // Intentar obtener información de la colección
        // Nota: Esto probablemente fallará sin autenticación, pero intentemos
        const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections/${name}`;
        const response = await axios.get(url, {
          headers: {
            'X-Appwrite-Project': APPWRITE_PROJECT_ID,
            'Content-Type': 'application/json',
          },
        });
        
        if (response.data && response.data.$id) {
          console.log(`✅ ${name}: ${response.data.$id}`);
        }
      } catch (error) {
        if (error.response && error.response.status === 401) {
          console.log(`⚠️  ${name}: Requiere autenticación`);
        } else if (error.response && error.response.status === 404) {
          console.log(`❌ ${name}: No encontrada (puede que el nombre no sea el ID)`);
        }
      }
    }

    console.log('\n📝 INSTRUCCIONES PARA OBTENER COLLECTION IDs:\n');
    console.log('1. Ve a: https://cloud.appwrite.io');
    console.log('2. Inicia sesión');
    console.log('3. Ve a: Databases → mi-tienda-db → Collections');
    console.log('4. Para cada colección:');
    console.log('   - Haz clic en la colección');
    console.log('   - En la página, verás el "Collection ID"');
    console.log('   - Copia ese ID');
    console.log('5. Actualiza lib/config/appwrite_config.dart\n');
    
    console.log('💡 ALTERNATIVA: Crear una API Key del servidor');
    console.log('   1. Ve a: Settings → API Keys');
    console.log('   2. Crea una nueva API Key con permisos de lectura');
    console.log('   3. Agrega al archivo server/.env:');
    console.log('      APPWRITE_API_KEY=tu_api_key_aqui');
    console.log('   4. Ejecuta este script nuevamente\n');

  } catch (error) {
    console.error('❌ Error general:', error.message);
  }
}

// Ejecutar
connectToAppwrite();








