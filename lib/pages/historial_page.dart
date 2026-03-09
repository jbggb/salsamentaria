import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class HistorialPage extends StatefulWidget {
  const HistorialPage({super.key});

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
        title: const Text(
          'Historial de Pedidos',
          style: TextStyle(
              color: Colors.black87, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final user = authSnapshot.data;
          if (user == null) return _buildNoLogueado();
          return _buildHistorialPedidos(user.uid);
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
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600])),
          const SizedBox(height: 10),
          Text('Tus pedidos aparecerán aquí',
              style: TextStyle(fontSize: 14, color: Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildHistorialPedidos(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('pedido')
          .where('idCliente', isEqualTo: uid) // ✅ campo correcto
          .orderBy('fechaPedido', descending: true) // ✅ campo correcto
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
          return const Center(
              child: CircularProgressIndicator(color: Colors.teal));
        }

        final pedidos = snapshot.data!.docs;

        if (pedidos.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined,
                    size: 100, color: Colors.grey[300]),
                const SizedBox(height: 20),
                Text('No hay pedidos aún',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[600])),
                const SizedBox(height: 10),
                Text('Tus pedidos aparecerán aquí',
                    style:
                        TextStyle(fontSize: 14, color: Colors.grey[500])),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: pedidos.length,
          itemBuilder: (context, index) {
            final pedido = pedidos[index].data() as Map<String, dynamic>;
            return _PedidoCard(pedido: pedido);
          },
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════
class _PedidoCard extends StatelessWidget {
  final Map<String, dynamic> pedido;

  const _PedidoCard({required this.pedido});

  @override
  Widget build(BuildContext context) {
    final fecha = _formatearFecha(pedido['fechaPedido']);
    final estado = pedido['estado'] ?? 'pendiente';
    final totalArticulos =
        (pedido['totalArticulos'] as num?)?.toInt() ?? 0;
    final total = (pedido['total'] as num?)?.toDouble() ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _mostrarDetalles(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ───────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: Colors.teal.shade50,
                          borderRadius: BorderRadius.circular(8)),
                      child: Icon(Icons.receipt_long,
                          color: Colors.teal[700], size: 22),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pedido['numeroPedido'] ?? 'Sin número',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                        Text(fecha,
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[500])),
                      ],
                    ),
                  ]),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _getColorEstado(estado),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(_getNombreEstado(estado),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11)),
                  ),
                ],
              ),

              const Divider(height: 20),

              // ── Info ─────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Icon(Icons.shopping_bag_outlined,
                        size: 16, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text('$totalArticulos artículos',
                        style: TextStyle(
                            fontSize: 13, color: Colors.grey[600])),
                  ]),
                  Text(
                    '\$${total.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal),
                  ),
                ],
              ),

              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Icon(Icons.person_outline,
                        size: 14, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text(pedido['nombreCliente'] ?? '',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey[500])),
                  ]),
                  Row(children: [
                    Text('Ver detalles',
                        style: TextStyle(
                            color: Colors.teal[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                    Icon(Icons.chevron_right,
                        color: Colors.teal[700], size: 18),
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
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    // Título
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          pedido['numeroPedido'] ?? 'Detalle',
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: _getColorEstado(estado),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(_getNombreEstado(estado),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatearFecha(pedido['fechaPedido']),
                      style: TextStyle(
                          color: Colors.grey[500], fontSize: 13),
                    ),

                    const SizedBox(height: 16),

                    // Info entrega
                    _buildSeccion('Información de entrega', [
                      _buildFila('Cliente',
                          pedido['nombreCliente'] ?? 'N/A'),
                      _buildFila('Teléfono',
                          pedido['telefonoContacto'] ?? 'N/A'),
                      _buildFila('Dirección',
                          pedido['direccionEntrega'] ?? 'N/A'),
                      _buildFila('Método de pago',
                          pedido['metodoPago'] ?? 'N/A'),
                      if ((pedido['observaciones'] ?? '').toString().isNotEmpty)
                        _buildFila('Observaciones',
                            pedido['observaciones']),
                    ]),

                    const SizedBox(height: 16),

                    // Productos desde detalle_pedido
                    const Text('Productos',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),

                    if (idsDetalles.isEmpty)
                      Text('Sin detalles disponibles',
                          style: TextStyle(color: Colors.grey[500]))
                    else
                      ...idsDetalles.map((idDetalle) =>
                          _DetalleItem(idDetalle: idDetalle.toString())),

                    const Divider(height: 24),

                    // Totales
                    if ((pedido['descuento'] ?? 0) > 0)
                      _buildFila(
                        'Descuento',
                        '-\$${(pedido['descuento'] as num).toStringAsFixed(0)}',
                        color: Colors.green,
                      ),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        Text(
                          '\$${(pedido['total'] as num? ?? 0).toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal),
                        ),
                      ],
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

  Widget _buildSeccion(String titulo, List<Widget> filas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold)),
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
          Text(label,
              style:
                  TextStyle(color: Colors.grey[600], fontSize: 13)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: color)),
          ),
        ],
      ),
    );
  }

  String _formatearFecha(dynamic timestamp) {
    if (timestamp == null) return 'Sin fecha';
    try {
      return DateFormat('dd/MM/yyyy HH:mm')
          .format((timestamp as Timestamp).toDate());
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
      default: return Colors.grey;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// Carga cada item de detalle_pedido por su ID
// ══════════════════════════════════════════════════════════════
class _DetalleItem extends StatelessWidget {
  final String idDetalle;
  const _DetalleItem({required this.idDetalle});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('detalle_pedido')
          .doc(idDetalle)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(color: Colors.teal),
          );
        }
        if (!snapshot.data!.exists) return const SizedBox.shrink();

        final d = snapshot.data!.data() as Map<String, dynamic>;
        final nombre = d['nombreProducto'] ?? 'N/A'; // ✅ campo correcto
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
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(8)),
                child: Text('${cantidad}x',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.teal[700])),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(nombre,
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14)),
              ),
              Text(
                '\$${subtotal.toStringAsFixed(0)}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
        );
      },
    );
  }
}