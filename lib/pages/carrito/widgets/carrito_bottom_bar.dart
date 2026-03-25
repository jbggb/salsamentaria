import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../login_page.dart';
import '../../../models/item_carrito.dart';
import '../../../widgets/app_notificacion.dart';

/// Barra fija inferior del carrito.
/// ✅ StatefulWidget para bloquear múltiples clicks mientras verifica stock.
class CarritoBottomBar extends StatefulWidget {
  final double total;
  final List<ItemCarrito> items;
  final ValueNotifier<bool> estaLogueadoNotifier;
  final VoidCallback onLogin;
  final VoidCallback onHacerPedido;

  static const double _minimoOrden = 50000;

  const CarritoBottomBar({
    super.key,
    required this.total,
    required this.items,
    required this.estaLogueadoNotifier,
    required this.onLogin,
    required this.onHacerPedido,
  });

  @override
  State<CarritoBottomBar> createState() => _CarritoBottomBarState();
}

class _CarritoBottomBarState extends State<CarritoBottomBar> {
  // ✅ Flag que bloquea cualquier click mientras se verifica stock
  bool _verificando = false;

  Future<String?> _verificarStock() async {
    for (final item in widget.items) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('productos')
            .doc(item.idProducto)
            .get();
        if (!doc.exists) return '${item.nombre}|agotado|${item.imagen}';
        final data = doc.data()!;
        final stock = (data['stock'] ?? data['cantidad'] ?? 0) as num;
        if (stock <= 0) return '${item.nombre}|agotado|${item.imagen}';
        if (item.cantidad > stock) {
          return '${item.nombre}|insuficiente|${item.imagen}|${stock.toInt()}';
        }
      } catch (_) {}
    }
    return null;
  }

  Future<void> _validarYPedido() async {
    if (_verificando) return;

    if (widget.total < CarritoBottomBar._minimoOrden) {
      AppNotificacion.minimoNoAlcanzado(
          context, widget.total, CarritoBottomBar._minimoOrden);
      return;
    }

    setState(() => _verificando = true);

    // ✅ Verificar stock SIN mostrar notificación overlay
    // El spinner en el botón ya le indica al usuario que está verificando
    final error = await _verificarStock();

    if (!mounted) return;
    setState(() => _verificando = false);
    if (!context.mounted) return;

    if (error != null) {
      final partes = error.split('|');
      final nombre = partes[0];
      final tipo = partes[1];
      final imagen =
          partes.length > 2 && partes[2].isNotEmpty ? partes[2] : null;

      if (tipo == 'agotado') {
        AppNotificacion.stockAgotado(context, nombre, imagen: imagen);
      } else {
        final disponible =
            partes.length > 3 ? int.tryParse(partes[3]) ?? 0 : 0;
        AppNotificacion.stockInsuficiente(context, nombre, disponible,
            imagen: imagen);
      }
      return;
    }

    // ✅ Todo OK — mostrar éxito brevemente y abrir el sheet
    AppNotificacion.mostrar(
      context,
      titulo: 'Stock verificado ✓',
      subtitulo: 'Todos los productos están disponibles',
      tipo: TipoNotificacion.exito,
      duracion: const Duration(seconds: 2),
    );

    widget.onHacerPedido();
  }

  @override
  Widget build(BuildContext context) {
    final falta = widget.total < CarritoBottomBar._minimoOrden
        ? CarritoBottomBar._minimoOrden - widget.total
        : 0.0;
    final progreso =
        (widget.total / CarritoBottomBar._minimoOrden).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.total < CarritoBottomBar._minimoOrden) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Mínimo de pedido',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  Text('Faltan ${FormatoCOP.formato(falta)}',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange[700],
                          fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progreso,
                  backgroundColor: Colors.grey[200],
                  color: Colors.orange[600],
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 12),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total:',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                Text(
                  FormatoCOP.formato(widget.total),
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: widget.total >= CarritoBottomBar._minimoOrden
                          ? Colors.teal
                          : Colors.orange[700]),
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
                      ? _botonPedido(context)
                      : _botonLogin(context),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _botonPedido(BuildContext context) {
    final habilitado =
        widget.total >= CarritoBottomBar._minimoOrden && !_verificando;

    return ElevatedButton.icon(
      // ✅ onPressed null cuando está verificando — imposible hacer click
      onPressed: habilitado ? _validarYPedido : null,
      icon: _verificando
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2))
          : const Icon(Icons.message, size: 24),
      label: Text(
        _verificando
            ? 'Verificando...'
            : widget.total >= CarritoBottomBar._minimoOrden
                ? 'Hacer pedido'
                : 'Mínimo ${FormatoCOP.formato(CarritoBottomBar._minimoOrden)}',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: habilitado ? const Color(0xFF25D366) : Colors.grey[300],
        foregroundColor: habilitado ? Colors.white : Colors.grey[600],
        elevation: habilitado ? 3 : 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _botonLogin(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => LoginPage(onLogin: widget.onLogin))),
      icon: const Icon(Icons.lock_open, size: 24),
      label: const Text('Iniciar sesión para continuar',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}