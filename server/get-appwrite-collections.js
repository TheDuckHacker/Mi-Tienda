const axios = require('axios');

// Configuración de Appwrite
const APPWRITE_ENDPOINT = 'https://nyc.cloud.appwrite.io/v1';
const APPWRITE_PROJECT_ID = '6929b57900295f4dee43';
const APPWRITE_DATABASE_ID = '6929b7bb002d30d165c6';

// Para obtener las colecciones, necesitamos usar la API REST de Appwrite
// Nota: Esto requiere una API key del servidor o autenticación de usuario
// Por ahora, intentaremos con la API REST pública

async function getCollections() {
  try {
    console.log('🔍 Conectando a Appwrite...\n');
    console.log(`Endpoint: ${APPWRITE_ENDPOINT}`);
    console.log(`Project ID: ${APPWRITE_PROJECT_ID}`);
    console.log(`Database ID: ${APPWRITE_DATABASE_ID}\n`);

    // Intentar obtener las colecciones usando la API REST
    // Nota: Esto requiere autenticación, pero podemos intentar
    const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections`;
    
    console.log('📡 Intentando obtener colecciones...');
    console.log(`URL: ${url}\n`);

    // Sin API key, esto probablemente fallará, pero intentemos
    try {
      const response = await axios.get(url, {
        headers: {
          'X-Appwrite-Project': APPWRITE_PROJECT_ID,
          'Content-Type': 'application/json',
        },
      });

      if (response.data && response.data.collections) {
        console.log('✅ Colecciones encontradas:\n');
        response.data.collections.forEach(collection => {
          console.log(`📦 ${collection.name}`);
          console.log(`   ID: ${collection.$id}`);
          console.log(`   Database ID: ${collection.databaseId}`);
          console.log('');
        });
        return response.data.collections;
      }
    } catch (error) {
      if (error.response) {
        console.log(`❌ Error ${error.response.status}: ${error.response.statusText}`);
        console.log(`Mensaje: ${JSON.stringify(error.response.data, null, 2)}\n`);
        
        if (error.response.status === 401 || error.response.status === 403) {
          console.log('⚠️  Se requiere autenticación para obtener las colecciones.');
          console.log('📋 Para obtener los Collection IDs manualmente:');
          console.log('   1. Ve a: https://cloud.appwrite.io');
          console.log('   2. Inicia sesión en tu cuenta');
          console.log('   3. Ve a: Databases → mi-tienda-db → Collections');
          console.log('   4. Haz clic en cada colección y copia el Collection ID\n');
        }
      } else {
        console.log(`❌ Error de conexión: ${error.message}\n`);
      }
    }

    // Si no podemos obtener las colecciones automáticamente,
    // proporcionar instrucciones manuales
    console.log('📝 INSTRUCCIONES MANUALES:\n');
    console.log('Para obtener los Collection IDs:');
    console.log('1. Ve a: https://cloud.appwrite.io');
    console.log('2. Inicia sesión');
    console.log('3. Ve a: Databases → mi-tienda-db → Collections');
    console.log('4. Para cada colección (usuarios, productos, pedidos):');
    console.log('   - Haz clic en la colección');
    console.log('   - En la página de la colección, verás el "Collection ID"');
    console.log('   - Copia ese ID');
    console.log('5. Actualiza lib/config/appwrite_config.dart con los IDs\n');

    console.log('📋 Estructura esperada en appwrite_config.dart:');
    console.log('```dart');
    console.log('static const String usuariosCollectionId = \'ID_REAL_AQUI\';');
    console.log('static const String productosCollectionId = \'ID_REAL_AQUI\';');
    console.log('static const String pedidosCollectionId = \'ID_REAL_AQUI\';');
    console.log('```\n');

  } catch (error) {
    console.error('❌ Error general:', error.message);
  }
}

// Ejecutar
getCollections();








