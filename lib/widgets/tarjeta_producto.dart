import 'package:flutter/material.dart';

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
    this.stock = 0, // ✅ NUEVO
    required this.onAdd,
    this.onTap,
  });

  @override
  State<TarjetaProducto> createState() => _TarjetaProductoState();
}

class _TarjetaProductoState extends State<TarjetaProducto>
    with SingleTickerProviderStateMixin {
  int contador = 1;

  // Key para obtener la posición del botón del carrito
  final GlobalKey _cartButtonKey = GlobalKey();

  Widget _buildImagen({double? width, double? height}) {
    final esUrl = widget.imagen.startsWith('http://') ||
        widget.imagen.startsWith('https://');
    if (esUrl) {
      return Image.network(
        widget.imagen,
        fit: BoxFit.cover,
        width: width ?? double.infinity,
        height: height,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : const Center(
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.teal)),
        errorBuilder: (_, __, ___) =>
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
    // Obtener posición del botón carrito (origen)
    final RenderBox? cartBox =
        _cartButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (cartBox == null) return;
    final cartPos = cartBox.localToGlobal(Offset.zero);
    final cartCenter = Offset(
      cartPos.dx + cartBox.size.width / 2,
      cartPos.dy + cartBox.size.height / 2,
    );

    // Buscar el ícono del carrito en la barra de navegación (destino)
    // Estimamos su posición: NavigationBar está abajo, carrito es el 2do item
    final screenSize = MediaQuery.of(context).size;
    final navBarHeight = 80.0;
    final destino = Offset(
      screenSize.width * 0.375, // segunda posición de 4 tabs
      screenSize.height - navBarHeight + 20,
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
              // Imagen
              Expanded(
                flex: 4,
                child: Container(
                  width: double.infinity,
                  color: Colors.grey[100],
                  child: _buildImagen(),
                ),
              ),

              // Información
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
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey[600]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "S/ ${widget.precio.toStringAsFixed(2)}",
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                          fontSize: 14),
                    ),
                    // ✅ NUEVO: Indicador de stock
                    if (widget.stock <= 0)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          'Sin stock',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    else if (widget.stock <= 5)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Text(
                          'Quedan ${widget.stock}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.orange.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),

                    // Contador + botón
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 30,
                            decoration: BoxDecoration(
                              color: widget.stock <= 0 ? Colors.grey[300] : Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                GestureDetector(
                                  onTap: widget.stock <= 0 ? null : () {
                                    if (contador > 1)
                                      setState(() => contador--);
                                  },
                                  child: Icon(Icons.remove,
                                      size: 18, color: widget.stock <= 0 ? Colors.grey : Colors.red),
                                ),
                                Text('$contador',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: widget.stock <= 0 ? Colors.grey : Colors.black)),
                                GestureDetector(
                                  onTap: widget.stock <= 0 ? null : () {
                                    if (contador < widget.stock) {
                                      setState(() => contador++);
                                    }
                                  },
                                  child: Icon(Icons.add,
                                      size: 18, color: widget.stock <= 0 ? Colors.grey : Colors.teal),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          key: _cartButtonKey,
                          onTap: widget.stock <= 0 ? null : () {
                            _lanzarAnimacionCarrito();
                            widget.onAdd(contador);
                            setState(() => contador = 1);
                          },
                          child: Container(
                            height: 32,
                            width: 32,
                            decoration: BoxDecoration(
                                color: widget.stock <= 0 ? Colors.grey : Colors.teal,
                                shape: BoxShape.circle),
                            child: Icon(Icons.shopping_cart,
                                size: 18, color: widget.stock <= 0 ? Colors.grey[400] : Colors.white),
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

// ── Widget que hace el vuelo animado ─────────────────────────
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
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _progreso = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    // Empieza grande y termina pequeño (como si se fuera lejos)
    _escala = Tween<double>(begin: 1.0, end: 0.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    // Se desvanece al llegar al destino
    _opacidad = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
      ),
    );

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
        // Interpolación con arco parabólico
        final t = _progreso.value;
        final dx = widget.origen.dx +
            (widget.destino.dx - widget.origen.dx) * t;
        // Arco: sube primero y luego baja hacia el destino
        final arcAltura = 120.0;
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
                    color: Colors.teal.withOpacity(0.3),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: ClipOval(
                child: _buildImagen(widget.imagen),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImagen(String imagen) {
    final esUrl =
        imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) {
      return Image.network(imagen, fit: BoxFit.cover);
    }
    return Image.asset(
      imagen,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          Container(color: Colors.teal.shade100),
    );
  }
}