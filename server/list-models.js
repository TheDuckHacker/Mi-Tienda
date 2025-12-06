const axios = require('axios');

const GEMINI_API_KEY = 'AIzaSyDn2kRpdSX4LVJhFPJswD3WoZgwp8lCtbk';

async function listModels() {
  try {
    console.log('Listando modelos disponibles...\n');
    
    // Probar diferentes versiones de la API
    const versions = ['v1', 'v1beta'];
    
    for (const version of versions) {
      console.log(`\n=== Probando versión ${version} ===`);
      try {
        const response = await axios.get(
          `https://generativelanguage.googleapis.com/${version}/models?key=${GEMINI_API_KEY}`
        );
        
        if (response.data.models) {
          console.log(`✅ Modelos disponibles en ${version}:`);
          response.data.models.forEach(model => {
            console.log(`  - ${model.name}`);
          });
        }
      } catch (error) {
        console.log(`❌ Error con ${version}:`, error.response?.status, error.response?.data?.error?.message);
      }
    }
  } catch (error) {
    console.error('Error:', error.message);
  }
}

listModels();















