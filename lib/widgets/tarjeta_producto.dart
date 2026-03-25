import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'app_notificacion.dart';

class TarjetaProducto extends StatefulWidget {
  final String nombre;
  final double precio;
  final String subtexto;
  final String imagen;
  final int stock; // ✅ NUEVO
  final Function(int) onAdd;
  final VoidCallback? onTap;

  const TarjetaProducto({
    super.key,
    required this.nombre,
    required this.precio,
    required this.subtexto,
    required this.imagen,
    required this.onAdd,
    this.stock = 0, // ✅ NUEVO
    this.onTap,
  });

  @override
  State<TarjetaProducto> createState() => _TarjetaProductoState();
}

class _TarjetaProductoState extends State<TarjetaProducto>
    with SingleTickerProviderStateMixin {
  int contador = 1;
  final GlobalKey _cartButtonKey = GlobalKey();

  Widget _buildImagen({double? width, double? height}) {
    final esUrl = widget.imagen.startsWith('http://') ||
        widget.imagen.startsWith('https://');
    if (esUrl) {
      return CachedNetworkImage(
        imageUrl: widget.imagen,
        fit: BoxFit.cover,
        width: width ?? double.infinity,
        height: height,
        placeholder: (_, __) => Container(
          color: Colors.grey[100],
          child: const Center(child: CircularProgressIndicator(
              strokeWidth: 2, color: Colors.teal)),
        ),
        errorWidget: (_, __, ___) =>
            Center(child: Icon(Icons.image, size: 50, color: Colors.grey[400])),
      );
    }
    return Image.asset(
      widget.imagen,
      fit: BoxFit.cover,
      width: width ?? double.infinity,
      height: height,
      errorBuilder: (_, __, ___) =>
          Center(child: Icon(Icons.image, size: 50, color: Colors.grey[400])),
    );
  }

  void _lanzarAnimacionCarrito() {
    final RenderBox? cartBox =
        _cartButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (cartBox == null) return;
    final cartPos = cartBox.localToGlobal(Offset.zero);
    final cartCenter = Offset(
      cartPos.dx + cartBox.size.width / 2,
      cartPos.dy + cartBox.size.height / 2,
    );
    final screenSize = MediaQuery.of(context).size;
    final destino = Offset(
      screenSize.width * 0.375,
      screenSize.height - 80 + 20,
    );
    _mostrarVuelo(
      context: context,
      origen: cartCenter,
      destino: destino,
      imagen: widget.imagen,
    );
  }

  void _mostrarVuelo({
    required BuildContext context,
    required Offset origen,
    required Offset destino,
    required String imagen,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AnimacionVuelo(
        origen: origen,
        destino: destino,
        imagen: imagen,
        onDone: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final sinStock = widget.stock <= 0;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Imagen ───────────────────────────────────────
              Expanded(
                flex: 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: Colors.grey[100],
                      child: _buildImagen(),
                    ),
                    // ✅ Overlay gris si sin stock
                    if (sinStock)
                      Container(
                        color: Colors.white.withOpacity(0.55),
                      ),
                    // ✅ Badge "Sin stock"
                    if (sinStock)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.red.shade600,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Sin stock',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    // ✅ Badge "Últimas X" si stock <= 10
                    if (!sinStock && widget.stock <= 10)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade700,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '¡Últimas ${widget.stock}!',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ── Info ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.nombre,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtexto,
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      FormatoCOP.formato(widget.precio),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                          fontSize: 14),
                    ),
                    const SizedBox(height: 8),

                    // ── Contador + botón ──────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 30,
                            decoration: BoxDecoration(
                              color: sinStock
                                  ? Colors.grey[100]
                                  : Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceEvenly,
                              children: [
                                GestureDetector(
                                  onTap: sinStock
                                      ? null
                                      : () {
                                          if (contador > 1)
                                            setState(() => contador--);
                                        },
                                  child: Icon(Icons.remove,
                                      size: 18,
                                      color: sinStock
                                          ? Colors.grey[400]
                                          : Colors.red),
                                ),
                                Text(
                                  sinStock ? '-' : '$contador',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: sinStock
                                          ? Colors.grey[400]
                                          : Colors.black87),
                                ),
                                GestureDetector(
                                  onTap: sinStock
                                      ? null
                                      : () {
                                          if (contador < widget.stock)
                                            setState(() => contador++);
                                        },
                                  child: Icon(Icons.add,
                                      size: 18,
                                      color: sinStock
                                          ? Colors.grey[400]
                                          : Colors.teal),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // ✅ Botón bloqueado si sin stock
                        GestureDetector(
                          key: _cartButtonKey,
                          onTap: sinStock
                              ? null
                              : () {
                                  _lanzarAnimacionCarrito();
                                  widget.onAdd(contador);
                                  setState(() => contador = 1);
                                },
                          child: Container(
                            height: 32,
                            width: 32,
                            decoration: BoxDecoration(
                              color: sinStock
                                  ? Colors.grey[300]
                                  : Colors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              sinStock
                                  ? Icons.remove_shopping_cart
                                  : Icons.shopping_cart,
                              size: 16,
                              color: sinStock
                                  ? Colors.grey[500]
                                  : Colors.white,
                            ),
                          ),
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
}

// ── Animación vuelo ───────────────────────────────────────────
class _AnimacionVuelo extends StatefulWidget {
  final Offset origen;
  final Offset destino;
  final String imagen;
  final VoidCallback onDone;

  const _AnimacionVuelo({
    required this.origen,
    required this.destino,
    required this.imagen,
    required this.onDone,
  });

  @override
  State<_AnimacionVuelo> createState() => _AnimacionVueloState();
}

class _AnimacionVueloState extends State<_AnimacionVuelo>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progreso;
  late Animation<double> _escala;
  late Animation<double> _opacidad;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _progreso =
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _escala = Tween<double>(begin: 1.0, end: 0.2).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _opacidad = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.7, 1.0, curve: Curves.easeOut)));
    _controller.forward().then((_) => widget.onDone());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final t = _progreso.value;
        final dx =
            widget.origen.dx + (widget.destino.dx - widget.origen.dx) * t;
        const arcAltura = 120.0;
        final dy = widget.origen.dy +
            (widget.destino.dy - widget.origen.dy) * t -
            arcAltura * (1 - (2 * t - 1) * (2 * t - 1));
        final size = 60.0 * _escala.value;
        return Positioned(
          left: dx - size / 2,
          top: dy - size / 2,
          child: Opacity(
            opacity: _opacidad.value,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.teal, width: 2),
                boxShadow: [
                  BoxShadow(
                      color: Colors.teal.withOpacity(0.3), blurRadius: 8)
                ],
              ),
              child: ClipOval(child: _buildImagen(widget.imagen)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImagen(String imagen) {
    final esUrl =
        imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) return Image.network(imagen, fit: BoxFit.cover);
    return Image.asset(imagen,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Container(color: Colors.teal.shade100));
  }
}