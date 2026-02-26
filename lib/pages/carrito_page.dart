import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_carrito.dart';
import 'login_page.dart';
import 'detalle_producto_page.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/carrito_service.dart';

class CarritoPage extends StatefulWidget {
  final List<ItemCarrito> items;
  final ValueNotifier<bool> estaLogueadoNotifier;
  final VoidCallback onLogin;
  final VoidCallback onActualizarCarrito;
  final VoidCallback onVolverAlCatalogo;
  // ✅ FUSIÓN: parámetros para navegar al detalle del producto
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final int totalCarrito;

  const CarritoPage({
    super.key,
    required this.items,
    required this.estaLogueadoNotifier,
    required this.onLogin,
    required this.onActualizarCarrito,
    required this.onVolverAlCatalogo,
    required this.alAgregar,
    required this.totalCarrito,
  });

  @override
  State<CarritoPage> createState() => _CarritoPageState();
}

class _CarritoPageState extends State<CarritoPage> {
  double get total => widget.items.fold(
        0.0,
        (sum, item) => sum + (item.precio * item.cantidad),
      );

  // ✅ FUSIÓN: navegar al detalle del producto al tocar un ítem del carrito
  void _abrirDetalle(ItemCarrito item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetalleProductoPage(
          idProducto: item.idProducto,
          nombre: item.nombre,
          precio: item.precio,
          subtexto: '',
          imagen: item.imagen,
          categoria: item.categoria,
          estaLogueado: widget.estaLogueadoNotifier.value,
          onLogin: widget.onLogin,
          alAgregar: widget.alAgregar,
          totalCarrito: widget.totalCarrito,
          onIrAlCarrito: () {
            if (Navigator.canPop(context)) Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Widget _buildImagen(String imagen) {
    final esUrl =
        imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) {
      return Image.network(
        imagen,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => Container(
          color: Colors.grey[100],
          child: Icon(Icons.shopping_bag, color: Colors.grey[400], size: 28),
        ),
      );
    }
    if (imagen.isNotEmpty) {
      return Image.asset(
        imagen,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => Container(
          color: Colors.grey[100],
          child: Icon(Icons.shopping_bag, color: Colors.grey[400], size: 28),
        ),
      );
    }
    return Container(
      color: Colors.grey[100],
      child: Icon(Icons.shopping_bag, color: Colors.grey[400], size: 28),
    );
  }

  void _eliminarItem(int index) {
    setState(() => widget.items.removeAt(index));
    widget.onActualizarCarrito();
  }

  Future<void> _mostrarConfirmacionPedido() async {
    if (widget.items.isEmpty) {
      _mostrarMensaje('El carrito está vacío', Icons.warning, Colors.orange);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    Map<String, dynamic>? datosUsuario;
    if (user != null) {
      try {
        final queryClientes = await FirebaseFirestore.instance
            .collection('clientes')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();
        if (queryClientes.docs.isNotEmpty) {
          datosUsuario = queryClientes.docs.first.data();
        }
      } catch (_) {}

      if (datosUsuario == null) {
        final docUsuario = await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(user.uid)
            .get();
        datosUsuario = docUsuario.data();
      }
    }

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BottomSheetPedido(
        items: widget.items,
        total: total,
        datosUsuario: datosUsuario,
        onEnviar: _enviarPorWhatsApp,
      ),
    );
  }

  Future<void> _enviarPorWhatsApp({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
  }) async {
    // ✅ Copiar items y total ANTES de limpiar el carrito (fix del amigo)
    final itemsCopia = List<ItemCarrito>.from(widget.items);
    final totalCopia = itemsCopia.fold(
        0.0, (sum, item) => sum + (item.precio * item.cantidad));

    await _registrarPedido(
      nombre: nombre,
      telefono: telefono,
      calle: calle,
      ciudad: ciudad,
      itemsParaRegistrar: itemsCopia,
      totalParaRegistrar: totalCopia,
    );

    String msg = '*PEDIDO - El Gran Molino*\n\n';
    msg += '*Cliente:* $nombre\n';
    msg += '*Telefono:* $telefono\n';
    msg += '*Direccion:* $calle, $ciudad\n\n';
    msg += '*Detalle del pedido:*\n';

    for (var item in itemsCopia) {
      msg +=
          '- ${item.cantidad}x ${item.nombre} - S/ ${(item.precio * item.cantidad).toStringAsFixed(2)}\n';
    }

    msg += '\n*Total: S/ ${totalCopia.toStringAsFixed(2)}*\n\n';
    msg += 'Espero su confirmacion!';

    const numeroWhatsApp = '+573219728449';
    final url =
        'https://wa.me/$numeroWhatsApp?text=${Uri.encodeComponent(msg)}';

    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _mostrarMensaje('No se puede abrir WhatsApp', Icons.error, Colors.red);
      }
    } catch (e) {
      _mostrarMensaje('Error: $e', Icons.error, Colors.red);
    }
  }

  Future<void> _registrarPedido({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
    required List<ItemCarrito> itemsParaRegistrar,
    required double totalParaRegistrar,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('pedido').add({
        'uid': user.uid,
        'cliente': {
          'nombre': nombre,
          'telefono': telefono,
          'email': user.email ?? '',
        },
        'direccion': {
          'calle': calle,
          'ciudad': ciudad,
        },
        'items': itemsParaRegistrar
            .map((item) => {
                  'idProducto': item.idProducto,
                  'nombre': item.nombre,
                  'cantidad': item.cantidad,
                  'precio': item.precio,
                  'imagen': item.imagen,
                  'subtotal': item.precio * item.cantidad,
                })
            .toList(),
        'total': totalParaRegistrar,
        'estado': 'pendiente',
        'creadoEn': FieldValue.serverTimestamp(),
        'canal': 'whatsapp',
      });

      await CarritoService.borrar();
      setState(() => widget.items.clear());
      widget.onActualizarCarrito();
    } catch (e) {
      debugPrint('Error al registrar pedido: $e');
    }
  }

  void _mostrarMensaje(String texto, IconData icono, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icono, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(texto)),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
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
          onPressed: widget.onVolverAlCatalogo,
        ),
        title: const Text(
          'Mi Carrito',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: widget.items.isEmpty
          ? _buildEmptyCart()
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.items.length,
                    itemBuilder: (context, index) {
                      return _buildCartItem(widget.items[index], index);
                    },
                  ),
                ),
                _buildBottomSection(),
              ],
            ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined,
              size: 100, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'Tu carrito está vacío',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Agrega productos para continuar',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: widget.onVolverAlCatalogo,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Volver al catálogo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ FUSIÓN: ítem ahora es tappable para abrir el detalle del producto
  Widget _buildCartItem(ItemCarrito item, int index) {
    return GestureDetector(
      onTap: () => _abrirDetalle(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: _buildImagen(item.imagen),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cantidad: ${item.cantidad}',
                      style:
                          TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'S/ ${item.precio.toStringAsFixed(2)} c/u',
                          style: const TextStyle(
                            color: Colors.teal,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right,
                            size: 16, color: Colors.grey[400]),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'S/ ${(item.precio * item.cantidad).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _eliminarItem(index),
                    behavior: HitTestBehavior.opaque,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.delete_outline,
                          color: Colors.red, size: 22),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total:',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  'S/ ${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<bool>(
              valueListenable: widget.estaLogueadoNotifier,
              builder: (context, estaLogueado, _) {
                return SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: estaLogueado
                      ? _buildBotonWhatsApp()
                      : _buildBotonLogin(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBotonWhatsApp() {
    return ElevatedButton.icon(
      onPressed: _mostrarConfirmacionPedido,
      icon: const Icon(Icons.message, size: 24),
      label: const Text(
        'Hacer pedido',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF25D366),
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildBotonLogin() {
    return ElevatedButton.icon(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LoginPage(onLogin: widget.onLogin),
        ),
      ),
      icon: const Icon(Icons.lock_open, size: 24),
      label: const Text(
        'Iniciar sesión para continuar',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ── Bottom Sheet confirmación del pedido ─────────────────────
class _BottomSheetPedido extends StatefulWidget {
  final List<ItemCarrito> items;
  final double total;
  final Map<String, dynamic>? datosUsuario;
  final Future<void> Function({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
  }) onEnviar;

  const _BottomSheetPedido({
    required this.items,
    required this.total,
    required this.datosUsuario,
    required this.onEnviar,
  });

  @override
  State<_BottomSheetPedido> createState() => _BottomSheetPedidoState();
}

class _BottomSheetPedidoState extends State<_BottomSheetPedido> {
  late TextEditingController _nombreCtrl;
  late TextEditingController _telefonoCtrl;

  // ✅ FUSIÓN: dirección como solo lectura, soporta array 'direcciones' Y mapa plano 'direccion'
  String _calle = '';
  String _ciudad = '';
  bool _sinDireccion = false;

  bool _enviando = false;
  bool _yaEnvio = false;

  @override
  void initState() {
    super.initState();
    final d = widget.datosUsuario;

    _nombreCtrl = TextEditingController(text: d?['nombre'] ?? '');
    _telefonoCtrl = TextEditingController(text: '${d?['telefono'] ?? ''}');

    // ✅ FUSIÓN: primero intentar leer desde array 'direcciones' (formato nuevo)
    final lista = d?['direcciones'] as List<dynamic>? ?? [];
    if (lista.isNotEmpty) {
      final principal = lista.firstWhere(
        (e) => e['principal'] == true,
        orElse: () => lista.first,
      );
      _calle = principal['calle'] ?? '';
      _ciudad = principal['ciudad'] ?? '';
    } else {
      // ✅ FUSIÓN: fallback al mapa plano 'direccion' (formato anterior)
      final dir = d?['direccion'] as Map<String, dynamic>? ?? {};
      _calle = dir['calle'] ?? '';
      _ciudad = dir['ciudad'] ?? '';
    }

    _sinDireccion = _calle.isEmpty && _ciudad.isEmpty;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (_enviando || _yaEnvio) return;
    _yaEnvio = true;

    if (_nombreCtrl.text.trim().isEmpty ||
        _telefonoCtrl.text.trim().isEmpty ||
        _calle.isEmpty ||
        _ciudad.isEmpty) {
      _yaEnvio = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Completa tus datos. Ve a Perfil → Mis Direcciones para agregar una dirección.'),
          backgroundColor: Colors.orange[800],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() => _enviando = true);

    // Actualizar nombre y teléfono en Firestore si cambió
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final queryClientes = await FirebaseFirestore.instance
            .collection('clientes')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();
        if (queryClientes.docs.isNotEmpty) {
          await queryClientes.docs.first.reference.update({
            'nombre': _nombreCtrl.text.trim(),
            'telefono': _telefonoCtrl.text.trim(),
          });
        } else {
          await FirebaseFirestore.instance
              .collection('usuarios')
              .doc(user.uid)
              .update({
            'nombre': _nombreCtrl.text.trim(),
            'telefono': _telefonoCtrl.text.trim(),
          });
        }
      } catch (_) {}
    }

    if (!mounted) return;

    final nombre = _nombreCtrl.text.trim();
    final telefono = _telefonoCtrl.text.trim();

    Navigator.pop(context);

    await widget.onEnviar(
      nombre: nombre,
      telefono: telefono,
      calle: _calle,
      ciudad: _ciudad,
    );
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
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Confirmar pedido',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87),
            ),
            const SizedBox(height: 4),
            Text(
              'Verifica tus datos antes de enviar',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),

            // ── Resumen productos ─────────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.teal.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.receipt_long,
                          color: Colors.teal, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${widget.items.length} producto${widget.items.length != 1 ? 's' : ''}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, color: Colors.teal),
                      ),
                      const Spacer(),
                      Text(
                        'Total: S/ ${widget.total.toStringAsFixed(2)}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.teal[800],
                            fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...widget.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '- ${item.cantidad}x ${item.nombre}  S/ ${(item.precio * item.cantidad).toStringAsFixed(2)}',
                        style:
                            TextStyle(fontSize: 12, color: Colors.teal[700]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Datos del cliente (editables) ─────────────
            _seccionTitulo(Icons.person_outline, 'Datos del cliente'),
            const SizedBox(height: 10),
            _campoEditable(_nombreCtrl, 'Nombre completo', Icons.person_outline),
            const SizedBox(height: 10),
            _campoEditable(_telefonoCtrl, 'Teléfono', Icons.phone_outlined,
                tipo: TextInputType.phone),
            const SizedBox(height: 20),

            // ── Dirección de entrega (solo lectura) ───────
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: Colors.teal, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'Dirección de entrega',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (_sinDireccion)
              // ── Aviso si no tiene dirección guardada ──
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Colors.orange[700], size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No tienes una dirección guardada.\nVe a Perfil → Mis Direcciones para agregarla.',
                        style: TextStyle(
                            fontSize: 13, color: Colors.orange[800]),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              _campoSoloLectura(
                  _calle, 'Calle / Dirección', Icons.home_outlined),
              const SizedBox(height: 10),
              _campoSoloLectura(
                  _ciudad, 'Ciudad', Icons.location_city_outlined),
            ],

            const SizedBox(height: 24),

            // ── Botón enviar ──────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _enviando ? null : _confirmar,
                icon: _enviando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 22),
                label: Text(
                  _enviando ? 'Enviando...' : 'Enviar por WhatsApp',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  elevation: 2,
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

  Widget _seccionTitulo(IconData icono, String texto) {
    return Row(
      children: [
        Icon(icono, color: Colors.teal, size: 18),
        const SizedBox(width: 8),
        Text(texto,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
      ],
    );
  }

  Widget _campoEditable(
    TextEditingController ctrl,
    String label,
    IconData icono, {
    TextInputType tipo = TextInputType.text,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: tipo,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icono, color: Colors.teal, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.teal, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      ),
    );
  }

  // ✅ FUSIÓN: dirección como solo lectura con fondo gris
  Widget _campoSoloLectura(String valor, String label, IconData icono) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Icon(icono, color: Colors.grey[500], size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey[500])),
                const SizedBox(height: 2),
                Text(
                  valor.isNotEmpty ? valor : '—',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.lock_outline, size: 16, color: Colors.grey[400]),
        ],
      ),
    );
  }
}