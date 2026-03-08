import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import 'login_page.dart';
import 'acerca_de_page.dart';
import 'ayuda_soporte_page.dart';

class PerfilPage extends StatefulWidget {
  final VoidCallback onLogin;

  const PerfilPage({super.key, required this.onLogin});

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  Map<String, dynamic>? _datosUsuario;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    if (AuthService.usuarioActual == null) {
      setState(() => _cargando = false);
      return;
    }
    final datos = await AuthService.obtenerDatosUsuario();
    if (mounted) {
      setState(() {
        _datosUsuario = datos;
        _cargando = false;
      });
    }
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro que deseas cerrar sesión?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await AuthService.cerrarSesion();
      if (mounted) setState(() {
        _datosUsuario = null;
        _cargando = false;
      });
    }
  }

  Future<void> _eliminarCuenta() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Eliminar cuenta',
            style: TextStyle(color: Colors.red)),
        content: const Text(
            '¿Estás seguro? Esta acción es permanente y no se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final resultado = await AuthService.eliminarCuenta();
      if (!mounted) return;
      if (resultado.exitoso) {
        setState(() => _datosUsuario = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado.mensaje),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado.mensaje),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  void _irALogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => LoginPage(onLogin: () {
                widget.onLogin();
                _cargarDatos();
              })),
    );
    _cargarDatos();
  }

  // ── EDITAR PERFIL ─────────────────────────────────────────────
  void _abrirEditarPerfil() async {
    final nombreCtrl = TextEditingController(
        text: _datosUsuario?['nombre'] ?? '');
    final telefonoCtrl = TextEditingController(
        text: _datosUsuario?['telefono'] ?? '');

    final resultado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FormularioEditarPerfil(
        nombreCtrl: nombreCtrl,
        telefonoCtrl: telefonoCtrl,
      ),
    );

    if (resultado == true) {
      await _cargarDatos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Perfil actualizado correctamente'),
            ]),
            backgroundColor: Colors.teal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 3),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  // ── GESTIONAR DIRECCIONES (del amigo) ─────────────────────────
  void _abrirDirecciones() async {
    final direcciones = List<Map<String, dynamic>>.from(
        _datosUsuario?['direcciones'] ?? []);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DireccionesPage(
          direcciones: direcciones,
          onGuardar: (nuevas) async {
            await AuthService.guardarDirecciones(nuevas);
            await _cargarDatos();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estaLogueado = AuthService.usuarioActual != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Perfil',
            style: TextStyle(
                color: Colors.black87, fontWeight: FontWeight.bold)),
        actions: estaLogueado
            ? [
                // ✅ LÁPIZ DE EDITAR
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Colors.teal),
                  tooltip: 'Editar perfil',
                  onPressed: _abrirEditarPerfil,
                ),
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.red),
                  tooltip: 'Cerrar sesión',
                  onPressed: _cerrarSesion,
                ),
              ]
            : null,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2))
                    ],
                  ),
                  child: estaLogueado
                      ? _tarjetaLogueado()
                      : _tarjetaSinLogin(),
                ),

                if (estaLogueado) ...[
                  const SizedBox(height: 20),
                  _buildOption(
                    Icons.location_on_outlined,
                    'Mis Direcciones',
                    subtitulo: (_datosUsuario?['direcciones'] as List?)
                                ?.isNotEmpty ==
                            true
                        ? '${(_datosUsuario!['direcciones'] as List).length} guardada(s)'
                        : 'Sin direcciones guardadas',
                    onTap: _abrirDirecciones,
                  ),
                  _buildOption(Icons.notifications_outlined, 'Notificaciones',
                      onTap: () {}),
                  _buildOption(Icons.help_outline, 'Ayuda y Soporte', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AyudaSoportePage()))),
                  _buildOption(Icons.info_outline, 'Acerca de', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AcercaDePage()))),
                  const SizedBox(height: 8),
                  _buildOption(Icons.logout, 'Cerrar sesión',
                      color: Colors.red, onTap: _cerrarSesion),
                  _buildOption(Icons.delete_forever, 'Eliminar cuenta',
                      color: Colors.red, onTap: _eliminarCuenta),
                ],
              ],
            ),
    );
  }

  Widget _tarjetaLogueado() {
    final nombre = _datosUsuario?['nombre'] ??
        AuthService.usuarioActual?.displayName ??
        'Usuario';
    final email =
        _datosUsuario?['email'] ?? AuthService.usuarioActual?.email ?? '';
    final telefono = _datosUsuario?['telefono'] ?? '';
    final inicial = nombre.isNotEmpty ? nombre[0].toUpperCase() : 'U';

    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 45,
              backgroundColor: Colors.teal,
              child: Text(inicial,
                  style: const TextStyle(
                      fontSize: 36,
                      color: Colors.white,
                      fontWeight: FontWeight.bold)),
            ),
            // ✅ Ícono de editar sobre el avatar
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: _abrirEditarPerfil,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.teal,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit,
                      color: Colors.white, size: 14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(nombre,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
        const SizedBox(height: 4),
        Text(email,
            style: TextStyle(fontSize: 14, color: Colors.grey[600])),
        if (telefono.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.phone, size: 14, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(telefono,
                  style:
                      TextStyle(fontSize: 13, color: Colors.grey[500])),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.teal.shade50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.teal.shade200),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user, size: 14, color: Colors.teal[700]),
              const SizedBox(width: 6),
              Text('Cliente verificado',
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.teal[700],
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tarjetaSinLogin() {
    return Column(
      children: [
        CircleAvatar(
          radius: 45,
          backgroundColor: Colors.teal.shade100,
          child: const Icon(Icons.person, size: 50, color: Colors.teal),
        ),
        const SizedBox(height: 16),
        const Text('¡Hola!',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
        const SizedBox(height: 8),
        Text('Inicia sesión para ver tu perfil\ny gestionar tus pedidos',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: _irALogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Iniciar Sesión',
                style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildOption(IconData icon, String title,
      {VoidCallback? onTap, Color? color, String? subtitulo}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: ListTile(
        leading: Icon(icon, color: color ?? Colors.teal),
        title: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w500,
                color: color ?? Colors.black87)),
        subtitle: subtitulo != null
            ? Text(subtitulo,
                style: TextStyle(fontSize: 12, color: Colors.grey[500]))
            : null,
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FORMULARIO EDITAR PERFIL (BottomSheet)
// ══════════════════════════════════════════════════════════════
class _FormularioEditarPerfil extends StatefulWidget {
  final TextEditingController nombreCtrl;
  final TextEditingController telefonoCtrl;

  const _FormularioEditarPerfil({
    required this.nombreCtrl,
    required this.telefonoCtrl,
  });

  @override
  State<_FormularioEditarPerfil> createState() =>
      _FormularioEditarPerfilState();
}

class _FormularioEditarPerfilState extends State<_FormularioEditarPerfil> {
  final _formKey = GlobalKey<FormState>();
  bool _guardando = false;

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    try {
      final uid = AuthService.usuarioActual?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('usuarios').doc(uid).update({
          'nombre': widget.nombreCtrl.text.trim(),
          'telefono': widget.telefonoCtrl.text.trim(),
        });
        // Actualizar displayName en Firebase Auth
        await AuthService.usuarioActual?.updateDisplayName(
            widget.nombreCtrl.text.trim());
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Error al guardar los cambios'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Editar perfil',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
            const SizedBox(height: 20),
            // Nombre
            TextFormField(
              controller: widget.nombreCtrl,
              decoration: _deco('Nombre completo', 'Ej: Juan Pérez',
                  Icons.person_outline),
              textCapitalization: TextCapitalization.words,
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'El nombre es requerido'
                  : null,
            ),
            const SizedBox(height: 16),
            // Teléfono
            TextFormField(
              controller: widget.telefonoCtrl,
              decoration: _deco(
                  'Teléfono', 'Ej: 3001234567', Icons.phone_outlined),
              keyboardType: TextInputType.phone,
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'El teléfono es requerido'
                  : null,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_outlined),
                label: Text(
                    _guardando ? 'Guardando...' : 'Guardar cambios',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _deco(String label, String hint, IconData icono) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icono, color: Colors.teal, size: 20),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.teal, width: 2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red)),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PANTALLA DE GESTIÓN DE DIRECCIONES (del amigo)
// ══════════════════════════════════════════════════════════════
class _DireccionesPage extends StatefulWidget {
  final List<Map<String, dynamic>> direcciones;
  final Future<void> Function(List<Map<String, dynamic>>) onGuardar;

  const _DireccionesPage({
    required this.direcciones,
    required this.onGuardar,
  });

  @override
  State<_DireccionesPage> createState() => _DireccionesPageState();
}

class _DireccionesPageState extends State<_DireccionesPage> {
  late List<Map<String, dynamic>> _direcciones;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _direcciones = List<Map<String, dynamic>>.from(widget.direcciones);
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    await widget.onGuardar(_direcciones);
    setState(() => _guardando = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('Direcciones guardadas'),
          ]),
          backgroundColor: Colors.teal,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _abrirFormulario({int? index}) async {
    final esEdicion = index != null;
    final direccionActual =
        esEdicion ? _direcciones[index] : <String, dynamic>{};

    final calleCtrl =
        TextEditingController(text: direccionActual['calle'] ?? '');
    final ciudadCtrl =
        TextEditingController(text: direccionActual['ciudad'] ?? '');

    final resultado = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FormularioDireccion(
        calleCtrl: calleCtrl,
        ciudadCtrl: ciudadCtrl,
        titulo: esEdicion ? 'Editar dirección' : 'Nueva dirección',
      ),
    );

    if (resultado != null) {
      setState(() {
        if (esEdicion) {
          _direcciones[index] = {
            ...resultado,
            'principal': _direcciones[index]['principal'] ?? false,
          };
        } else {
          _direcciones.add({
            ...resultado,
            'principal': _direcciones.isEmpty,
          });
        }
      });
      await _guardar();
    }
  }

  void _eliminar(int index) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Eliminar dirección'),
        content: const Text(
            '¿Estás seguro que deseas eliminar esta dirección?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final eraPrincipal = _direcciones[index]['principal'] == true;
      setState(() => _direcciones.removeAt(index));
      if (eraPrincipal && _direcciones.isNotEmpty) {
        _direcciones[0]['principal'] = true;
      }
      await _guardar();
    }
  }

  void _marcarPrincipal(int index) async {
    setState(() {
      for (int i = 0; i < _direcciones.length; i++) {
        _direcciones[i]['principal'] = i == index;
      }
    });
    await _guardar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Mis Direcciones',
            style: TextStyle(
                color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _guardando
          ? const Center(
              child: CircularProgressIndicator(color: Colors.teal))
          : _direcciones.isEmpty
              ? _buildVacio()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _direcciones.length,
                  itemBuilder: (context, index) =>
                      _buildTarjetaDireccion(index),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Agregar',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildVacio() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_off_outlined,
              size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('Sin direcciones guardadas',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600])),
          const SizedBox(height: 8),
          Text('Toca el botón para agregar una',
              style: TextStyle(fontSize: 14, color: Colors.grey[400])),
        ],
      ),
    );
  }

  Widget _buildTarjetaDireccion(int index) {
    final dir = _direcciones[index];
    final esPrincipal = dir['principal'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: esPrincipal
            ? Border.all(color: Colors.teal, width: 2)
            : Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on,
                    color: esPrincipal ? Colors.teal : Colors.grey[400],
                    size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dir['calle'] ?? '',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87),
                  ),
                ),
                if (esPrincipal)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.teal.shade200),
                    ),
                    child: Text('Principal',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.teal[700],
                            fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                dir['ciudad'] ?? '',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (!esPrincipal)
                  TextButton.icon(
                    onPressed: () => _marcarPrincipal(index),
                    icon: const Icon(Icons.star_border, size: 16),
                    label: const Text('Hacer principal'),
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.teal,
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  ),
                const Spacer(),
                IconButton(
                  onPressed: () => _abrirFormulario(index: index),
                  icon: const Icon(Icons.edit_outlined,
                      color: Colors.teal, size: 20),
                  tooltip: 'Editar',
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _eliminar(index),
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.red, size: 20),
                  tooltip: 'Eliminar',
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Formulario de dirección (BottomSheet) ─────────────────────
class _FormularioDireccion extends StatefulWidget {
  final TextEditingController calleCtrl;
  final TextEditingController ciudadCtrl;
  final String titulo;

  const _FormularioDireccion({
    required this.calleCtrl,
    required this.ciudadCtrl,
    required this.titulo,
  });

  @override
  State<_FormularioDireccion> createState() => _FormularioDireccionState();
}

class _FormularioDireccionState extends State<_FormularioDireccion> {
  final _formKey = GlobalKey<FormState>();

  void _confirmar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'calle': widget.calleCtrl.text.trim(),
      'ciudad': widget.ciudadCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(widget.titulo,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
            const SizedBox(height: 20),
            TextFormField(
              controller: widget.calleCtrl,
              decoration: _deco('Calle / Dirección', 'Ej: Cra 28 #10-13',
                  Icons.home_outlined),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'La dirección es requerida'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: widget.ciudadCtrl,
              decoration: _deco(
                  'Ciudad', 'Ej: Sogamoso', Icons.location_city_outlined),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'La ciudad es requerida'
                  : null,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _confirmar,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar dirección',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _deco(String label, String hint, IconData icono) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icono, color: Colors.teal, size: 20),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.teal, width: 2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red)),
    );
  }
}