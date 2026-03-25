import 'package:flutter/material.dart';

/// Carrito vacío mejorado con animación y productos sugeridos.
class CarritoVacio extends StatefulWidget {
  final VoidCallback onVolverAlCatalogo;
  const CarritoVacio({super.key, required this.onVolverAlCatalogo});
  @override
  State<CarritoVacio> createState() => _CarritoVacioState();
}

class _CarritoVacioState extends State<CarritoVacio>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bounceEscala;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));

    _bounceEscala = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));

    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl,
            curve: const Interval(0.4, 1.0, curve: Curves.easeIn)));

    _ctrl.forward();

    // Animación de balanceo continua
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) _iniciarBalanceo();
    });
  }

  void _iniciarBalanceo() {
    _ctrl.addStatusListener((status) {
      if (!mounted) return;
    });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 60),
            // ── Ícono animado ────────────────────────────────
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => Transform.scale(
                scale: _bounceEscala.value,
                child: _CarritoAnimado(),
              ),
            ),
            const SizedBox(height: 28),
            // ── Textos ───────────────────────────────────────
            FadeTransition(
              opacity: _fadeIn,
              child: Column(children: [
                const Text('Tu carrito está vacío',
                    style: TextStyle(fontSize: 22,
                        fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 8),
                Text('¡Explora nuestro catálogo y encuentra\nlo que necesitas!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14,
                        color: Colors.grey[500], height: 1.5)),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: widget.onVolverAlCatalogo,
                    icon: const Icon(Icons.storefront_rounded, size: 22),
                    label: const Text('Ir al catálogo',
                        style: TextStyle(fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 40),
            // ── Tips ─────────────────────────────────────────
            FadeTransition(
              opacity: _fadeIn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tips para tu pedido',
                      style: TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600])),
                  const SizedBox(height: 12),
                  _tip(Icons.payments_outlined, Colors.green,
                      'Pedido mínimo de \$50.000',
                      'Asegúrate de llegar al mínimo para poder confirmar'),
                  _tip(Icons.local_shipping_outlined, Colors.teal,
                      'Envío a domicilio',
                      'Guardamos tu dirección para que no la ingreses cada vez'),
                  _tip(Icons.replay_rounded, Colors.purple,
                      'Repite pedidos anteriores',
                      'En el historial puedes volver a pedir con un toque'),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _tip(IconData icono, Color color, String titulo, String sub) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
              color: color.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icono, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          ],
        )),
      ]),
    );
  }
}

// ── Carrito animado con balanceo ──────────────────────────────
class _CarritoAnimado extends StatefulWidget {
  @override
  State<_CarritoAnimado> createState() => _CarritoAnimadoState();
}

class _CarritoAnimadoState extends State<_CarritoAnimado>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _balanceo;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800));
    _balanceo = Tween<double>(begin: -0.08, end: 0.08).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Transform.rotate(
        angle: _balanceo.value,
        child: child,
      ),
      child: Container(
        width: 120, height: 120,
        decoration: BoxDecoration(
          color: Colors.teal.shade50,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.shopping_cart_outlined,
            size: 58, color: Colors.teal.shade300),
      ),
    );
  }
}