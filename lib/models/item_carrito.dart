  class ItemCarrito {
    final String nombre;
    int cantidad;
    final double precio;
    final String idProducto;
    final String imagen;
    final String categoria; // ✅ NUEVO

    ItemCarrito({
      required this.nombre,
      required this.cantidad,
      required this.precio,
      required this.idProducto,
      this.imagen = '',
      this.categoria = '', // ✅ NUEVO
    });

    double get subtotal => cantidad * precio;

    Map<String, dynamic> toMap() {
      return {
        'nombre': nombre,
        'cantidad': cantidad,
        'precio': precio,
        'idProducto': idProducto,
        'imagen': imagen,
        'categoria': categoria, // ✅ NUEVO
      };
    }
  }