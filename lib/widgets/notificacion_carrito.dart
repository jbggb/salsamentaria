import 'package:flutter/material.dart';

class NotificacionCarrito {
  static OverlayEntry? _entry;

  static void mostrar(
    BuildContext context, {
    required String nombre,
    required int cantidad,
    String imagen = '',
  }) {
    _entry?.remove();
    _entry = null;

    _entry = OverlayEntry(
      builder: (_) => _NotificacionWidget(
        nombre: nombre,
        cantidad: cantidad,
        onDismiss: () {
          _entry?.remove();
          _entry = null;
        },
      ),
    );

    Overlay.of(context).insert(_entry!);
  }
}

class _NotificacionWidget extends StatefulWidget {
  final String nombre;
  final int cantidad;
  final VoidCallback onDismiss;

  const _NotificacionWidget({
    required this.nombre,
    required this.cantidad,
    required this.onDismiss,
  });

  @override
  State<_NotificacionWidget> createState() => _NotificacionWidgetState();
}

class _NotificacionWidgetState extends State<_NotificacionWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _escala;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _escala = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );

    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );

    _ctrl.forward();

    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) _dismiss();
    });
  }

  void _dismiss() async {
    await _ctrl.reverse();
    widget.onDismiss();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onTap: _dismiss,
        behavior: HitTestBehavior.translucent,
        child: SizedBox.expand(
          child: Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _escala,
                child: GestureDetector(
                  onTap: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 20),
                    decoration: BoxDecoration(
                      // Verde translúcido
                      color: const Color(0xFF00897B).withOpacity(0.88),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Ícono check
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // "Añadido al carrito"
                        const Text(
                          'Añadido al carrito',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Nombre del producto
                        Text(
                          widget.nombre,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 13,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),

                        // Cantidad
                        Text(
                          'Cant. ${widget.cantidad}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}