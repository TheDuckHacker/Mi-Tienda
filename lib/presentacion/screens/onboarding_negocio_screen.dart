import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../erp/erp_api.dart';
import '../../provides/auth_provider.dart';
import 'destino_inicial.dart';
import 'login_screen.dart';

/// Primer paso tras iniciar sesión: elegir con qué tienda se trabaja.
///
/// - Vendedores: crean su negocio (y reciben un código para sus clientes).
/// - Compradores: entran a una tienda con el código que les dio el dueño.
///
/// Con [esCambio] la pantalla se abre desde el perfil de un cliente que
/// quiere comprar en otra tienda.
class OnboardingNegocioScreen extends ConsumerStatefulWidget {
  final bool esCambio;

  const OnboardingNegocioScreen({super.key, this.esCambio = false});

  @override
  ConsumerState<OnboardingNegocioScreen> createState() =>
      _OnboardingNegocioScreenState();
}

class _OnboardingNegocioScreenState
    extends ConsumerState<OnboardingNegocioScreen> {
  final _nombreNegocioController = TextEditingController();
  final _codigoController = TextEditingController();
  final _invitacionController = TextEditingController();
  bool _importarDatosPrevios = true;
  bool _cargando = false;

  @override
  void dispose() {
    _nombreNegocioController.dispose();
    _codigoController.dispose();
    _invitacionController.dispose();
    super.dispose();
  }

  void _mostrarError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString().replaceAll('Exception: ', '')),
        backgroundColor: AppTheme.darkRed,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  void _irAlInicio() {
    final usuario = ref.read(authProvider);
    if (!mounted || usuario == null) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => pantallaInicialPara(usuario)),
      (route) => false,
    );
  }

  Future<void> _crearNegocio() async {
    final nombre = _nombreNegocioController.text.trim();
    if (nombre.length < 2) {
      _mostrarError('Escribe el nombre de tu negocio.');
      return;
    }

    setState(() => _cargando = true);
    try {
      await ref
          .read(authProvider.notifier)
          .crearNegocio(
            nombre: nombre,
            importarDatosPrevios: _importarDatosPrevios,
          );
      _irAlInicio();
    } catch (e) {
      _mostrarError(e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _entrarConCodigo() async {
    final codigo = _codigoController.text.trim();
    if (codigo.isEmpty) {
      _mostrarError('Escribe el código de la tienda.');
      return;
    }

    setState(() => _cargando = true);
    try {
      await ref.read(authProvider.notifier).unirseANegocio(codigo);
      _irAlInicio();
    } catch (e) {
      _mostrarError(e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _entrarComoEmpleado() async {
    final codigo = _invitacionController.text.trim();
    if (codigo.isEmpty) {
      _mostrarError('Escribe el código de invitación.');
      return;
    }

    setState(() => _cargando = true);
    try {
      // El servidor valida el código (de un solo uso) y nos dice la tienda.
      final invitacion = await ErpApi.canjearInvitacion(codigo);
      await ref
          .read(authProvider.notifier)
          .unirseComoEmpleado(invitacion.negocioId);
      _irAlInicio();
    } catch (e) {
      _mostrarError(e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cerrarSesion() async {
    await ref.read(authProvider.notifier).cerrarSesion();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _tarjeta({
    required IconData icono,
    required String titulo,
    required String descripcion,
    required List<Widget> hijos,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            descripcion,
            style: const TextStyle(fontSize: 13, color: AppTheme.textLight),
          ),
          const SizedBox(height: 16),
          ...hijos,
        ],
      ),
    );
  }

  Widget _botonPrincipal(String texto, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: _cargando ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryRed,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _cargando
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                texto,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authProvider);
    final puedeCrear = usuario?.puedeCrearNegocio ?? false;
    // Solo el administrador original (rol admin sin negocio) tiene datos
    // anteriores que importar.
    final tieneDatosPrevios = usuario?.esAdmin == true;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: widget.esCambio
          ? AppBar(title: const Text('Cambiar de tienda'))
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.esCambio) ...[
                    Text(
                      '¡Hola${usuario?.nombre != null ? ', ${usuario!.nombre}' : ''}!',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Elige cómo quieres usar la app.',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.textLight,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  if (puedeCrear) ...[
                    _tarjeta(
                      icono: Icons.storefront_rounded,
                      titulo: 'Quiero vender',
                      descripcion:
                          'Crea tu negocio y recibe un código para compartirlo con tus clientes.',
                      hijos: [
                        TextField(
                          controller: _nombreNegocioController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de tu negocio',
                            prefixIcon: Icon(Icons.store_outlined, size: 22),
                          ),
                        ),
                        if (tieneDatosPrevios) ...[
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            value: _importarDatosPrevios,
                            onChanged: _cargando
                                ? null
                                : (v) => setState(
                                    () => _importarDatosPrevios = v ?? false,
                                  ),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'Traer mis productos y pedidos anteriores',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        _botonPrincipal('Crear mi negocio', _crearNegocio),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  _tarjeta(
                    icono: Icons.shopping_bag_outlined,
                    titulo: 'Quiero comprar',
                    descripcion:
                        'Escribe el código que te dio el dueño de la tienda.',
                    hijos: [
                      TextField(
                        controller: _codigoController,
                        textCapitalization: TextCapitalization.characters,
                        onSubmitted: (_) => _entrarConCodigo(),
                        decoration: const InputDecoration(
                          labelText: 'Código de la tienda',
                          prefixIcon: Icon(Icons.vpn_key_outlined, size: 22),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _botonPrincipal('Entrar a la tienda', _entrarConCodigo),
                      if (!puedeCrear) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Para abrir tu propio negocio necesitas una cuenta con email.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (!widget.esCambio && puedeCrear) ...[
                    const SizedBox(height: 16),
                    _tarjeta(
                      icono: Icons.badge_outlined,
                      titulo: 'Soy empleado',
                      descripcion:
                          'Trabajas en una tienda. Escribe el código de invitación que te dio el dueño.',
                      hijos: [
                        TextField(
                          controller: _invitacionController,
                          textCapitalization: TextCapitalization.characters,
                          onSubmitted: (_) => _entrarComoEmpleado(),
                          decoration: const InputDecoration(
                            labelText: 'Código de invitación',
                            prefixIcon: Icon(Icons.key_rounded, size: 22),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _botonPrincipal(
                          'Unirme al equipo',
                          _entrarComoEmpleado,
                        ),
                      ],
                    ),
                  ],
                  if (!widget.esCambio) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: _cargando ? null : _cerrarSesion,
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
