import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/item_carrito.dart';
import '../widgets/tarjeta_producto.dart';
import '../services/categoria_service.dart';
import 'login_page.dart';
import 'detalle_producto_page.dart';

class CatalogoPage extends StatefulWidget {
  final int totalCarrito;
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final List<ItemCarrito> itemsCarrito;
  final ValueNotifier<bool> estaLogueadoNotifier;
  final VoidCallback onLogin;
  final VoidCallback onActualizarCarrito;
  final VoidCallback onIrAlCarrito;

  const CatalogoPage({
    super.key,
    required this.totalCarrito,
    required this.alAgregar,
    required this.itemsCarrito,
    required this.estaLogueadoNotifier,
    required this.onLogin,
    required this.onActualizarCarrito,
    required this.onIrAlCarrito,
  });

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

class _CatalogoPageState extends State<CatalogoPage> {
  bool estaBuscando = false;
  final TextEditingController _searchController = TextEditingController();
  String categoriaSeleccionada = "Todos";
  final CategoriaService _categoriaService = CategoriaService();

  // ── ÍCONOS POR CATEGORÍA ─────────────────────────────────────
  // Busca por nombre en minúsculas para mayor compatibilidad
  IconData _obtenerIcono(String categoria) {
    final key = categoria.toLowerCase().trim();
    if (key == 'todos') return Icons.grid_view_rounded;
    if (key.contains('harina')) return Icons.grain;
    if (key.contains('lácteo') || key.contains('lacteo')) return Icons.water_drop;
    if (key.contains('desechable')) return Icons.takeout_dining;
    if (key.contains('salsa')) return Icons.set_meal;
    if (key.contains('pan') || key.contains('panes')) return Icons.bakery_dining;
    if (key.contains('carne') || key.contains('frías') || key.contains('frias')) return Icons.kebab_dining;
    if (key.contains('bebida')) return Icons.local_drink;
    return Icons.category_rounded;
  }

  // ── COLOR POR CATEGORÍA ───────────────────────────────────────
  Color _obtenerColor(String categoria) {
    final key = categoria.toLowerCase().trim();
    if (key == 'todos') return Colors.teal;
    if (key.contains('harina')) return const Color(0xFFD4830A);   // naranja tostado
    if (key.contains('lácteo') || key.contains('lacteo')) return const Color(0xFF1976D2); // azul
    if (key.contains('desechable')) return const Color(0xFF7B1FA2); // morado
    if (key.contains('salsa')) return const Color(0xFFC62828);     // rojo
    if (key.contains('pan') || key.contains('panes')) return const Color(0xFFE65100); // naranja
    if (key.contains('carne') || key.contains('frías') || key.contains('frias')) return const Color(0xFF880E4F); // rosa oscuro
    if (key.contains('bebida')) return const Color(0xFF00838F);    // cian
    return Colors.grey.shade700;
  }

  void _filtrarPorCategoria(String categoria) {
    setState(() {
      _searchController.clear();
      categoriaSeleccionada = categoria;
      estaBuscando = false;
    });
  }

  Widget _buildGridAnimado(List<QueryDocumentSnapshot> productos) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
            ),
            child: child,
          ),
        );
      },
      child: productos.isEmpty
          ? _buildEmptyState()
          : GridView.builder(
              key: ValueKey<String>(categoriaSeleccionada),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              padding: const EdgeInsets.all(12),
              itemCount: productos.length,
              itemBuilder: (context, index) {
                final data = productos[index].data() as Map<String, dynamic>;
                final nombre = data['nombre'] ?? 'Sin nombre';
                final precio = (data['precio'] ?? 0).toDouble();
                final subtexto = data['subtexto'] ?? '';
                final imagen = data['imagen'] ?? 'assets/logo.png';
                final idProducto = productos[index].id;
                final categoria = (data['categoria'] ?? '') as String;

                return TarjetaProducto(
                  nombre: nombre,
                  precio: precio,
                  subtexto: subtexto,
                  imagen: imagen,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetalleProductoPage(
                          stock: (data['stock'] ?? 0) as int,
                          idProducto: idProducto,
                          nombre: nombre,
                          precio: precio,
                          subtexto: subtexto,
                          imagen: imagen,
                          categoria: categoria,
                          estaLogueado: widget.estaLogueadoNotifier.value,
                          onLogin: widget.onLogin,
                          alAgregar: widget.alAgregar,
                          onIrAlCarrito: widget.onIrAlCarrito,
                          totalCarrito: widget.totalCarrito,
                        ),
                      ),
                    );
                  },
                  onAdd: (cantidad) {
                    if (!widget.estaLogueadoNotifier.value) {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Icon(Icons.lock, color: Colors.white, size: 16),
                              SizedBox(width: 8),
                              Expanded(
                                  child: Text(
                                      'Inicia sesión para agregar al carrito',
                                      style: TextStyle(fontSize: 13))),
                            ],
                          ),
                          backgroundColor: const Color(0xFFE65100),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          duration: const Duration(seconds: 3),
                          margin: const EdgeInsets.all(16),
                        ),
                      );
                      return;
                    }
                    widget.alAgregar(nombre, cantidad, precio, idProducto,
                        imagen: imagen, categoria: categoria);
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(
                                    '$cantidad × $nombre agregado al carrito')),
                          ],
                        ),
                        backgroundColor: Colors.teal,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            "No se encontraron productos",
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Intenta con otra búsqueda",
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 80,
        centerTitle: true,
        title: estaBuscando
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  hintText: "Buscar producto...",
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  border: InputBorder.none,
                  prefixIcon:
                      const Icon(Icons.search, color: Colors.teal),
                ),
                onChanged: (_) => setState(() {}),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Image.asset(
                      'assets/logo.png',
                      height: 50,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.store,
                              color: Colors.teal, size: 40),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "El Gran Molino",
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      Text(
                        "Insumos Mayoristas",
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: estaBuscando
                  ? Colors.teal.shade50
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                estaBuscando ? Icons.close : Icons.search,
                color: estaBuscando ? Colors.teal : Colors.grey[700],
              ),
              onPressed: () {
                setState(() {
                  estaBuscando = !estaBuscando;
                  if (!estaBuscando) _searchController.clear();
                });
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── CATEGORÍAS EN TIEMPO REAL ─────────────────────────
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _categoriaService.obtenerCategoriasStream(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return Container(
                  margin: const EdgeInsets.only(top: 8),
                  height: 64,
                  child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }

              final categorias = snapshot.data!;
              final categoriasConTodos = [
                    {'nombre': 'Todos'} as Map<String, dynamic>
                  ] +
                  categorias;

              return Container(
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 12),
                  child: Row(
                    children: categoriasConTodos.map((categoria) {
                      final nombre = categoria['nombre'] as String;
                      return _buildChip(nombre);
                    }).toList(),
                  ),
                ),
              );
            },
          ),

          // ── GRID DE PRODUCTOS ─────────────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('productos')
                  .where('activo', isEqualTo: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          "Error al cargar productos",
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child:
                        CircularProgressIndicator(color: Colors.teal),
                  );
                }

                var productos = snapshot.data!.docs;

                if (categoriaSeleccionada != "Todos") {
                  productos = productos.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return data['categoria'] == categoriaSeleccionada;
                  }).toList();
                }

                if (_searchController.text.isNotEmpty) {
                  final query = _searchController.text.toLowerCase();
                  productos = productos.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final nombre =
                        (data['nombre'] ?? '').toString().toLowerCase();
                    return nombre.contains(query);
                  }).toList();
                }

                return _buildGridAnimado(productos);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── CHIP CON COLOR SUAVE POR CATEGORÍA ───────────────────────
  Widget _buildChip(String texto) {
    final estaSeleccionado = categoriaSeleccionada == texto;
    final icono = _obtenerIcono(texto);
    final color = _obtenerColor(texto);

    return GestureDetector(
      onTap: () => _filtrarPorCategoria(texto),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(right: 10),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          // Seleccionado: color sólido vibrante
          // No seleccionado: fondo muy suave del color de la categoría
          color: estaSeleccionado
              ? color
              : color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: estaSeleccionado
                ? color
                : color.withOpacity(0.35),
            width: estaSeleccionado ? 0 : 1,
          ),
          boxShadow: estaSeleccionado
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icono,
              size: 18,
              color: estaSeleccionado ? Colors.white : color,
            ),
            const SizedBox(width: 7),
            Text(
              texto,
              style: TextStyle(
                color: estaSeleccionado ? Colors.white : color,
                fontWeight: estaSeleccionado
                    ? FontWeight.bold
                    : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
 
  }
}