import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../widgets/app_notificacion.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/item_carrito.dart';
import '../../../services/carrito_service.dart';

/// Servicio de pedidos — contiene toda la lógica de negocio del carrito:
///   - Obtener / actualizar datos del usuario
///   - Registrar pedido + detalles en Firestore
///   - Generar mensaje y abrir WhatsApp
///   - Stream de historial de pedidos
class PedidoService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── CAMBIA ESTE NÚMERO ────────────────────────────────────
  static const String _numeroWhatsApp = '+573219728449';

  // ══════════════════════════════════════════════════════════
  // USUARIO
  // ══════════════════════════════════════════════════════════

  /// Busca datos del usuario logueado.
  /// Primero en 'clientes' (por email) y luego en 'usuarios' (por UID).
  Future<Map<String, dynamic>?> obtenerDatosUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      final q = await _db
          .collection('clientes')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .get();
      if (q.docs.isNotEmpty) return q.docs.first.data();
    } catch (_) {}
    final doc = await _db.collection('usuarios').doc(user.uid).get();
    return doc.data();
  }

  /// Actualiza nombre y teléfono del usuario.
  Future<void> actualizarDatosUsuario({
    required String nombre,
    required String telefono,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final q = await _db
          .collection('clientes')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .get();
      if (q.docs.isNotEmpty) {
        await q.docs.first.reference
            .update({'nombre': nombre, 'telefono': telefono});
      } else {
        await _db
            .collection('usuarios')
            .doc(user.uid)
            .update({'nombre': nombre, 'telefono': telefono});
      }
    } catch (_) {}
  }

  // ══════════════════════════════════════════════════════════
  // PEDIDO
  // ══════════════════════════════════════════════════════════

  String _generarNumeroPedido() =>
      'PED-${DateFormat('yyyyMMdd-HHmm').format(DateTime.now())}';

  /// Registra el pedido completo en Firestore.
  ///
  /// Estrategia de escritura (evita doble disparo de listeners):
  ///   1. Guarda todos los [detalle_pedido] primero
  ///   2. Guarda el pedido con [idsDetalles] en UNA SOLA operación .set()
  Future<Map<String, dynamic>> crearPedido({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
    required List<ItemCarrito> items,
    String metodoPago = 'efectivo',
    String? observaciones,
    VoidCallback? onCarritoLimpio,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return {'exito': false, 'mensaje': 'Usuario no autenticado'};
    }

    try {
      final pedidoRef = _db.collection('pedido').doc();
      final idPedido = pedidoRef.id;
      final ahora = DateTime.now();
      final numeroPedido = _generarNumeroPedido();
      final direccion = '$calle, $ciudad';

      final subtotal =
          items.fold(0.0, (sum, item) => sum + item.subtotal);
      final totalArticulos =
          items.fold(0, (sum, item) => sum + item.cantidad);

      // PASO 1 — Guardar detalles individuales primero
      final List<String> idsDetalles = [];
      for (final item in items) {
        final detalleRef = _db.collection('detalle_pedido').doc();
        idsDetalles.add(detalleRef.id);
        await detalleRef.set({
          'idDetalle': detalleRef.id,
          'idPedido': idPedido,
          'numeroPedido': numeroPedido,
          'idProducto': item.idProducto,
          'nombreProducto': item.nombre,
          'cantidad': item.cantidad,
          'precioUnitario': item.precio,
          'subtotal': item.subtotal,
          'imagen': item.imagen,
          'fechaRegistro': FieldValue.serverTimestamp(),
        });
      }

      // PASO 2 — Guardar pedido completo con idsDetalles en una sola op
      await pedidoRef.set({
        'idPedido': idPedido,
        'numeroPedido': numeroPedido,
        'idCliente': user.uid,
        'nombreCliente': nombre,
        'telefonoContacto': telefono,
        'direccionEntrega': direccion,
        'total': subtotal,
        'subtotal': subtotal,
        'descuento': 0.0,
        'totalArticulos': totalArticulos,
        'estado': 'pendiente',
        'estadoPago': 'pendiente',
        'metodoPago': metodoPago,
        'canal': 'whatsapp',
        'observaciones': observaciones ?? '',
        'actualizado_por': 'cliente',
        'cancelado': false,
        'fechaPedido': FieldValue.serverTimestamp(),
        'fechaCreacion': FieldValue.serverTimestamp(),
        'fechaActualizacion': FieldValue.serverTimestamp(),
        'año': ahora.year,
        'mes': ahora.month,
        'dia': ahora.day,
        'diaSemana': ahora.weekday,
        'idsDetalles': idsDetalles,
        'cantidadDetalles': idsDetalles.length,
      });

      // Limpiar carrito local
      await CarritoService.borrar();
      onCarritoLimpio?.call();

      return {
        'exito': true,
        'idPedido': idPedido,
        'numeroPedido': numeroPedido,
        'total': subtotal,
        'direccion': direccion,
        'mensaje': 'Pedido creado exitosamente',
      };
    } catch (e) {
      debugPrint('PedidoService.crearPedido error: $e');
      return {
        'exito': false,
        'error': e.toString(),
        'mensaje': 'Error al crear el pedido',
      };
    }
  }

  // ══════════════════════════════════════════════════════════
  // WHATSAPP
  // ══════════════════════════════════════════════════════════

  /// Genera el mensaje de WhatsApp con emojis y formato legible.
  String generarMensajeWhatsApp({
    required String numeroPedido,
    required String nombre,
    required String telefono,
    required String direccion,
    required List<ItemCarrito> items,
    required double total,
    String metodoPago = 'efectivo',
    String observaciones = '',
  }) {
    String msg = '¡Hola Granero del Norte! 👋\n\n';
    msg += 'Quiero confirmar mi pedido #$numeroPedido\n\n';
    msg += '📦 *Productos:*\n';
    for (final item in items) {
      msg +=
          '• ${item.cantidad}x ${item.nombre} — \$${item.subtotal.toStringAsFixed(0)}\n';
    }
    msg += '\n💰 *Total:* \$${total.toStringAsFixed(0)}\n\n';
    msg += '👤 *Cliente:* $nombre\n';
    msg += '📞 *Teléfono:* $telefono\n';
    msg += '📍 *Dirección:* $direccion\n';
    // Forma de pago con emoji según tipo
    final pagoLabel = metodoPago == 'datafono'
        ? 'Datáfono'
        : metodoPago == 'qr'
            ? 'Código QR'
            : 'Efectivo';
    msg += '💳 *Forma de pago:* $pagoLabel';
    if (observaciones.trim().isNotEmpty) {
      msg += '\n📝 *Observaciones:* ${observaciones.trim()}';
    }
    return msg;
  }

  /// Abre WhatsApp con el mensaje del pedido.
  /// Retorna mensaje de error o null si fue exitoso.
  Future<String?> enviarWhatsApp({
    required String numeroPedido,
    required String nombre,
    required String telefono,
    required String direccion,
    required List<ItemCarrito> items,
    required double total,
    String metodoPago = 'efectivo',
    String observaciones = '',
  }) async {
    final mensaje = generarMensajeWhatsApp(
      numeroPedido: numeroPedido,
      nombre: nombre,
      telefono: telefono,
      direccion: direccion,
      items: items,
      total: total,
      metodoPago: metodoPago,
      observaciones: observaciones,
    );
    final url =
        'https://wa.me/$_numeroWhatsApp?text=${Uri.encodeComponent(mensaje)}';
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return null;
      }
      return 'No se puede abrir WhatsApp';
    } catch (e) {
      return 'Error: $e';
    }
  }

  // ══════════════════════════════════════════════════════════
  // HISTORIAL
  // ══════════════════════════════════════════════════════════

  /// Stream de pedidos del cliente, ordenados por fecha descendente.
  /// Incluye campo [fechaPedidoFormateada] listo para mostrar en UI.
  Stream<List<Map<String, dynamic>>> obtenerPedidosCliente(
      String idCliente) {
    return _db
        .collection('pedido')
        .where('idCliente', isEqualTo: idCliente)
        .orderBy('fechaPedido', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) {
              final data = doc.data();
              if (data['fechaPedido'] != null) {
                final ts = data['fechaPedido'] as Timestamp;
                data['fechaPedidoFormateada'] =
                    DateFormat('dd/MM/yyyy HH:mm').format(ts.toDate());
              }
              return data;
            }).toList());
  }
}