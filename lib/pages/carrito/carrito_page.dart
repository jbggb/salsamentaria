import 'package:flutter/material.dart';
import '../../widgets/app_notificacion.dart';
import '../../services/conectividad_service.dart';
import '../../widgets/sin_conexion_overlay.dart';
import '../../models/item_carrito.dart';
import '../Detalle_producto_page.dart'; // lib/pages/Detalle_producto_page.dart
import 'services/pedido_service.dart';
import 'widgets/carrito_vacio.dart';
import 'widgets/carrito_bottom_bar.dart';
import 'widgets/item_carrito_card.dart';
import 'widgets/bottom_sheet_pedido.dart';

/// Página principal del carrito de compras.
/// Orquesta los widgets y delega la lógica a PedidoService.
class CarritoPage extends StatefulWidget {
  final List<ItemCarrito> items;
  final ValueNotifier<bool> estaLogueadoNotifier;
  final VoidCallback onLogin;
  final VoidCallback onActualizarCarrito;
  final VoidCallback onVolverAlCatalogo;
  final Function(String, int, double, String,
      {String imagen, String categoria}) alAgregar;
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
  // Total calculado en tiempo real
  double get _total => widget.items.fold(
      0.0, (sum, item) => sum + (item.precio * item.cantidad));

  // ── Navegar al detalle del producto ──────────────────────────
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

  // ── Eliminar item del carrito ─────────────────────────────────
  void _eliminarItem(int index) {
    setState(() => widget.items.removeAt(index));
    widget.onActualizarCarrito();
  }

  // ── Mostrar bottom sheet de confirmación ─────────────────────
  Future<void> _mostrarConfirmacion() async {
    if (widget.items.isEmpty) {
      AppNotificacion.advertencia(context, 'El carrito está vacío', subtitulo: 'Agrega productos desde el catálogo');
      return;
    }
    // ✅ Bloquear si no hay internet
    if (!ConectividadService().hayInternet) {
      RequiereConexion.mostrarMensaje(context, mensaje: 'Necesitas internet para hacer un pedido');
      return;
    }

    final datosUsuario = await PedidoService().obtenerDatosUsuario();
    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BottomSheetPedido(
        items: widget.items,
        total: _total,
        datosUsuario: datosUsuario,
        onEnviar: ({required String nombre, required String telefono, required String calle, required String ciudad, required String metodoPago, String observaciones = ''}) =>
          _procesarPedido(nombre: nombre, telefono: telefono, calle: calle, ciudad: ciudad, metodoPago: metodoPago, observaciones: observaciones),
      ),
    );
  }

  // ── Registrar en Firestore + enviar WhatsApp ──────────────────
  Future<void> _procesarPedido({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
    String metodoPago = 'efectivo',
    String observaciones = '',
  }) async {
    // Copia antes de limpiar
    final itemsCopia = List<ItemCarrito>.from(widget.items);

    final _service = PedidoService();

    // Registrar en Firestore
    final resultado = await _service.crearPedido(
      nombre: nombre,
      telefono: telefono,
      calle: calle,
      ciudad: ciudad,
      items: itemsCopia,
      metodoPago: metodoPago,
      observaciones: observaciones,
      onCarritoLimpio: () {
        setState(() => widget.items.clear());
        widget.onActualizarCarrito();
      },
    );

    if (!resultado['exito']) {
      if (mounted) _snack(resultado['mensaje'], Icons.error, Colors.red);
      return;
    }

    // Enviar WhatsApp
    final error = await _service.enviarWhatsApp(
      numeroPedido: resultado['numeroPedido'],
      nombre: nombre,
      telefono: telefono,
      direccion: resultado['direccion'],
      items: itemsCopia,
      total: resultado['total'],
    );

    if (error != null && mounted) {
      _snack(error, Icons.error, Colors.red);
    }
  }

  void _snack(String texto, IconData icono, Color color) {
    final tipo = color == Colors.red || color == Colors.red[700]
        ? TipoNotificacion.error
        : color == Colors.orange || color == Colors.orange[800]
            ? TipoNotificacion.advertencia
            : color == Colors.teal || color == Colors.green
                ? TipoNotificacion.exito
                : TipoNotificacion.info;
    AppNotificacion.mostrar(context, titulo: texto, tipo: tipo);
  }

  // ── Build ─────────────────────────────────────────────────────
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
              fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: widget.items.isEmpty
          ? CarritoVacio(onVolverAlCatalogo: widget.onVolverAlCatalogo)
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.items.length,
                    itemBuilder: (context, index) {
                      return ItemCarritoCard(
                        item: widget.items[index],
                        onTap: () => _abrirDetalle(widget.items[index]),
                        onEliminar: () => _eliminarItem(index),
                      );
                    },
                  ),
                ),
                CarritoBottomBar(
                  total: _total,
                  items: widget.items,
                  estaLogueadoNotifier: widget.estaLogueadoNotifier,
                  onLogin: widget.onLogin,
                  onHacerPedido: _mostrarConfirmacion,
                ),
              ],
            ),
    );
  }
}