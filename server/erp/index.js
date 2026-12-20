const express = require('express');
const { autenticar } = require('../auth');
const { contextoNegocio, router: accesoRouter } = require('./acceso');
const { router: ventasRouter } = require('./ventas');
const { clientes, proveedores } = require('./terceros');
const { cajaRouter, gastosRouter } = require('./caja');
const { router: equipoRouter, canjear } = require('./equipo');

const erp = express.Router();

// Todo el ERP exige una sesión válida de Appwrite.
erp.use(autenticar);

// Sin tienda todavía: un empleado canjea su invitación.
erp.post('/equipo/canjear', canjear);

// El resto exige tienda (X-Negocio-Id) y comprueba el rol en cada ruta.
erp.use(contextoNegocio);
erp.use('/acceso', accesoRouter);
erp.use('/ventas', ventasRouter);
erp.use('/compras', require('./compras'));
erp.use('/inventario', require('./inventario'));
erp.use('/clientes', clientes);
erp.use('/proveedores', proveedores);
erp.use('/caja', cajaRouter);
erp.use('/gastos', gastosRouter);
erp.use('/sucursales', require('./sucursales'));
erp.use('/reportes', require('./reportes'));
erp.use('/equipo', equipoRouter);
erp.use('/pedidos', require('./pedidosAdmin'));

module.exports = erp;
