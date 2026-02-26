import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/item_carrito.dart';

class PedidoService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Generar número de pedido único
  String _generarNumeroPedido() {
    final now = DateTime.now();
    return 'PED-${DateFormat('yyyyMMdd-HHmm').format(now)}';
  }

  /// Crear un nuevo pedido
  Future<Map<String, dynamic>> crearPedido({
    required String idCliente,
    required String nombreCliente,
    required String telefono,
    required String direccion,
    required List<ItemCarrito> items,
    String? observaciones,
  }) async {
    try {
      // Calcular totales
      double subtotal = items.fold(0.0, (sum, item) => sum + item.subtotal);
      int totalArticulos = items.fold(0, (sum, item) => sum + item.cantidad);

      // Crear ID y número de pedido
      final pedidoRef = _db.collection('pedido').doc();
      String idPedido = pedidoRef.id;
      String numeroPedido = _generarNumeroPedido();

      final ahora = DateTime.now();

      // Datos del pedido
      final datosPedido = {
        'idPedido': idPedido,
        'numeroPedido': numeroPedido,
        'idCliente': idCliente,
        'nombreCliente': nombreCliente,
        'telefonoContacto': telefono,
        'direccionEntrega': direccion,
        'fechaPedido': FieldValue.serverTimestamp(),
        'fechaCreacion': FieldValue.serverTimestamp(),
        'fechaActualizacion': FieldValue.serverTimestamp(),
        'estado': 'pendiente',
        'subtotal': subtotal,
        'descuento': 0.0,
        'total': subtotal,
        'totalArticulos': totalArticulos,
        'metodoPago': 'efectivo',
        'estadoPago': 'pendiente',
        'observaciones': observaciones ?? '',
        'actualizado_por': 'cliente',
        'cancelado': false,
        'año': ahora.year,
        'mes': ahora.month,
        'dia': ahora.day,
      };

      // Guardar pedido
      await pedidoRef.set(datosPedido);

      // Guardar detalles
      List<String> idsDetalles = [];

      for (var item in items) {
        final detalleRef = _db.collection('detalle_pedido').doc();
        String idDetalle = detalleRef.id;
        idsDetalles.add(idDetalle);

        await detalleRef.set({
          'idDetalle': idDetalle,
          'idPedido': idPedido,
          'numeroPedido': numeroPedido,
          'idProducto': item.idProducto,
          'nombreProducto': item.nombre,
          'cantidad': item.cantidad,
          'precioUnitario': item.precio,
          'subtotal': item.subtotal,
          'fechaRegistro': FieldValue.serverTimestamp(),
        });
      }

      // Actualizar con IDs de detalles
      await pedidoRef.update({
        'idsDetalles': idsDetalles,
        'cantidadDetalles': idsDetalles.length,
      });

      return {
        'exito': true,
        'idPedido': idPedido,
        'numeroPedido': numeroPedido,
        'total': subtotal,
        'mensaje': 'Pedido creado exitosamente',
      };
    } catch (e) {
      return {
        'exito': false,
        'error': e.toString(),
        'mensaje': 'Error al crear el pedido',
      };
    }
  }

  /// Obtener pedidos de un cliente
  Stream<List<Map<String, dynamic>>> obtenerPedidosCliente(String idCliente) {
    return _db
        .collection('pedido')
        .where('idCliente', isEqualTo: idCliente)
        .orderBy('fechaPedido', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        // Formatear fecha
        if (data['fechaPedido'] != null) {
          final timestamp = data['fechaPedido'] as Timestamp;
          data['fechaPedidoFormateada'] =
              DateFormat('dd/MM/yyyy HH:mm').format(timestamp.toDate());
        }
        return data;
      }).toList();
    });
  }

  /// Generar mensaje de WhatsApp
  String generarMensajeWhatsApp({
    required String numeroPedido,
    required String nombreCliente,
    required List<ItemCarrito> items,
    required double total,
    required String direccion,
    required String telefono,
  }) {
    String mensaje = '¡Hola El Gran Molino! 👋\n\n';
    mensaje += 'Quiero confirmar mi pedido #$numeroPedido\n\n';
    mensaje += '📦 *Productos:*\n';

    for (var item in items) {
      mensaje +=
          '• ${item.cantidad}x ${item.nombre} - \$${item.subtotal.toStringAsFixed(0)}\n';
    }

    mensaje += '\n💰 *Total:* \$${total.toStringAsFixed(0)}\n\n';
    mensaje += '👤 *Cliente:* $nombreCliente\n';
    mensaje += '📍 *Dirección:* $direccion\n';
    mensaje += '📞 *Teléfono:* $telefono';

    return mensaje;
  }
}