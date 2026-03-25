import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Skeleton loading para el grid del catálogo.
/// Muestra 6 tarjetas grises animadas mientras cargan los productos.
class SkeletonCatalogo extends StatelessWidget {
  const SkeletonCatalogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade100,
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.75,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => _TarjetaSkeleton(),
      ),
    );
  }
}

class _TarjetaSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Imagen
          Expanded(
            flex: 4,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
            ),
          ),
          // Info
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nombre
                Container(height: 12, width: double.infinity,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 6),
                Container(height: 10, width: 80,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 8),
                // Precio
                Container(height: 14, width: 60,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 10),
                // Botones
                Row(children: [
                  Expanded(child: Container(height: 30,
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8)))),
                  const SizedBox(width: 8),
                  Container(width: 32, height: 32,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle)),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton para los chips de categorías.
class SkeletonCategorias extends StatelessWidget {
  const SkeletonCategorias({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade100,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: List.generate(5, (i) => Container(
            margin: const EdgeInsets.only(right: 10),
            width: [80.0, 100.0, 90.0, 110.0, 85.0][i],
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
            ),
          )),
        ),
      ),
    );
  }
}