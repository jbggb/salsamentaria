import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_carrito.dart';
import 'login_page.dart';
import 'detalle_producto_page.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/carrito_service.dart';
import 'package:intl/intl.dart';

// Esta pantalla es la página del carrito de compras.
// Recibe la lista de items que el usuario agregó y muestra el resumen del pedido.
class CarritoPage extends StatefulWidget {
  final List<ItemCarrito> items;
  final ValueNotifier<bool> estaLogueadoNotifier; // Para saber si el usuario está logueado en tiempo real
  final VoidCallback onLogin;
  final VoidCallback onActualizarCarrito; // Se llama cuando se modifica el carrito para actualizar el ícono con el contador
  final VoidCallback onVolverAlCatalogo;
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final int totalCarrito; // Número total de items en el carrito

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

  // Calculo el total sumando precio * cantidad de cada producto
  double get total => widget.items.fold(
        0.0,
        (sum, item) => sum + (item.precio * item.cantidad),
      );

  // Al tocar un producto del carrito, navego a su página de detalle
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

  // Construyo la imagen del producto: puede ser una URL de internet o un asset local
  Widget _buildImagen(String imagen) {
    final esUrl = imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) {
      // Si es una URL, cargo la imagen desde internet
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
      // Si no es URL pero tiene valor, intento cargarla como asset local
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
    // Si no hay imagen, muestro un ícono por defecto
    return Container(
      color: Colors.grey[100],
      child: Icon(Icons.shopping_bag, color: Colors.grey[400], size: 28),
    );
  }

  // Elimino un item del carrito por su posición y notifico al widget padre
  void _eliminarItem(int index) {
    setState(() => widget.items.removeAt(index));
    widget.onActualizarCarrito();
  }

  // Abro el panel de confirmación del pedido.
  // Antes de mostrarlo, busco los datos del usuario en Firestore
  // para rellenar el formulario automáticamente.
  Future<void> _mostrarConfirmacionPedido() async {
    if (widget.items.isEmpty) {
      _mostrarMensaje('El carrito está vacío', Icons.warning, Colors.orange);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    Map<String, dynamic>? datosUsuario;

    if (user != null) {
      try {
        // Primero busco en la colección 'clientes' por email
        final queryClientes = await FirebaseFirestore.instance
            .collection('clientes')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();
        if (queryClientes.docs.isNotEmpty) {
          datosUsuario = queryClientes.docs.first.data();
        }
      } catch (_) {}

      // Si no lo encuentro en 'clientes', busco en 'usuarios' por UID
      if (datosUsuario == null) {
        final docUsuario = await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(user.uid)
            .get();
        datosUsuario = docUsuario.data();
      }
    }

    if (!mounted) return;

    // Muestro el bottom sheet con el resumen del pedido y los datos del usuario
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

  // Envío el pedido por WhatsApp al número de la tienda.
  // Primero lo registro en Firestore y luego armo el mensaje con el detalle.
  Future<void> _enviarPorWhatsApp({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
  }) async {
    // Hago una copia de los items antes de limpiar el carrito
    final itemsCopia = List<ItemCarrito>.from(widget.items);
    final totalCopia = itemsCopia.fold(
        0.0, (sum, item) => sum + (item.precio * item.cantidad));

    // Registro el pedido en Firestore antes de enviar el WhatsApp
    await _registrarPedido(
      nombre: nombre,
      telefono: telefono,
      calle: calle,
      ciudad: ciudad,
      itemsParaRegistrar: itemsCopia,
      totalParaRegistrar: totalCopia,
    );

    // Armo el mensaje de WhatsApp con todos los datos del pedido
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

    // Número de WhatsApp de la tienda con código de país incluido
    const numeroWhatsApp = '+573219728449';
    final url =
        'https://wa.me/$numeroWhatsApp?text=${Uri.encodeComponent(msg)}';

    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        // Abro WhatsApp en la app externa del celular
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _mostrarMensaje('No se puede abrir WhatsApp', Icons.error, Colors.red);
      }
    } catch (e) {
      _mostrarMensaje('Error: $e', Icons.error, Colors.red);
    }
  }

  // ══════════════════════════════════════════════════════════════════════════════
  // IMPORTANTE - FIX STOCK:
  // Se cambió la lógica de guardado para:
  //   1. Guardar TODOS los detalles primero
  //   2. Guardar el pedido COMPLETO con idsDetalles en UNA SOLA operación
  // 
  // Antes: set() → update() dispara onPedidoUpdated dos veces
  // Ahora: set() una sola vez con todos los datos
  //
  // Esto evita que onPedidoUpdated vea cambios falsos de estado
  // y descuente stock antes de que el admin confirme el pedido
  // ══════════════════════════════════════════════════════════════════════════════
  Future<void> _registrarPedido({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
    required List<ItemCarrito> itemsParaRegistrar,
    required double totalParaRegistrar,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // Solo registro si el usuario está autenticado

    try {
      // Creo el documento del pedido con un ID generado automáticamente por Firestore
      final pedidoRef = FirebaseFirestore.instance.collection('pedido').doc();
      final idPedido = pedidoRef.id;
      final ahora = DateTime.now();

      // El número de pedido es legible, por ejemplo: PED-20241215-1430
      final numeroPedido = 'PED-${DateFormat('yyyyMMdd-HHmm').format(ahora)}';

      // Cuento la cantidad total de artículos (suma de todas las cantidades)
      int totalArticulos = itemsParaRegistrar.fold(0, (s, i) => s + i.cantidad);

      // ═════════════════════════════════════════════════════════════════════════
      // PASO 1: Guardo cada producto del pedido como un documento separado
      // en 'detalle_pedido' PRIMERO
      // ═════════════════════════════════════════════════════════════════════════
      List<String> idsDetalles = [];
      for (var item in itemsParaRegistrar) {
        final detalleRef =
            FirebaseFirestore.instance.collection('detalle_pedido').doc();
        final idDetalle = detalleRef.id;
        idsDetalles.add(idDetalle);

        await detalleRef.set({
          'idDetalle': idDetalle,
          'idPedido': idPedido,            // Referencia al pedido padre
          'numeroPedido': numeroPedido,
          'idProducto': item.idProducto,
          'nombreProducto': item.nombre,   // PedidosPage muestra este nombre
          'cantidad': item.cantidad,
          'precioUnitario': item.precio,
          'subtotal': item.precio * item.cantidad,
          'imagen': item.imagen,
          'fechaRegistro': FieldValue.serverTimestamp(),
        });
      }

      // ═════════════════════════════════════════════════════════════════════════
      // PASO 2: Guardo el pedido COMPLETO incluyendo idsDetalles en UNA SOLA
      // operación con .set()
      //
      // Esto es crítico para evitar disparar onPedidoUpdated dos veces:
      //   - Antes (incorrecto): set() → update() = dos actualizaciones
      //   - Ahora (correcto):   set() con todo = una sola actualización
      //
      // ═════════════════════════════════════════════════════════════════════════
      await pedidoRef.set({
        'idPedido': idPedido,
        'numeroPedido': numeroPedido,
        'idCliente': user.uid,               // HistorialPage filtra pedidos por este campo
        'nombreCliente': nombre,              // PedidosPage muestra el nombre aquí
        'telefonoContacto': telefono,         // PedidosPage muestra el teléfono aquí
        'direccionEntrega': '$calle, $ciudad',// PedidosPage muestra la dirección aquí
        'total': totalParaRegistrar,
        'subtotal': totalParaRegistrar,
        'descuento': 0.0,
        'totalArticulos': totalArticulos,
        'estado': 'pendiente',       // ✅ Estado inicial correcto
        'estadoPago': 'pendiente',
        'metodoPago': 'efectivo',
        'canal': 'whatsapp',         // Este pedido se hizo por WhatsApp
        'observaciones': '',
        'cancelado': false,
        'fechaPedido': FieldValue.serverTimestamp(),    // Ambas apps ordenan por esta fecha
        'fechaCreacion': FieldValue.serverTimestamp(),
        'fechaActualizacion': FieldValue.serverTimestamp(),
        'año': ahora.year,
        'mes': ahora.month,
        'dia': ahora.day,
        'idsDetalles': idsDetalles,           // ✅ Se guarda desde el inicio
        'cantidadDetalles': idsDetalles.length,
      });

      // Limpio el carrito local y en el servicio de persistencia
      await CarritoService.borrar();
      setState(() => widget.items.clear());
      widget.onActualizarCarrito(); // Actualizo el contador del carrito en la barra de navegación
    } catch (e) {
      debugPrint('Error al registrar pedido: $e');
    }
  }

  // Muestro un mensaje flotante (SnackBar) para dar feedback al usuario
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
      // Si el carrito está vacío muestro una pantalla especial, si tiene items muestro la lista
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
                _buildBottomSection(), // Sección fija abajo con el total y el botón de pedido
              ],
            ),
    );
  }

  // Pantalla que se muestra cuando el carrito no tiene ningún producto
  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 100, color: Colors.grey[300]),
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
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tarjeta visual de cada producto en el carrito.
  // Al tocarla va al detalle, y tiene un botón de eliminar a la derecha.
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
              // Imagen del producto en miniatura
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: _buildImagen(item.imagen),
                ),
              ),
              const SizedBox(width: 12),
              // Nombre, cantidad y precio unitario del producto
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
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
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
                        Icon(Icons.chevron_right, size: 16, color: Colors.grey[400]),
                      ],
                    ),
                  ],
                ),
              ),
              // Subtotal del item y botón de eliminar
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
                      child: Icon(Icons.delete_outline, color: Colors.red, size: 22),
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

  // Sección fija en la parte inferior con el total y el botón principal de acción.
  // Si el usuario está logueado muestra el botón de WhatsApp, si no, el de login.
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
            // Fila con la etiqueta "Total:" y el monto calculado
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
            // El botón cambia en tiempo real según si el usuario está logueado o no
            ValueListenableBuilder<bool>(
              valueListenable: widget.estaLogueadoNotifier,
              builder: (context, estaLogueado, _) {
                return SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: estaLogueado ? _buildBotonWhatsApp() : _buildBotonLogin(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Botón verde de WhatsApp para confirmar y enviar el pedido
  Widget _buildBotonWhatsApp() {
    return ElevatedButton.icon(
      onPressed: _mostrarConfirmacionPedido,
      icon: const Icon(Icons.message, size: 24),
      label: const Text(
        'Hacer pedido',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF25D366), // Color oficial de WhatsApp
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // Botón de login para usuarios que aún no han iniciado sesión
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ── Panel deslizable de confirmación del pedido ─────────────────────
// Se muestra desde abajo cuando el usuario toca "Hacer pedido".
// Permite revisar y editar los datos antes de enviar por WhatsApp.
class _BottomSheetPedido extends StatefulWidget {
  final List<ItemCarrito> items;
  final double total;
  final Map<String, dynamic>? datosUsuario; // Datos precargados desde Firestore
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

  String _calle = '';
  String _ciudad = '';
  bool _sinDireccion = false; // Indica si el usuario no tiene dirección guardada
  bool _enviando = false;     // Bloquea el botón mientras se procesa el pedido
  bool _yaEnvio = false;      // Previene doble envío si el usuario toca dos veces rápido

  @override
  void initState() {
    super.initState();
    final d = widget.datosUsuario;

    // Relleno los campos con los datos que ya tenía guardados el usuario
    _nombreCtrl = TextEditingController(text: d?['nombre'] ?? '');
    _telefonoCtrl = TextEditingController(text: '${d?['telefono'] ?? ''}');

    // Busco la dirección principal del usuario.
    // Primero reviso si tiene una lista de direcciones, si no, busco el campo 'direccion' simple.
    final lista = d?['direcciones'] as List<dynamic>? ?? [];
    if (lista.isNotEmpty) {
      final principal = lista.firstWhere(
        (e) => e['principal'] == true,
        orElse: () => lista.first, // Si ninguna está marcada como principal, uso la primera
      );
      _calle = principal['calle'] ?? '';
      _ciudad = principal['ciudad'] ?? '';
    } else {
      // Formato antiguo: dirección guardada como un mapa simple
      final dir = d?['direccion'] as Map<String, dynamic>? ?? {};
      _calle = dir['calle'] ?? '';
      _ciudad = dir['ciudad'] ?? '';
    }

    // Si no encontré ninguna dirección, muestro una advertencia al usuario
    _sinDireccion = _calle.isEmpty && _ciudad.isEmpty;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  // Valido los datos, actualizo el perfil del usuario en Firestore y envío el pedido
  Future<void> _confirmar() async {
    // Evito que se procese dos veces si el usuario toca el botón rápidamente
    if (_enviando || _yaEnvio) return;
    _yaEnvio = true;

    // Verifico que todos los campos obligatorios estén completos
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() => _enviando = true);

    // Actualizo el nombre y teléfono del usuario en Firestore por si los cambió aquí
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final queryClientes = await FirebaseFirestore.instance
            .collection('clientes')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();
        if (queryClientes.docs.isNotEmpty) {
          // Si existe en 'clientes', actualizo ese documento
          await queryClientes.docs.first.reference.update({
            'nombre': _nombreCtrl.text.trim(),
            'telefono': _telefonoCtrl.text.trim(),
          });
        } else {
          // Si no, actualizo en 'usuarios'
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

    // Cierro el panel antes de abrir WhatsApp para una experiencia más fluida
    Navigator.pop(context);

    // Llamo a la función del padre que registra en Firestore y abre WhatsApp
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
      // El padding inferior se adapta al teclado para que no tape los campos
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
            // Indicador visual de que este panel se puede deslizar hacia abajo para cerrarlo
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
                  fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 4),
            Text(
              'Verifica tus datos antes de enviar',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),

            // Resumen visual de los productos del pedido con el total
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
                      const Icon(Icons.receipt_long, color: Colors.teal, size: 18),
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
                  // Lista de productos con cantidad y subtotal de cada uno
                  ...widget.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '- ${item.cantidad}x ${item.nombre}  S/ ${(item.precio * item.cantidad).toStringAsFixed(2)}',
                        style: TextStyle(fontSize: 12, color: Colors.teal[700]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Campos editables: el usuario puede corregir su nombre y teléfono
            _seccionTitulo(Icons.person_outline, 'Datos del cliente'),
            const SizedBox(height: 10),
            _campoEditable(_nombreCtrl, 'Nombre completo', Icons.person_outline),
            const SizedBox(height: 10),
            _campoEditable(_telefonoCtrl, 'Teléfono', Icons.phone_outlined,
                tipo: TextInputType.phone),
            const SizedBox(height: 20),

            Row(
              children: [
                const Icon(Icons.location_on_outlined, color: Colors.teal, size: 18),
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

            // Si no tiene dirección guardada, muestro una advertencia en naranja
            if (_sinDireccion)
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
                        style:
                            TextStyle(fontSize: 13, color: Colors.orange[800]),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              // La dirección no es editable aquí, solo se puede cambiar desde el perfil
              _campoSoloLectura(_calle, 'Calle / Dirección', Icons.home_outlined),
              const SizedBox(height: 10),
              _campoSoloLectura(_ciudad, 'Ciudad', Icons.location_city_outlined),
            ],

            const SizedBox(height: 24),

            // Botón de envío. Se deshabilita mientras se está procesando para evitar doble envío.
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

  // Widget reutilizable para los títulos de sección con ícono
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

  // Campo de texto editable con estilo consistente para nombre y teléfono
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

  // Campo de solo lectura para mostrar la dirección (con candado para indicar que no es editable aquí)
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
                    style: TextStyle(fontSize: 11, color: Colors.grey[500])),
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
          // El candado le indica al usuario que esta info viene de su perfil
          Icon(Icons.lock_outline, size: 16, color: Colors.grey[400]),
        ],
      ),
    );
  }
}