const axios = require('axios');
require('dotenv').config();

// Configuración de Appwrite
const APPWRITE_ENDPOINT = 'https://nyc.cloud.appwrite.io/v1';
const APPWRITE_PROJECT_ID = '6929b57900295f4dee43';
const APPWRITE_DATABASE_ID = '6929b7bb002d30d165c6';
const APPWRITE_API_KEY = process.env.APPWRITE_API_KEY || 'standard_d5154d4683d8720361f7fbec684084efc7707d0e4a850361525b5ae178ffd6954633caa4243022e0afd93a9b18a3958d4eb2a966dfd93e12bae824cbf9ece1b8476b6d919a989d9c3570c8f1573c64b469a21219c0189d515318d80db392da224f5564a98ea91973e127565b01c03fa45f7a86d1bb91272ab174bde1fb05d146';

const headers = {
  'X-Appwrite-Project': APPWRITE_PROJECT_ID,
  'X-Appwrite-Key': APPWRITE_API_KEY,
  'Content-Type': 'application/json',
};

const delay = (ms) => new Promise(resolve => setTimeout(resolve, ms));


const COLLECTION_IDS = {
  usuarios: '692f301e48db6e88ae23',
  productos: '692f3025f1db0296857b',
  pedidos: '692f302fc0775e183b7f',
};

async function createAttribute(collectionId, attribute) {
  try {
    const url = `${APPWRITE_ENDPOINT}/databases/${APPWRITE_DATABASE_ID}/collections/${collectionId}/attributes/${attribute.type}`;
    
    await axios.post(url, attribute.data, { headers });
    
    console.log(`   ✅ Atributo"${attribute.data.key}" creado`);
    await delay(2000); 
    return true;
  } catch (error) {
    if (error.response) {
      if (error.response.status === 409) {
        console.log(`   ⚠️  Atributo "${attribute.data.key}" ya existe`);
        return true;
      }
      console.log(`   ❌ Error creando "${attribute.data.key}": ${error.response.status} - ${JSON.stringify(error.response.data)}`);
    } else {
      console.log(`   ❌ Error: ${error.message}`);
    }
    return false;
  }
}

async function fixAttributes() {
  console.log('🔧 Agregando atributos faltantes...\n');

  
  console.log('📝 Agregando atributos a "usuarios"...');
  await createAttribute(COLLECTION_IDS.usuarios, {
    type: 'string',
    data: { 
      key: 'rol', 
      size: 50, 
      required: true, 
      array: false
      
    }
  });

  
  console.log('\n📝 Agregando atributos a "productos"...');
  await createAttribute(COLLECTION_IDS.productos, {
    type: 'float',
    data: { 
      key: 'precio', 
      required: true, 
      array: false,
      min: 0
    }
  });

  await createAttribute(COLLECTION_IDS.productos, {
    type: 'integer',
    data: { 
      key: 'stock', 
      required: true, 
      array: false,
      min: 0
    }
  });

  await createAttribute(COLLECTION_IDS.productos, {
    type: 'string',
    data: { 
      key: 'unidad', 
      size: 50, 
      required: true, 
      array: false
    }
  });

  
  console.log('\n📝 Agregando atributos a "pedidos"...');
  await createAttribute(COLLECTION_IDS.pedidos, {
    type: 'float',
    data: { 
      key: 'total', 
      required: true, 
      array: false,
      min: 0
    }
  });

  await createAttribute(COLLECTION_IDS.pedidos, {
    type: 'string',
    data: { 
      key: 'metodoPago', 
      size: 50, 
      required: true, 
      array: false
    }
  });

  await createAttribute(COLLECTION_IDS.pedidos, {
    type: 'string',
    data: { 
      key: 'estado', 
      size: 50, 
      required: true, 
      array: false
    }
  });

  console.log('\n✅ Proceso completado!\n');
  console.log('💡 Si algunos atributos fallaron, créalos manualmente desde Appwrite Console:');
  console.log('   https://cloud.appwrite.io → Databases → mi-tienda-db → Collections\n');
}

fixAttributes().catch(console.error);

