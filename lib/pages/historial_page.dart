import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../widgets/app_notificacion.dart';

class HistorialPage extends StatefulWidget {
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final VoidCallback onIrAlCarrito;

  const HistorialPage({
    super.key,
    required this.alAgregar,
    required this.onIrAlCarrito,
  });

  @override
  State<HistorialPage> createState() => _HistorialPageState();
}

class _HistorialPageState extends State<HistorialPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Historial de Pedidos',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final user = authSnapshot.data;
          if (user == null) return _buildNoLogueado();
          return _buildHistorial(user.uid);
        },
      ),
    );
  }

  Widget _buildNoLogueado() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.login, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text('Inicia sesión para ver tu historial',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey[600])),
          const SizedBox(height: 10),
          Text('Tus pedidos aparecerán aquí',
              style: TextStyle(fontSize: 14, color: Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildHistorial(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('pedido')
          .where('idCliente', isEqualTo: uid)
          .orderBy('fechaPedido', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Error: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red)),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: Colors.teal));
        }

        final pedidos = snapshot.data!.docs;

        if (pedidos.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined, size: 100, color: Colors.grey[300]),
                const SizedBox(height: 20),
                Text('No hay pedidos aún',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey[600])),
                const SizedBox(height: 10),
                Text('Tus pedidos aparecerán aquí',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500])),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: pedidos.length,
          itemBuilder: (context, index) {
            final pedido = pedidos[index].data() as Map<String, dynamic>;
            return _PedidoCard(
              pedido: pedido,
              alAgregar: widget.alAgregar,
              onIrAlCarrito: widget.onIrAlCarrito,
            );
          },
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════
// TARJETA DE PEDIDO EN LA LISTA
// ══════════════════════════════════════════════════════════════
class _PedidoCard extends StatelessWidget {
  final Map<String, dynamic> pedido;
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final VoidCallback onIrAlCarrito;

  const _PedidoCard({
    required this.pedido,
    required this.alAgregar,
    required this.onIrAlCarrito,
  });

  @override
  Widget build(BuildContext context) {
    final fecha = _formatearFecha(pedido['fechaPedido']);
    final estado = pedido['estado'] ?? 'pendiente';
    final totalArticulos = (pedido['totalArticulos'] as num?)?.toInt() ?? 0;
    final total = (pedido['total'] as num?)?.toDouble() ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _mostrarDetalles(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: Colors.teal.shade50,
                          borderRadius: BorderRadius.circular(8)),
                      child: Icon(Icons.receipt_long, color: Colors.teal[700], size: 22),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pedido['numeroPedido'] ?? 'Sin número',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Text(fecha, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      ],
                    ),
                  ]),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _badgeEstado(estado),
                      // ✅ Badge de devolución si aplica
                      if (pedido['tieneDevolucion'] == true) ...[
                        const SizedBox(height: 4),
                        _badgeDevolucion(pedido),
                      ],
                    ],
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Icon(Icons.shopping_bag_outlined, size: 16, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text('$totalArticulos artículos',
                        style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                  ]),
                  Text(
                    FormatoCOP.formato(total),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Icon(Icons.person_outline, size: 14, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text(pedido['nombreCliente'] ?? '',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ]),
                  Row(children: [
                    Text('Ver detalles',
                        style: TextStyle(
                            color: Colors.teal[700], fontWeight: FontWeight.w600, fontSize: 13)),
                    Icon(Icons.chevron_right, color: Colors.teal[700], size: 18),
                  ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarDetalles(BuildContext context) {
    final estado = pedido['estado'] ?? 'pendiente';
    final idsDetalles = (pedido['idsDetalles'] as List?) ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(pedido['numeroPedido'] ?? 'Detalle',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        _badgeEstado(estado),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(_formatearFecha(pedido['fechaPedido']),
                        style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                    const SizedBox(height: 16),

                    // ✅ Sección devolución si aplica
                    if (pedido['tieneDevolucion'] == true)
                      _buildSeccionDevolucion(pedido),
                    if (pedido['tieneDevolucion'] == true)
                      const SizedBox(height: 16),
                    // Info entrega
                    _buildSeccion('Información de entrega', [
                      _buildFila('Cliente', pedido['nombreCliente'] ?? 'N/A'),
                      _buildFila('Teléfono', pedido['telefonoContacto'] ?? 'N/A'),
                      _buildFila('Dirección', pedido['direccionEntrega'] ?? 'N/A'),
                      _buildFila('Método de pago', pedido['metodoPago'] ?? 'N/A'),
                      if ((pedido['observaciones'] ?? '').toString().isNotEmpty)
                        _buildFila('Observaciones', pedido['observaciones']),
                    ]),
                    const SizedBox(height: 16),

                    // Productos
                    const Text('Productos',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),

                    if (idsDetalles.isEmpty)
                      Text('Sin detalles disponibles',
                          style: TextStyle(color: Colors.grey[500]))
                    else
                      ...idsDetalles.map((id) => _DetalleItem(idDetalle: id.toString())),

                    const Divider(height: 24),

                    // Descuento si aplica
                    if ((pedido['descuento'] ?? 0) > 0)
                      _buildFila(
                        'Descuento',
                        '-${FormatoCOP.formato((pedido['descuento'] as num).toDouble())}',
                        color: Colors.green,
                      ),

                    // Total
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Text(
                          FormatoCOP.formato((pedido['total'] as num? ?? 0).toDouble()),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── BOTÓN REPETIR PEDIDO ───────────────────────
                    _BotonRepetirPedido(
                      idsDetalles: idsDetalles.map((e) => e.toString()).toList(),
                      alAgregar: alAgregar,
                      onIrAlCarrito: () {
                        Navigator.pop(ctx);
                        onIrAlCarrito();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Badge adicional que muestra si el pedido tiene devolución
  Widget _badgeDevolucion(Map<String, dynamic> pedido) {
    final esReenvio = pedido['esReenvio'] == true;
    final color = esReenvio ? Colors.orange : Colors.blue;
    final label = esReenvio ? '↺ Reenvío' : '↩ Reembolso';
    final icono = esReenvio ? Icons.replay_outlined : Icons.currency_exchange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, size: 11, color: color),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.bold, color: color)),
      ]),
    );
  }

  Widget _badgeEstado(String estado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _getColorEstado(estado),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(_getNombreEstado(estado),
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }

  /// Sección visual de devolución en el detalle del pedido
  Widget _buildSeccionDevolucion(Map<String, dynamic> pedido) {
    final esReenvio = pedido['esReenvio'] == true;
    final resolucion = pedido['ultimaDevolucionRes']?.toString() ?? (esReenvio ? 'reenvio' : 'reembolso');
    final motivo = pedido['ultimaDevolucionMotivo']?.toString() ?? '';
    final color = esReenvio ? Colors.orange : Colors.blue;
    final label = esReenvio ? 'Reenvío en proceso' : 'Reembolso aplicado';
    final icono = esReenvio ? Icons.replay_outlined : Icons.currency_exchange;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icono, color: color, size: 18),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(fontSize: 14,
                  fontWeight: FontWeight.bold, color: color)),
        ]),
        if (motivo.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.info_outline, size: 14, color: color.withOpacity(0.7)),
            const SizedBox(width: 6),
            Expanded(child: Text('Motivo: $motivo',
                style: TextStyle(fontSize: 12,
                    color: color.withOpacity(0.9)))),
          ]),
        ],
        if (esReenvio) ...[
          const SizedBox(height: 6),
          Text('Tu pedido está siendo re-preparado.',
              style: TextStyle(fontSize: 12, color: Colors.orange[700])),
        ],
      ]),
    );
  }

  Widget _buildSeccion(String titulo, List<Widget> filas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(children: filas),
        ),
      ],
    );
  }

  Widget _buildFila(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w500, color: color)),
          ),
        ],
      ),
    );
  }

  String _formatearFecha(dynamic timestamp) {
    if (timestamp == null) return 'Sin fecha';
    try {
      return DateFormat('dd/MM/yyyy HH:mm').format((timestamp as Timestamp).toDate());
    } catch (_) {
      return 'Fecha inválida';
    }
  }

  String _getNombreEstado(String? estado) {
    switch (estado) {
      case 'pendiente': return 'Pendiente';
      case 'confirmado': return 'Confirmado';
      case 'preparando': return 'Preparando';
      case 'enviado': return 'En Camino';
      case 'entregado': return 'Entregado';
      case 'cancelado': return 'Cancelado';
      // ✅ Estados de devolución
      case 'devolucion_reenvio': return 'Reenvío en proceso';
      case 'devolucion_reembolso': return 'Reembolso';
      default: return estado ?? 'Desconocido';
    }
  }

  Color _getColorEstado(String? estado) {
    switch (estado) {
      case 'pendiente': return Colors.orange;
      case 'confirmado': return Colors.blue;
      case 'preparando': return Colors.purple;
      case 'enviado': return Colors.indigo;
      case 'entregado': return Colors.green;
      case 'cancelado': return Colors.red;
      case 'devolucion_reenvio': return Colors.orange;
      case 'devolucion_reembolso': return Colors.blue;
      default: return Colors.grey;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// BOTÓN REPETIR PEDIDO — valida stock y agrega al carrito
// ══════════════════════════════════════════════════════════════
class _BotonRepetirPedido extends StatefulWidget {
  final List<String> idsDetalles;
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final VoidCallback onIrAlCarrito;

  const _BotonRepetirPedido({
    required this.idsDetalles,
    required this.alAgregar,
    required this.onIrAlCarrito,
  });

  @override
  State<_BotonRepetirPedido> createState() => _BotonRepetirPedidoState();
}

class _BotonRepetirPedidoState extends State<_BotonRepetirPedido> {
  bool _cargando = false;

  Future<void> _repetirPedido() async {
    setState(() => _cargando = true);

    final db = FirebaseFirestore.instance;
    int agregados = 0;
    final List<String> sinStock = [];
    final List<String> noEncontrados = [];

    for (final idDetalle in widget.idsDetalles) {
      try {
        // 1. Leer el detalle del pedido
        final detalleDoc = await db.collection('detalle_pedido').doc(idDetalle).get();
        if (!detalleDoc.exists) continue;

        final detalle = detalleDoc.data()!;
        final idProducto = detalle['idProducto']?.toString() ?? '';
        final nombre = detalle['nombreProducto'] ?? 'Producto';
        final cantidad = (detalle['cantidad'] as num?)?.toInt() ?? 1;
        final precio = (detalle['precioUnitario'] as num?)?.toDouble() ??
            (detalle['subtotal'] as num?)?.toDouble() ?? 0.0;
        final imagen = detalle['imagen'] ?? '';
        final categoria = detalle['categoria'] ?? '';

        if (idProducto.isEmpty) continue;

        // 2. Verificar stock actual del producto
        final prodDoc = await db.collection('productos').doc(idProducto).get();
        if (!prodDoc.exists) {
          noEncontrados.add(nombre);
          continue;
        }

        final prod = prodDoc.data()!;
        final stock = (prod['stock'] ?? prod['cantidad'] ?? 0) as num;

        if (stock <= 0) {
          sinStock.add(nombre);
          continue;
        }

        // Si hay menos stock que lo pedido, agrega lo disponible
        final cantidadAgregar = cantidad > stock ? stock.toInt() : cantidad;

        widget.alAgregar(
          nombre,
          cantidadAgregar,
          precio,
          idProducto,
          imagen: imagen,
          categoria: categoria,
        );
        agregados++;

        if (cantidad > stock) {
          sinStock.add('$nombre (solo ${stock.toInt()} disponible)');
        }
      } catch (_) {
        continue;
      }
    }

    if (!mounted) return;
    setState(() => _cargando = false);

    // Mostrar resultado
    // Construir subtítulo con info de no encontrados y sin stock
    final List<String> problemas = [
      ...sinStock,
      if (noEncontrados.isNotEmpty) '${noEncontrados.length} producto(s) ya no disponible(s)',
    ];

    if (agregados == 0) {
      // Ninguno se pudo agregar
      AppNotificacion.mostrar(
        context,
        titulo: 'No se pudo repetir el pedido',
        subtitulo: problemas.isNotEmpty ? problemas.first : 'Productos sin stock',
        tipo: TipoNotificacion.stock,
        duracion: const Duration(seconds: 4),
      );
      return;
    }

    if (problemas.isNotEmpty) {
      // Algunos con stock, algunos sin
      AppNotificacion.mostrar(
        context,
        titulo: '$agregados producto${agregados != 1 ? "s" : ""} agregado${agregados != 1 ? "s" : ""}',
        subtitulo: '${problemas.length} no disponible(s): ${problemas.first}${problemas.length > 1 ? "..." : ""}',
        tipo: TipoNotificacion.advertencia,
        duracion: const Duration(seconds: 5),
      );
    } else {
      // Todos agregados exitosamente
      AppNotificacion.mostrar(
        context,
        titulo: '¡Pedido agregado al carrito!',
        subtitulo: '$agregados producto${agregados != 1 ? "s" : ""} listo${agregados != 1 ? "s" : ""} para confirmar',
        tipo: TipoNotificacion.carrito,
      );
    }

    if (agregados > 0) {
      await Future.delayed(const Duration(milliseconds: 800));
      widget.onIrAlCarrito();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _cargando ? null : _repetirPedido,
        icon: _cargando
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.replay_rounded, size: 22),
        label: Text(
          _cargando ? 'Agregando productos...' : 'Repetir este pedido',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// ITEM DE DETALLE (producto individual en la lista)
// ══════════════════════════════════════════════════════════════
class _DetalleItem extends StatelessWidget {
  final String idDetalle;
  const _DetalleItem({required this.idDetalle});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('detalle_pedido').doc(idDetalle).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(color: Colors.teal),
          );
        }
        if (!snapshot.data!.exists) return const SizedBox.shrink();

        final d = snapshot.data!.data() as Map<String, dynamic>;
        final nombre = d['nombreProducto'] ?? 'N/A';
        final cantidad = (d['cantidad'] as num?)?.toInt() ?? 0;
        final subtotal = (d['subtotal'] as num?)?.toDouble() ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(8)),
                child: Text('${cantidad}x',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700])),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(nombre,
                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
              ),
              Text(
                FormatoCOP.formato(subtotal),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
        );
      },
    );
  }
}