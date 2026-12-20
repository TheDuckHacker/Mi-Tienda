const express = require('express');
const { ID_VALIDO, obtenerFila, listarFilas, q } = require('../appwrite');
const { ErrorApi, responderError, ruta } = require('./util');

// Qué puede hacer cada rol. El dueño del negocio es 'admin' y lo puede todo.
const PERMISOS = {
  admin: ['*'],
  gerente: [
    'ventas', 'ventas_todas', 'ventas_anular', 'compras', 'inventario',
    'clientes', 'proveedores', 'gastos', 'caja', 'reportes',
  ],
  cajero: ['ventas', 'clientes', 'caja', 'gastos'],
  almacen: ['compras', 'inventario', 'proveedores'],
};

const ROLES_EMPLEADO = ['gerente', 'cajero', 'almacen'];

// Módulos que la app muestra en el menú del ERP.
const MODULOS_MENU = [
  'ventas', 'inventario', 'compras', 'clientes', 'proveedores',
  'gastos', 'caja', 'reportes', 'equipo',
];

const puede = (rol, modulo) => {
  const lista = PERMISOS[rol] || [];
  return lista.includes('*') || lista.includes(modulo);
};

const exigir = (modulo) => (req, res, next) => {
  if (!puede(req.ctx.rol, modulo)) {
    return responderError(res, new ErrorApi(403, 'Tu rol no tiene permiso para esto.'));
  }
  next();
};

// Middleware: determina la tienda (cabecera X-Negocio-Id) y el rol del usuario
// en ella, SIEMPRE desde la base de datos. Nada de lo que diga la app cuenta.
async function contextoNegocio(req, res, next) {
  try {
    const negocioId = req.headers['x-negocio-id'];
    if (typeof negocioId !== 'string' || !ID_VALIDO.test(negocioId)) {
      throw new ErrorApi(400, 'Falta elegir una tienda.');
    }

    const negocio = await obtenerFila('negocios', negocioId);
    if (!negocio) throw new ErrorApi(404, 'No encontramos esa tienda.');

    let rol = null;
    if (negocio.duenoId === req.usuario.id) {
      rol = 'admin';
    } else {
      const filas = await listarFilas(
        'empleados',
        [q.equal('negocioId', negocioId), q.equal('usuarioId', req.usuario.id)],
        5
      );
      const empleado = filas.find((f) => f.activo !== false);
      if (empleado && ROLES_EMPLEADO.includes(empleado.rol)) rol = empleado.rol;
    }
    if (!rol) throw new ErrorApi(403, 'No tienes acceso a esta tienda.');

    req.ctx = { negocio, negocioId, rol, usuario: req.usuario };
    next();
  } catch (e) {
    responderError(res, e);
  }
}

const router = express.Router();

// GET /api/erp/acceso — rol y módulos disponibles para el usuario en la tienda.
router.get(
  '/',
  ruta(async (req, res) => {
    const { rol, negocio } = req.ctx;
    res.json({
      rol,
      modulos: MODULOS_MENU.filter((m) => puede(rol, m)),
      negocio: { id: negocio.$id, nombre: negocio.nombre, codigo: negocio.codigo },
    });
  })
);

module.exports = { PERMISOS, ROLES_EMPLEADO, puede, exigir, contextoNegocio, router };
