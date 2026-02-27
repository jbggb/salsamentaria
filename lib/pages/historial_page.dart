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
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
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
          Text(
            'Inicia sesión para ver tu historial',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey[600]),
          ),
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
          .where('idCliente', isEqualTo: uid)
          .orderBy('fechaPedido', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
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
            return _PedidoCard(pedido: pedido);
          },
        );
      },
    );
  }
}

class _PedidoCard extends StatelessWidget {
  final Map<String, dynamic> pedido;

  const _PedidoCard({required this.pedido});

  @override
  Widget build(BuildContext context) {
    final fechaPedido = _formatearFecha(pedido['fechaPedido']);
    final estado = pedido['estado'] ?? 'pendiente';
    final totalArticulos = (pedido['totalArticulos'] as num?)?.toInt() ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.teal[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.receipt_long, color: Colors.teal[700], size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pedido del $fechaPedido',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(
                            pedido['nombreCliente'] ?? '',
                            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getColorEstado(estado),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getNombreEstado(estado),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),

              const Divider(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _InfoChip(
                    icon: Icons.shopping_bag,
                    label: '$totalArticulos artículo${totalArticulos != 1 ? 's' : ''}',
                  ),
                  Text(
                    'S/ ${(pedido['total'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('Ver detalles',
                      style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.w600)),
                  Icon(Icons.chevron_right, color: Colors.teal[700]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarDetalles(BuildContext context) {
    final idPedido = pedido['idPedido'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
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
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('detalle_pedido')
                      .where('idPedido', isEqualTo: idPedido)
                      .snapshots(),
                  builder: (context, detallesSnapshot) {
                    final detalles = detallesSnapshot.data?.docs ?? [];

                    return ListView(
                      controller: controller,
                      padding: const EdgeInsets.all(20),
                      children: [
                        const Text('Detalles del Pedido',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(_formatearFecha(pedido['fechaPedido']),
                            style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                        const SizedBox(height: 20),

                        _buildDetalleRow('Estado', _getNombreEstado(pedido['estado']),
                            color: _getColorEstado(pedido['estado'])),
                        const Divider(height: 24),

                        const Text('Información de Entrega',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        _buildDetalleRow('Cliente', pedido['nombreCliente'] ?? 'N/A'),
                        _buildDetalleRow('Teléfono', pedido['telefonoContacto'] ?? 'N/A'),
                        _buildDetalleRow('Dirección', pedido['direccionEntrega'] ?? 'N/A'),

                        const Divider(height: 24),

                        const Text('Productos',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),

                        if (detallesSnapshot.connectionState == ConnectionState.waiting)
                          const Center(child: CircularProgressIndicator())
                        else if (detalles.isEmpty)
                          // Fallback al array 'items' si no hay detalle_pedido
                          ...((pedido['items'] as List<dynamic>? ?? [])
                              .cast<Map<String, dynamic>>()
                              .map((item) => _buildProductoItem({
                                    'nombreProducto': item['nombre'],
                                    'cantidad': item['cantidad'],
                                    'subtotal': item['subtotal'],
                                  })))
                        else
                          ...detalles.map((doc) =>
                              _buildProductoItem(doc.data() as Map<String, dynamic>)),

                        const Divider(height: 24),
                        _buildDetalleRow(
                          'TOTAL',
                          'S/ ${(pedido['total'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                          bold: true,
                          fontSize: 20,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetalleRow(String label, String value,
      {bool bold = false, double fontSize = 14, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: fontSize, color: Colors.grey[700])),
          Flexible(
            child: Text(value,
                style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                    color: color),
                textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  Widget _buildProductoItem(Map<String, dynamic> detalle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.teal[50], borderRadius: BorderRadius.circular(8)),
            child: Text(
              '${detalle['cantidad']}x',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.teal[700], fontSize: 16),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(detalle['nombreProducto'] ?? 'N/A',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          ),
          Text(
            'S/ ${(detalle['subtotal'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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

  // ✅ Solo 3 estados: pendiente, confirmado, entregado
  String _getNombreEstado(String? estado) {
    switch (estado) {
      case 'pendiente': return 'Pendiente';
      case 'confirmado': return 'Confirmado';
      case 'entregado': return 'Entregado';
      case 'cancelado': return 'Cancelado';
      default: return estado ?? 'Desconocido';
    }
  }

  Color _getColorEstado(String? estado) {
    switch (estado) {
      case 'pendiente': return Colors.orange;
      case 'confirmado': return Colors.blue;
      case 'entregado': return Colors.green;
      case 'cancelado': return Colors.red;
      default: return Colors.grey;
    }
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[700])),
      ],
    );
  }
}