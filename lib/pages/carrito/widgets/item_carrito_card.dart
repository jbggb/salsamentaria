import 'package:flutter/material.dart';
import '../../../models/item_carrito.dart';
import '../../../widgets/app_notificacion.dart';

/// Tarjeta visual de un producto dentro del carrito.
/// Al tocarla navega al detalle; tiene botón de eliminar.
class ItemCarritoCard extends StatelessWidget {
  final ItemCarrito item;
  final VoidCallback onTap;
  final VoidCallback onEliminar;

  const ItemCarritoCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onEliminar,
  });

  Widget _buildImagen(String imagen) {
    final esUrl =
        imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) {
      return Image.network(
        imagen,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _iconoDefault(),
      );
    }
    if (imagen.isNotEmpty) {
      return Image.asset(
        imagen,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _iconoDefault(),
      );
    }
    return _iconoDefault();
  }

  Widget _iconoDefault() => Container(
        color: Colors.grey[100],
        child: Icon(Icons.shopping_bag, color: Colors.grey[400], size: 28),
      );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Imagen miniatura
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: _buildImagen(item.imagen),
                ),
              ),
              const SizedBox(width: 12),

              // Nombre, cantidad, precio unitario
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nombre,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cantidad: ${item.cantidad}',
                      style:
                          TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${FormatoCOP.formato(item.precio)} c/u',
                          style: const TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.w600,
                              fontSize: 13),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right,
                            size: 16, color: Colors.grey[400]),
                      ],
                    ),
                  ],
                ),
              ),

              // Subtotal + botón eliminar
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    FormatoCOP.formato(item.precio * item.cantidad),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onEliminar,
                    behavior: HitTestBehavior.opaque,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.delete_outline,
                          color: Colors.red, size: 22),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}