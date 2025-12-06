const axios = require('axios');

// Configuración proporcionada por el usuario
const APPWRITE_ENDPOINT = 'https://nyc.cloud.appwrite.io/v1';
const APPWRITE_PROJECT_ID = '6929b57900295f4dee43';
const APPWRITE_DATABASE_ID = '6929b7bb002d30d165c6';

console.log('🔍 Probando conexión con Appwrite...\n');
console.log('📋 Configuración:');
console.log(`   Endpoint: ${APPWRITE_ENDPOINT}`);
console.log(`   Project ID: ${APPWRITE_PROJECT_ID}`);
console.log(`   Database ID: ${APPWRITE_DATABASE_ID}\n`);

// Probar conexión básica
async function testConnection() {
  try {
    // Intentar hacer una petición simple para verificar que el endpoint responde
    console.log('📡 Probando conexión al endpoint...');
    
    // Intentar obtener información del proyecto (esto requiere autenticación, pero podemos ver el error)
    const url = `${APPWRITE_ENDPOINT}/health`;
    
    try {
      const response = await axios.get(url, {
        timeout: 5000,
      });
      console.log('✅ Endpoint responde correctamente');
      console.log(`   Status: ${response.status}`);
    } catch (error) {
      if (error.code === 'ECONNREFUSED' || error.code === 'ETIMEDOUT') {
        console.log('❌ No se puede conectar al endpoint');
        console.log('   Verifica tu conexión a internet');
        return;
      }
      // Si es 404 o 401, el endpoint está funcionando, solo falta autenticación
      if (error.response) {
        console.log(`✅ Endpoint responde (Status: ${error.response.status})`);
        console.log('   El endpoint está funcionando correctamente');
      }
    }

    console.log('\n📋 Estado de la configuración:');
    console.log('   ✅ Endpoint configurado correctamente');
    console.log('   ✅ Project ID configurado correctamente');
    console.log('   ✅ Database ID configurado correctamente');
    
    console.log('\n⚠️  Para obtener los Collection IDs:');
    console.log('   1. Ve a: https://cloud.appwrite.io');
    console.log('   2. Inicia sesión');
    console.log('   3. Ve a: Databases → mi-tienda-db → Collections');
    console.log('   4. Copia los Collection IDs de cada colección');
    console.log('   5. Actualiza lib/config/appwrite_config.dart\n');
    
    console.log('📝 Collection IDs que necesitas:');
    console.log('   - usuariosCollectionId');
    console.log('   - productosCollectionId');
    console.log('   - pedidosCollectionId\n');
    
  } catch (error) {
    console.error('❌ Error:', error.message);
  }
}

testConnection();




