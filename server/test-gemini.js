const axios = require('axios');

const GEMINI_API_KEY = 'AIzaSyDn2kRpdSX4LVJhFPJswD3WoZgwp8lCtbk';
const GEMINI_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta';

async function testGemini() {
  try {
    console.log('Probando API de Gemini...');
    console.log('API Key:', GEMINI_API_KEY.substring(0, 10) + '...');
    
    // Probar con modelos disponibles
    const models = ['gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-flash-latest', 'gemini-pro-latest'];
    
    for (const model of models) {
      console.log(`\nProbando modelo: ${model}`);
      try {
        const response = await axios.post(
          `${GEMINI_BASE_URL}/models/${model}:generateContent?key=${GEMINI_API_KEY}`,
          {
            contents: [
              {
                parts: [
                  { text: 'Di hola' }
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

        console.log('✅ Éxito con', model);
        console.log('Status:', response.status);
        
        if (response.data.candidates && response.data.candidates.length > 0) {
          const text = response.data.candidates[0].content.parts[0].text;
          console.log('📝 Texto de respuesta:', text);
          return; // Salir si funciona
        }
      } catch (error) {
        console.error(`❌ Error con ${model}:`);
        console.error('Status:', error.response?.status);
        console.error('Data:', JSON.stringify(error.response?.data, null, 2));
      }
    }
  } catch (error) {
    console.error('❌ Error general:');
    console.error('Message:', error.message);
  }
}

testGemini();

