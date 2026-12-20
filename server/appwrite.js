const axios = require('axios');

// Configuración de Appwrite compartida por todo el servidor.
const ENDPOINT = process.env.APPWRITE_ENDPOINT || 'https://nyc.cloud.appwrite.io/v1';
// Proyecto nuevo de Appwrite. Para volver al anterior, define las variables
// APPWRITE_PROJECT_ID, APPWRITE_DATABASE_ID, APPWRITE_BUCKET_ID y los IDs de
// tablas (ver abajo) con los valores viejos.
const PROJECT_ID = process.env.APPWRITE_PROJECT_ID || '6b285e190003a380b67a';
const DATABASE_ID = process.env.APPWRITE_DATABASE_ID || 'tienda';
const BUCKET_ID = process.env.APPWRITE_BUCKET_ID || 'imagenes';

const TABLAS = {
  productos: process.env.APPWRITE_PRODUCTOS_COLLECTION_ID || 'productos',
  pedidos: process.env.APPWRITE_PEDIDOS_COLLECTION_ID || 'pedidos',
  usuarios: process.env.APPWRITE_USUARIOS_COLLECTION_ID || 'usuarios',
  sesiones: process.env.APPWRITE_SESIONES_COLLECTION_ID || 'sesiones',
  negocios: process.env.APPWRITE_NEGOCIOS_COLLECTION_ID || 'negocios',
  // Tablas del ERP: solo el servidor las toca (con la API key).
  clientes: 'erp_clientes',
  proveedores: 'erp_proveedores',
  ventas: 'erp_ventas',
  compras: 'erp_compras',
  movimientos: 'erp_movimientos',
  gastos: 'erp_gastos',
  cajas: 'erp_cajas',
  pagos: 'erp_pagos',
  empleados: 'erp_empleados',
  auditoria: 'erp_auditoria',
  // Costo de cada producto (id de fila = id del producto). Privado: los
  // clientes pueden leer 'productos', así que el costo no puede vivir ahí.
  costos: 'erp_costos',
  // Lotes con fecha de vencimiento (cantidad que queda de cada lote).
  lotes: 'erp_lotes',
  // Sucursales del negocio (el inventario es uno solo para todas).
  sucursales: 'erp_sucursales',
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
  `${ENDPOINT}/tablesdb/${DATABASE_ID}/tables/${TABLAS[tabla] || tabla}/rows`;

// Constructores de consultas de Appwrite (formato JSON).
const q = {
  equal: (attr, valor) =>
    JSON.stringify({ method: 'equal', attribute: attr, values: [].concat(valor) }),
  gte: (attr, valor) =>
    JSON.stringify({ method: 'greaterThanEqual', attribute: attr, values: [valor] }),
  lte: (attr, valor) =>
    JSON.stringify({ method: 'lessThanEqual', attribute: attr, values: [valor] }),
  orderDesc: (attr) => JSON.stringify({ method: 'orderDesc', attribute: attr }),
  orderAsc: (attr) => JSON.stringify({ method: 'orderAsc', attribute: attr }),
  limit: (n) => JSON.stringify({ method: 'limit', values: [n] }),
  cursorAfter: (id) => JSON.stringify({ method: 'cursorAfter', values: [id] }),
};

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

// Lista filas paginando de 100 en 100 (Appwrite devuelve solo 25 por defecto).
async function listarFilas(tabla, consultas = [], max = 5000) {
  const filas = [];
  let cursor = null;

  while (filas.length < max) {
    const queries = [...consultas, q.limit(100)];
    if (cursor) queries.push(q.cursorAfter(cursor));

    const r = await axios.get(urlFilas(tabla), {
      headers: headersAdmin(),
      params: { queries },
      timeout: 20000,
    });
    const pagina = r.data.rows || [];
    filas.push(...pagina);
    if (pagina.length < 100) break;
    cursor = pagina[pagina.length - 1].$id;
  }

  return filas.slice(0, max);
}

async function crearFila(tabla, data, permissions = [], rowId = 'unique()') {
  const r = await axios.post(
    urlFilas(tabla),
    { rowId, data, permissions },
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

async function eliminarFila(tabla, id) {
  await axios.delete(`${urlFilas(tabla)}/${id}`, {
    headers: headersAdmin(),
    timeout: 15000,
  });
}

// Identifica al usuario a partir del JWT que genera la app con
// account.createJWT(). Appwrite es quien lo valida.
async function usuarioDesdeJwt(jwt) {
  const r = await axios.get(`${ENDPOINT}/account`, {
    headers: { ...headersPublicos, 'X-Appwrite-JWT': jwt },
    timeout: 10000,
  });
  return { id: r.data.$id, nombre: r.data.name || '', email: r.data.email || '' };
}

module.exports = {
  ENDPOINT,
  PROJECT_ID,
  BUCKET_ID,
  DATABASE_ID,
  TABLAS,
  API_KEY,
  ID_VALIDO,
  headersPublicos,
  headersAdmin,
  q,
  obtenerFila,
  listarFilas,
  crearFila,
  actualizarFila,
  eliminarFila,
  usuarioDesdeJwt,
};
