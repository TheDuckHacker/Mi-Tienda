#!/usr/bin/env node
/**
 * Crea (o completa) el esquema de Appwrite que necesita la app:
 * la tabla de negocios, las tablas del ERP y las columnas/índices nuevos
 * de productos, pedidos y usuarios. Es idempotente: puedes ejecutarlo varias
 * veces y solo crea lo que falte.
 *
 * Uso (desde la carpeta server):
 *   APPWRITE_API_KEY=tu_clave node scripts/setup_appwrite.js
 *   APPWRITE_API_KEY=tu_clave node scripts/setup_appwrite.js --bloquear-pedidos
 *   node scripts/setup_appwrite.js --ver        (solo muestra qué haría)
 *
 * La API key necesita permisos de escritura sobre bases de datos / tablas,
 * columnas e índices (además de filas, que ya usa el servidor).
 *
 * --borrar-costo-publico  elimina la columna antigua "costo" de productos una vez
 *                     migrados los costos a la tabla privada erp_costos.
 *
 * --bloquear-pedidos  quita los permisos a nivel de tabla de "pedidos" y deja
 *                     la seguridad por fila activada. Es lo que aísla los
 *                     pedidos entre tiendas. Hazlo cuando ya uses el servidor
 *                     para crear pedidos.
 */
const axios = require('axios');
const { ENDPOINT, PROJECT_ID, DATABASE_ID, BUCKET_ID, TABLAS, API_KEY, headersAdmin, listarFilas, obtenerFila, crearFila, actualizarFila } = require('../appwrite');

const SOLO_VER = process.argv.includes('--ver');
const BLOQUEAR_PEDIDOS = process.argv.includes('--bloquear-pedidos');
const BORRAR_COSTO_PUBLICO = process.argv.includes('--borrar-costo-publico');

// Tipos de columna
const s = (key, size = 100, required = false) => ({ tipo: 'string', key, size, required });
const f = (key) => ({ tipo: 'float', key, required: false });
const i = (key) => ({ tipo: 'integer', key, required: false });
const b = (key, def) => ({ tipo: 'boolean', key, required: false, default: def });

const NEGOCIO_ID = s('negocioId', 36, false);

// `nueva: true` → se crea la tabla; si no, solo se completan columnas e índices.
const ESQUEMA = [
  {
    id: TABLAS.negocios, nombre: 'negocios', nueva: true, permisos: ['create("users")'], rowSecurity: true,
    columnas: [s('nombre', 100, true), s('codigo', 12, true), s('duenoId', 36, true), s('fechaCreacion', 40), i('ultimaVenta')],
    indices: [{ cols: ['codigo'], tipo: 'unique' }, { cols: ['duenoId'] }],
  },
  // Tablas base de la app. En un proyecto nuevo se crean completas; en uno que
  // ya las tiene solo se completan las columnas e índices que falten.
  {
    id: TABLAS.productos, nombre: 'productos', nueva: true, permisos: ['create("users")'], rowSecurity: true,
    columnas: [
      NEGOCIO_ID, s('nombre', 150, true), s('descripcion', 1000), f('precio'), s('imagen', 500), s('categoria', 100),
      i('stock'), s('unidad', 30), i('stockMinimo'), s('codigoBarras', 64), f('precioMayor'), i('cantidadMayor'),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['codigoBarras'] }],
  },
  {
    // Los pedidos solo los crea el servidor (con la API key); cada fila lleva sus permisos.
    id: TABLAS.pedidos, nombre: 'pedidos', nueva: true, permisos: [], rowSecurity: true,
    columnas: [
      NEGOCIO_ID, s('items', 100000), f('total'), s('metodoPago', 20), s('estado', 20), s('fechaCreacion', 40),
      s('fechaLimiteRecogida', 40), s('clienteNombre', 100), s('clienteTelefono', 30), s('usuarioId', 36),
      b('pagoConfirmado', false), s('fechaConfirmacionPago', 40), b('pagoVerificadoPorAdmin', false),
      s('fechaVerificacionAdmin', 40), s('observacionesPago', 500),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['usuarioId'] }],
  },
  {
    id: TABLAS.usuarios, nombre: 'usuarios', nueva: true, permisos: ['create("users")'], rowSecurity: true,
    columnas: [NEGOCIO_ID, s('email', 150), s('nombre', 100), s('rol', 20), s('fechaCreacion', 40)],
    indices: [{ cols: ['negocioId'] }],
  },
  {
    id: TABLAS.sesiones, nombre: 'sesiones', nueva: true, permisos: ['create("users")'], rowSecurity: true,
    columnas: [s('usuarioId', 36, true), s('fechaInicio', 40), s('fechaFin', 40), s('tipoSesion', 20), b('activa', true)],
    indices: [{ cols: ['usuarioId'] }],
  },

  {
    id: TABLAS.clientes, nombre: 'ERP clientes', nueva: true,
    columnas: [s('negocioId', 36, true), s('nombre', 100, true), s('telefono', 30), s('direccion', 200), f('saldo'), s('fechaCreacion', 40)],
    indices: [{ cols: ['negocioId'] }, { cols: ['nombre'] }],
  },
  {
    id: TABLAS.proveedores, nombre: 'ERP proveedores', nueva: true,
    columnas: [s('negocioId', 36, true), s('nombre', 100, true), s('telefono', 30), s('direccion', 200), f('saldo'), s('fechaCreacion', 40)],
    indices: [{ cols: ['negocioId'] }, { cols: ['nombre'] }],
  },
  {
    id: TABLAS.ventas, nombre: 'ERP ventas', nueva: true,
    columnas: [
      s('negocioId', 36, true), s('sucursalId', 36), i('numero'), s('fecha', 40), s('items', 100000), f('subtotal'), f('descuento'), f('total'),
      f('costoTotal'), s('metodoPago', 20), s('clienteId', 36), s('clienteNombre', 100), s('usuarioId', 36),
      s('vendedorNombre', 100), s('cajaId', 36), s('estado', 20), f('pagado'), f('saldo'), s('refCliente', 64),
      s('origen', 20), s('pedidoId', 36), s('nota', 200), s('anuladaPor', 36), s('fechaAnulacion', 40),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['fecha'] }, { cols: ['refCliente'] }, { cols: ['cajaId'] }, { cols: ['usuarioId'] }],
  },
  {
    id: TABLAS.compras, nombre: 'ERP compras', nueva: true,
    columnas: [
      s('negocioId', 36, true), s('fecha', 40), s('proveedorId', 36), s('proveedorNombre', 100), s('items', 100000),
      f('total'), f('pagado'), f('saldo'), s('metodoPago', 20), s('usuarioId', 36), s('cajaId', 36), s('nota', 200),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['fecha'] }, { cols: ['cajaId'] }],
  },
  {
    id: TABLAS.movimientos, nombre: 'ERP movimientos de stock', nueva: true,
    columnas: [
      s('negocioId', 36, true), s('productoId', 36), s('productoNombre', 100), s('tipo', 20), f('cantidad'),
      f('stockResultante'), s('referencia', 64), s('usuarioId', 36), s('fecha', 40), s('nota', 200),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['productoId'] }, { cols: ['fecha'] }],
  },
  {
    id: TABLAS.gastos, nombre: 'ERP gastos', nueva: true,
    columnas: [s('negocioId', 36, true), s('fecha', 40), s('concepto', 200), s('categoria', 50), f('monto'), s('usuarioId', 36), s('cajaId', 36)],
    indices: [{ cols: ['negocioId'] }, { cols: ['fecha'] }, { cols: ['cajaId'] }],
  },
  {
    id: TABLAS.cajas, nombre: 'ERP cajas', nueva: true,
    columnas: [
      s('negocioId', 36, true), s('nombre', 60), s('sucursalId', 36), s('sucursalNombre', 80), s('estado', 20), s('abiertaPor', 36), s('abiertaPorNombre', 100), s('fechaApertura', 40),
      f('montoInicial'), s('fechaCierre', 40), s('cerradaPor', 36), f('montoContado'), f('montoEsperado'), f('diferencia'),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['estado'] }, { cols: ['fechaApertura'] }, { cols: ['abiertaPor'] }, { cols: ['sucursalId'] }],
  },
  {
    id: TABLAS.pagos, nombre: 'ERP pagos de deudas', nueva: true,
    columnas: [
      s('negocioId', 36, true), s('tipo', 20), s('entidadId', 36), s('entidadNombre', 100), f('monto'),
      s('metodo', 20), s('fecha', 40), s('usuarioId', 36), s('cajaId', 36), s('nota', 200),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['entidadId'] }, { cols: ['cajaId'] }, { cols: ['fecha'] }],
  },
  {
    id: TABLAS.empleados, nombre: 'ERP empleados', nueva: true,
    columnas: [
      s('negocioId', 36, true), s('usuarioId', 36), s('email', 150), s('nombre', 100), s('rol', 20),
      s('codigoInvitacion', 16), b('activo', true), s('fechaCreacion', 40),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['usuarioId'] }, { cols: ['codigoInvitacion'] }],
  },
  {
    id: TABLAS.costos, nombre: 'ERP costos (privado)', nueva: true,
    columnas: [s('negocioId', 36, true), s('productoId', 36, true), f('costo')],
    indices: [{ cols: ['negocioId'] }],
  },
  {
    id: TABLAS.sucursales, nombre: 'ERP sucursales', nueva: true,
    columnas: [s('negocioId', 36, true), s('nombre', 80, true), s('direccion', 200), b('activa', true), s('fechaCreacion', 40)],
    indices: [{ cols: ['negocioId'] }],
  },
  {
    id: TABLAS.lotes, nombre: 'ERP lotes con vencimiento', nueva: true,
    columnas: [
      s('negocioId', 36, true), s('productoId', 36, true), s('productoNombre', 100), s('codigo', 40),
      s('vencimiento', 12, true), i('cantidad'), i('cantidadInicial'), s('fechaIngreso', 40), s('compraId', 36),
    ],
    indices: [{ cols: ['negocioId'] }, { cols: ['productoId'] }, { cols: ['vencimiento'] }],
  },
  {
    id: TABLAS.auditoria, nombre: 'ERP auditoría', nueva: true,
    columnas: [s('negocioId', 36, true), s('usuarioId', 36), s('usuarioNombre', 100), s('rol', 20), s('accion', 50), s('detalle', 500), s('fecha', 40)],
    indices: [{ cols: ['negocioId'] }, { cols: ['fecha'] }],
  },
];

const base = `${ENDPOINT}/tablesdb/${DATABASE_ID}/tables`;
const llamar = (metodo, url, data) =>
  axios({ method: metodo, url, data, headers: headersAdmin(), timeout: 30000 });

const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
const log = (m) => console.log(m);

async function existeTabla(id) {
  try {
    const r = await llamar('get', `${base}/${id}`);
    return r.data;
  } catch (e) {
    if (e.response?.status === 404) return null;
    throw e;
  }
}

async function columnasActuales(id) {
  const r = await llamar('get', `${base}/${id}/columns`);
  return r.data.columns || [];
}

async function crearColumna(tabla, c) {
  const cuerpo = { key: c.key, required: c.required };
  if (c.tipo === 'string') cuerpo.size = c.size;
  if (c.default !== undefined) cuerpo.default = c.default;
  try {
    await llamar('post', `${base}/${tabla}/columns/${c.tipo}`, cuerpo);
    return true;
  } catch (e) {
    if (e.response?.status === 409) return false;
    throw e;
  }
}

// Las columnas se crean de forma asíncrona: hay que esperar a que estén listas
// antes de crear índices sobre ellas.
async function esperarColumnas(tabla) {
  for (let intento = 0; intento < 60; intento++) {
    const columnas = await columnasActuales(tabla);
    if (columnas.every((c) => c.status === 'available')) return;
    if (columnas.some((c) => c.status === 'failed')) {
      throw new Error(`Una columna de ${tabla} falló: ${columnas.filter((c) => c.status === 'failed').map((c) => c.key).join(', ')}`);
    }
    await esperar(2000);
  }
  throw new Error(`Las columnas de ${tabla} tardaron demasiado en estar listas. Vuelve a ejecutar el script.`);
}

// Proyecto nuevo: la base de datos y el bucket de imágenes deben existir antes que las tablas.
async function prepararBaseYBucket() {
  const raiz = ENDPOINT;
  const existe = async (url) => {
    try {
      await llamar('get', url);
      return true;
    } catch (e) {
      if (e.response?.status === 404) return false;
      throw e;
    }
  };
  if (!(await existe(`${raiz}/tablesdb/${DATABASE_ID}`))) {
    log(`  + creando base de datos "${DATABASE_ID}"`);
    if (!SOLO_VER) await llamar('post', `${raiz}/tablesdb`, { databaseId: DATABASE_ID, name: 'La Tienda' });
  }
  if (!(await existe(`${raiz}/storage/buckets/${BUCKET_ID}`))) {
    log(`  + creando bucket de imágenes "${BUCKET_ID}"`);
    if (!SOLO_VER) {
      await llamar('post', `${raiz}/storage/buckets`, {
        bucketId: BUCKET_ID,
        name: 'Imágenes',
        permissions: ['create("users")'],
        fileSecurity: true,
        enabled: true,
        maximumFileSize: 10000000,
        allowedFileExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      });
    }
  }
}

async function prepararTabla(t) {
  const existente = await existeTabla(t.id);

  if (!existente) {
    if (!t.nueva) {
      log(`  ✖ La tabla existente "${t.nombre}" (${t.id}) no se encontró. Revisa el ID en appwrite_config.dart y appwrite.js.`);
      return false;
    }
    log(`  + creando tabla "${t.nombre}"`);
    if (!SOLO_VER) {
      await llamar('post', base, {
        tableId: t.id,
        name: t.nombre,
        permissions: t.permisos || [],
        rowSecurity: t.rowSecurity === true,
      });
    }
  }

  const tenidas = SOLO_VER && !existente ? [] : (await columnasActuales(t.id)).map((c) => c.key);
  let creadas = 0;
  for (const c of t.columnas) {
    if (tenidas.includes(c.key)) continue;
    log(`  + columna ${t.nombre}.${c.key} (${c.tipo})`);
    if (!SOLO_VER) await crearColumna(t.id, c);
    creadas++;
  }

  if (SOLO_VER) return true;
  if (creadas > 0) await esperarColumnas(t.id);

  const r = await llamar('get', `${base}/${t.id}/indexes`);
  const indices = (r.data.indexes || []).map((x) => x.key);
  for (const ix of t.indices || []) {
    const key = `idx_${ix.cols.join('_')}`;
    if (indices.includes(key)) continue;
    log(`  + índice ${t.nombre}.${key}${ix.tipo === 'unique' ? ' (único)' : ''}`);
    try {
      await llamar('post', `${base}/${t.id}/indexes`, { key, type: ix.tipo || 'key', columns: ix.cols });
    } catch (e) {
      if (e.response?.status !== 409) throw e;
    }
  }
  return true;
}

// Antes el costo se guardaba en la fila pública del producto, que cualquier
// cliente puede leer. Lo copia a la tabla privada y lo borra de la pública.
async function migrarCostos() {
  if (!(await existeTabla(TABLAS.productos))) return log('  = productos todavía no existe (nada que migrar)');
  const columnas = (await columnasActuales(TABLAS.productos)).map((c) => c.key);
  if (!columnas.includes('costo')) return log('  = productos ya no tiene columna pública de costo');

  const productos = await listarFilas('productos', [], 100000);
  const pendientes = productos.filter((p) => Number(p.costo) > 0);
  log(`  ${pendientes.length} producto(s) con costo en la fila pública`);
  if (SOLO_VER) return;

  let movidos = 0;
  for (const p of pendientes) {
    if (!p.negocioId) {
      log(`  ✖ ${p.nombre} no tiene negocioId; su costo no se migró`);
      continue;
    }
    // Si el servidor ya guardó un costo nuevo en la tabla privada, ese manda.
    const privado = await obtenerFila('costos', p.$id);
    if (!privado) await crearFila('costos', { negocioId: p.negocioId, productoId: p.$id, costo: Number(p.costo) }, [], p.$id);
    await actualizarFila('productos', p.$id, { costo: 0 });
    movidos++;
  }
  log(`  ✔ ${movidos} costo(s) pasados a la tabla privada y borrados de la pública`);

  if (BORRAR_COSTO_PUBLICO && movidos === pendientes.length) {
    log('  - eliminando la columna "costo" de productos');
    await llamar('delete', `${base}/${TABLAS.productos}/columns/costo`);
  } else if (!BORRAR_COSTO_PUBLICO) {
    log('  Tip: con --borrar-costo-publico se elimina también la columna vacía.');
  }
}

async function bloquearPedidos() {
  const t = await existeTabla(TABLAS.pedidos);
  if (!t) return log('  ✖ No se encontró la tabla de pedidos.');
  log('  ~ quitando permisos a nivel de tabla de "pedidos" (seguridad por fila activa)');
  if (SOLO_VER) return;
  await llamar('put', `${base}/${TABLAS.pedidos}`, {
    name: t.name,
    permissions: [],
    rowSecurity: true,
    enabled: t.enabled !== false,
  });
}

(async () => {
  if (!API_KEY && !SOLO_VER) {
    console.error('Falta APPWRITE_API_KEY. Ejemplo: APPWRITE_API_KEY=xxxx node scripts/setup_appwrite.js');
    process.exit(1);
  }
  log(`Appwrite: ${ENDPOINT}  proyecto ${PROJECT_ID}${SOLO_VER ? '  (solo ver, no se cambia nada)' : ''}\n`);

  let todoBien = true;
  try {
    log('• base de datos y bucket de imágenes');
    await prepararBaseYBucket();
    for (const t of ESQUEMA) {
      log(`• ${t.nombre}`);
      todoBien = (await prepararTabla(t)) && todoBien;
    }
    log('• migración de costos a tabla privada');
    await migrarCostos();
    if (BLOQUEAR_PEDIDOS) {
      log('• bloqueo de pedidos');
      await bloquearPedidos();
    }
  } catch (e) {
    const detalle = e.response?.data?.message || e.message;
    console.error(`\n✖ Error: ${detalle}`);
    if (e.response?.status === 401) console.error('  La API key no tiene permisos suficientes (necesita escribir tablas, columnas e índices).');
    process.exit(1);
  }

  log(todoBien ? '\n✔ Esquema listo.' : '\n⚠ Terminó con avisos (revisa los ✖).');
  if (!BLOQUEAR_PEDIDOS) log('Tip: cuando uses el servidor para pedidos, ejecuta también con --bloquear-pedidos.');
})();
