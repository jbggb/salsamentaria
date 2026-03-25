import 'package:flutter/material.dart';

/// Overlay de pantalla completa que aparece cuando no hay internet.
/// No usa Navigator.pop() — usa un callback para cerrarse.
class SinConexionOverlay extends StatelessWidget {
  final VoidCallback onReintentar;
  final VoidCallback onExplorar; // ✅ callback en lugar de Navigator.pop

  const SinConexionOverlay({
    super.key,
    required this.onReintentar,
    required this.onExplorar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Ícono WiFi con X animado
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Icon(Icons.wifi_off_rounded,
                        size: 80, color: Colors.red.shade400),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Sin conexión a internet',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Verifica tu conexión WiFi o datos móviles\npara hacer pedidos.',
                style: TextStyle(
                    fontSize: 15, color: Colors.grey[600], height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Botón reintentar
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: onReintentar,
                  icon: const Icon(Icons.refresh_rounded, size: 22),
                  label: const Text('Volver a intentar',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ✅ Explorar sin conexión — usa callback, no Navigator.pop
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: onExplorar,
                  icon: Icon(Icons.explore_outlined,
                      size: 20, color: Colors.grey[700]),
                  label: Text('Explorar sin conexión',
                      style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w500)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey[300]!),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Aviso funciones limitadas
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.amber[700], size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sin internet puedes ver el catálogo e historial en caché, pero no podrás hacer pedidos ni agregar al carrito.',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.amber[800],
                            height: 1.4),
                      ),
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

/// Muestra snackbar rojo cuando se intenta una acción sin internet.
class RequiereConexion {
  static void mostrarMensaje(BuildContext context, {String? mensaje}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.wifi_off, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Text(mensaje ??
                  'Conéctate a internet para usar esta función')),
        ]),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}