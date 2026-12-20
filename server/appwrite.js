const axios = require('axios');

// Configuración de Appwrite compartida por todo el servidor.
const ENDPOINT = process.env.APPWRITE_ENDPOINT || 'https://nyc.cloud.appwrite.io/v1';
const PROJECT_ID = '6929b57900295f4dee43';
const DATABASE_ID = '6929b7bb002d30d165c6';

const TABLAS = {
  productos: '692f3025f1db0296857b',
  pedidos: '692f302fc0775e183b7f',
  negocios: process.env.APPWRITE_NEGOCIOS_COLLECTION_ID || 'negocios',
};

// API key de Appwrite con permisos de lectura/escritura sobre filas.
// Solo el servidor la conoce: nunca debe ir en la app.
const API_KEY = process.env.APPWRITE_API_KEY;

const ID_VALIDO = /^[a-zA-Z0-9][a-zA-Z0-9._-]{0,35}$/;

const headersPublicos = {
  'X-Appwrite-Project': PROJECT_ID,
  'Content-Type': 'application/json',
};

const headersAdmin = () => ({ ...headersPublicos, 'X-Appwrite-Key': API_KEY });

const urlFilas = (tabla) =>
  `${ENDPOINT}/tablesdb/${DATABASE_ID}/tables/${TABLAS[tabla]}/rows`;

// Lee una fila con la API key (ignora permisos). Devuelve null si no existe.
async function obtenerFila(tabla, id) {
  try {
    const r = await axios.get(`${urlFilas(tabla)}/${id}`, {
      headers: headersAdmin(),
      timeout: 15000,
    });
    return r.data;
  } catch (e) {
    if (e.response?.status === 404) return null;
    throw e;
  }
}

async function crearFila(tabla, data, permissions) {
  const r = await axios.post(
    urlFilas(tabla),
    { rowId: 'unique()', data, permissions },
    { headers: headersAdmin(), timeout: 15000 }
  );
  return r.data;
}

async function actualizarFila(tabla, id, data) {
  const r = await axios.patch(
    `${urlFilas(tabla)}/${id}`,
    { data },
    { headers: headersAdmin(), timeout: 15000 }
  );
  return r.data;
}

// Identifica al usuario a partir del JWT que genera la app con
// account.createJWT(). Appwrite es quien lo valida.
async function usuarioDesdeJwt(jwt) {
  const r = await axios.get(`${ENDPOINT}/account`, {
    headers: { ...headersPublicos, 'X-Appwrite-JWT': jwt },
    timeout: 10000,
  });
  return { id: r.data.$id, nombre: r.data.name || '' };
}

module.exports = {
  ENDPOINT,
  PROJECT_ID,
  DATABASE_ID,
  TABLAS,
  API_KEY,
  ID_VALIDO,
  headersPublicos,
  obtenerFila,
  crearFila,
  actualizarFila,
  usuarioDesdeJwt,
};
