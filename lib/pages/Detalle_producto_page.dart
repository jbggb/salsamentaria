import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/notificacion_carrito.dart';
import '../widgets/carrito_animado_icon.dart';

class DetalleProductoPage extends StatefulWidget {
  final String idProducto;
  final String nombre;
  final double precio;
  final String subtexto;
  final String imagen;
  final String categoria;
  final int stock;
  final bool estaLogueado;
  final VoidCallback onLogin;
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final int totalCarrito;
  final VoidCallback? onIrAlCarrito;

  const DetalleProductoPage({
    super.key,
    required this.idProducto,
    required this.nombre,
    required this.precio,
    required this.subtexto,
    required this.imagen,
    required this.categoria,
    this.stock = 0,
    required this.estaLogueado,
    required this.onLogin,
    required this.alAgregar,
    this.totalCarrito = 0,
    this.onIrAlCarrito,
  });

  @override
  State<DetalleProductoPage> createState() => _DetalleProductoPageState();
}

class _DetalleProductoPageState extends State<DetalleProductoPage>
    with SingleTickerProviderStateMixin {
  int _cantidad = 1;
  int _carritoCount = 0;
  
  // ✅ Stock en tiempo real desde Firestore
  int _stockActual = 0;
  bool _cargandoStock = true;

  late TextEditingController _cantidadController;
  final GlobalKey _botonAgregarKey = GlobalKey();
  final GlobalKey _carritoFlotanteKey = GlobalKey();

  late AnimationController _bounceCtrl;
  late Animation<double> _bounceEscala;
  late Animation<double> _bounceRotacion;

  @override
  void initState() {
    super.initState();
    _carritoCount = widget.totalCarrito;
    _stockActual = widget.stock; // valor inicial mientras carga
    _cantidadController = TextEditingController(text: '1');

    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _bounceEscala = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 0.88), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0.88, end: 1.12), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeOut));
    _bounceRotacion = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.18), weight: 20),
      TweenSequenceItem(tween: Tween(begin: -0.18, end: 0.18), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 0.18, end: 0.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeOut));

    // ✅ Escuchar stock en tiempo real
    _escucharStock();
  }

  /// Suscribe al documento del producto para tener el stock siempre actualizado
  void _escucharStock() {
    FirebaseFirestore.instance
        .collection('productos')
        .doc(widget.idProducto)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      if (snap.exists) {
        final nuevoStock = (snap.data()?['stock'] as num?)?.toInt() ?? 0;
        setState(() {
          _stockActual = nuevoStock;
          _cargandoStock = false;
          // Si la cantidad seleccionada supera el stock, ajustarla
          if (_cantidad > _stockActual && _stockActual > 0) {
            _cantidad = _stockActual;
            _cantidadController.text = '$_cantidad';
          }
        });
      } else {
        setState(() => _cargandoStock = false);
      }
    });
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _abrirVisorImagen() {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, __, ___) => _VisorImagenCompleta(
          imagen: widget.imagen,
          nombre: widget.nombre,
          precio: widget.precio,
          cantidad: _cantidad,
          carritoCount: _carritoCount,
          estaLogueado: widget.estaLogueado,
          onLogin: widget.onLogin,
          stockActual: _stockActual, // ✅ PASAR STOCK AL VISOR
          onAgregar: (cantidadVisor) {
            widget.alAgregar(
              widget.nombre,
              cantidadVisor,
              widget.precio,
              widget.idProducto,
              imagen: widget.imagen,
              categoria: widget.categoria,
            );
            if (mounted) setState(() => _carritoCount += cantidadVisor);
          },
          onIrAlCarrito: () {
            Navigator.pop(context);
            Navigator.pop(context);
            widget.onIrAlCarrito?.call();
          },
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  void _lanzarAnimacion() {
    final RenderBox? box =
        _botonAgregarKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final pos = box.localToGlobal(Offset.zero);
    final origen =
        Offset(pos.dx + box.size.width / 2, pos.dy + box.size.height / 2);

    Offset destino;
    final carritoBox =
        _carritoFlotanteKey.currentContext?.findRenderObject() as RenderBox?;
    if (carritoBox != null) {
      final carritoPos = carritoBox.localToGlobal(Offset.zero);
      destino = Offset(carritoPos.dx + carritoBox.size.width / 2,
          carritoPos.dy + carritoBox.size.height / 2);
    } else {
      final sz = MediaQuery.of(context).size;
      destino = Offset(sz.width - 36, sz.height - 160);
    }

    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AnimacionVuelo(
        origen: origen,
        destino: destino,
        imagen: widget.imagen,
        onDone: () {
          entry.remove();
          if (mounted) _bounceCtrl.forward(from: 0);
          CarritoAnimController().lanzarBounce();
        },
      ),
    );
    overlay.insert(entry);
  }

  void _agregarAlCarrito() {
    if (!widget.estaLogueado) {
      _mostrarSnackBar(
        'Inicia sesión para agregar al carrito',
        Icons.lock,
        const Color(0xFFE65100),
      );
      return;
    }

    // ✅ Usar _stockActual (tiempo real) en lugar de widget.stock
    if (_stockActual == 0) {
      _mostrarSnackBar(
        'Este producto no tiene stock disponible',
        Icons.remove_shopping_cart,
        Colors.red,
      );
      return;
    }

    if (_cantidad > _stockActual) {
      _mostrarSnackBar(
        'Solo hay $_stockActual unidades disponibles',
        Icons.warning,
        Colors.orange,
      );
      setState(() {
        _cantidad = _stockActual;
        _cantidadController.text = '$_stockActual';
      });
      return;
    }

    widget.alAgregar(
      widget.nombre,
      _cantidad,
      widget.precio,
      widget.idProducto,
      imagen: widget.imagen,
      categoria: widget.categoria,
    );

    // ✅ Notificación estilo Temu
    NotificacionCarrito.mostrar(
      context,
      nombre: widget.nombre,
      imagen: widget.imagen,
      cantidad: _cantidad,
    );

    setState(() {
      _carritoCount += _cantidad;
      _cantidad = 1;
      _cantidadController.text = '1';
    });
  }

  void _mostrarSnackBar(String mensaje, IconData icono, Color color) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(icono, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Expanded(
              child: Text(mensaje,
                  style: const TextStyle(fontSize: 13))),
        ]),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildImagen(String imagen) {
    final esUrl =
        imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) {
      return Image.network(
        imagen,
        fit: BoxFit.cover,
        height: double.infinity,
        width: double.infinity,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
              color: Colors.grey[100],
              child: const Center(
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.teal)));
        },
        errorBuilder: (_, __, ___) => Container(
            color: Colors.grey[100],
            child: Center(
                child:
                    Icon(Icons.image, size: 60, color: Colors.grey[400]))),
      );
    }
    return Image.asset(
      imagen,
      fit: BoxFit.cover,
      height: double.infinity,
      width: double.infinity,
      errorBuilder: (_, __, ___) => Container(
          color: Colors.grey[100],
          child: Center(
              child:
                  Icon(Icons.image, size: 60, color: Colors.grey[400]))),
    );
  }

  Widget _botonCantidad({
    required IconData icono,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icono, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _carritoFlotante() {
    return AnimatedBuilder(
      animation: _bounceCtrl,
      builder: (_, child) => Transform.rotate(
        angle: _bounceRotacion.value,
        child: Transform.scale(scale: _bounceEscala.value, child: child),
      ),
      child: GestureDetector(
        onTap: () {
          Navigator.pop(context);
          widget.onIrAlCarrito?.call();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: _carritoFlotanteKey,
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF26A69A), Color(0xFF00796B)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.teal.withOpacity(0.45),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Center(
                    child:
                        Icon(Icons.shopping_cart, color: Colors.white, size: 26),
                  ),
                  if (_carritoCount > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        constraints:
                            const BoxConstraints(minWidth: 20, minHeight: 20),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: _carritoCount < 10
                              ? BoxShape.circle
                              : BoxShape.rectangle,
                          borderRadius: _carritoCount >= 10
                              ? BorderRadius.circular(10)
                              : null,
                          border:
                              Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text('$_carritoCount',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.teal.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('Carrito',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal)),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ Widget del indicador de stock (usa _stockActual en tiempo real)
  Widget _buildIndicadorStock() {
    if (_cargandoStock) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[200]!),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.teal),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Column(children: [
            Icon(Icons.inventory_2_outlined,
                color: _stockActual > 0 ? Colors.teal : Colors.red,
                size: 22),
            const SizedBox(height: 4),
            Text(
              _stockActual > 0 ? 'Disponible' : 'Sin stock',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _stockActual > 0 ? Colors.black87 : Colors.red,
              ),
            ),
            Text(
              _stockActual > 10
                  ? '$_stockActual unidades'
                  : _stockActual > 0
                      ? '¡Solo $_stockActual quedan!'
                      : 'Agotado',
              style: TextStyle(
                fontSize: 10,
                color: _stockActual > 10
                    ? Colors.grey[500]
                    : _stockActual > 0
                        ? Colors.orange
                        : Colors.red,
                fontWeight: _stockActual <= 10
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 280,
                    child: Stack(fit: StackFit.expand, children: [
                      GestureDetector(
                        onTap: _abrirVisorImagen,
                        child: _buildImagen(widget.imagen),
                      ),
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.zoom_in,
                              color: Colors.white, size: 20),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(0.4),
                                Colors.transparent
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 48,
                        left: 16,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.15),
                                    blurRadius: 8)
                              ],
                            ),
                            child: const Icon(Icons.close,
                                color: Colors.black87, size: 20),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.categoria.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.teal.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.teal.shade200),
                            ),
                            child: Text(widget.categoria,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.teal[700],
                                    fontWeight: FontWeight.w600)),
                          ),
                        const SizedBox(height: 10),
                        Text(widget.nombre,
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87)),
                        const SizedBox(height: 8),
                        Text('S/ ${widget.precio.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal)),
                        const SizedBox(height: 12),
                        if (widget.subtexto.isNotEmpty) ...[
                          Text(widget.subtexto,
                              style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                  height: 1.6)),
                          const SizedBox(height: 16),
                        ],

                        // ✅ Indicador de stock en tiempo real
                        _buildIndicadorStock(),

                        const SizedBox(height: 20),
                        Row(children: [
                          const Text('Cantidad:',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                          const Spacer(),
                          _botonCantidad(
                            icono: Icons.remove,
                            color: Colors.red.shade400,
                            onTap: () {
                              if (_cantidad > 1) {
                                setState(() => _cantidad--);
                                _cantidadController.text = '$_cantidad';
                              }
                            },
                          ),
                          Container(
                            width: 60,
                            height: 44,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.teal, width: 1.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: TextField(
                              controller: _cantidadController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              textAlignVertical: TextAlignVertical.center,
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 8),
                                isDense: true,
                              ),
                              onChanged: (v) {
                                final n = int.tryParse(v);
                                if (n != null && n >= 1)
                                  setState(() => _cantidad = n);
                              },
                              onTap: () => _cantidadController.selection =
                                  TextSelection(
                                      baseOffset: 0,
                                      extentOffset:
                                          _cantidadController.text.length),
                              onSubmitted: (v) {
                                final n = int.tryParse(v);
                                if (n == null || n < 1) {
                                  setState(() => _cantidad = 1);
                                  _cantidadController.text = '1';
                                }
                              },
                            ),
                          ),
                          _botonCantidad(
                            icono: Icons.add,
                            color: Colors.teal,
                            onTap: () {
                              // ✅ No permitir agregar más del stock disponible
                              if (_stockActual > 0 &&
                                  _cantidad >= _stockActual) {
                                _mostrarSnackBar(
                                  'Solo hay $_stockActual unidades disponibles',
                                  Icons.warning,
                                  Colors.orange,
                                );
                                return;
                              }
                              setState(() => _cantidad++);
                              _cantidadController.text = '$_cantidad';
                            },
                          ),
                        ]),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: _SeccionRecomendados(
                    categoria: widget.categoria,
                    idActual: widget.idProducto,
                    estaLogueado: widget.estaLogueado,
                    onLogin: widget.onLogin,
                    alAgregar: widget.alAgregar,
                    totalCarrito: _carritoCount,
                    onIrAlCarrito: widget.onIrAlCarrito,
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),

            Positioned(
              right: 12,
              bottom: 100,
              child: _carritoFlotante(),
            ),

            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 20,
                        offset: const Offset(0, -4))
                  ],
                ),
                child: GestureDetector(
                  key: _botonAgregarKey,
                  onTap: () {
                    if (_stockActual > 0) _lanzarAnimacion();
                    _agregarAlCarrito();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _stockActual > 0
                            ? const [Color(0xFF26A69A), Color(0xFF00695C)]
                            : [Colors.grey.shade400, Colors.grey.shade600],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: (_stockActual > 0 ? Colors.teal : Colors.grey)
                                .withOpacity(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4))
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _stockActual > 0
                              ? Icons.shopping_cart
                              : Icons.remove_shopping_cart,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _stockActual > 0
                              ? '¡Agregar al carrito!'
                              : 'Sin stock disponible',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                        if (_stockActual > 0) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.22),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'S/ ${(widget.precio * _cantidad).toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// VISOR DE IMAGEN A PANTALLA COMPLETA
// ══════════════════════════════════════════════════════════════
class _VisorImagenCompleta extends StatefulWidget {
  final String imagen;
  final String nombre;
  final double precio;
  final int cantidad;
  final int carritoCount;
  final bool estaLogueado;
  final VoidCallback onLogin;
  final ValueChanged<int> onAgregar;
  final VoidCallback onIrAlCarrito;
  final int stockActual; // ✅ NUEVO CAMPO

  const _VisorImagenCompleta({
    required this.imagen,
    required this.nombre,
    required this.precio,
    required this.cantidad,
    required this.carritoCount,
    required this.estaLogueado,
    required this.onLogin,
    required this.onAgregar,
    required this.onIrAlCarrito,
    required this.stockActual, // ✅ NUEVO CAMPO
  });

  @override
  State<_VisorImagenCompleta> createState() => _VisorImagenCompletaState();
}

class _VisorImagenCompletaState extends State<_VisorImagenCompleta>
    with SingleTickerProviderStateMixin {
  late int _cantidad;
  late int _carritoCount;
  late AnimationController _bounceCtrl;
  late Animation<double> _bounceEscala;
  late Animation<double> _bounceRotacion;
  final TransformationController _transformCtrl = TransformationController();
  final GlobalKey _botonVisorKey = GlobalKey();
  final GlobalKey _carritoVisorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _cantidad = widget.cantidad;
    _carritoCount = widget.carritoCount;

    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _bounceEscala = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 0.88), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0.88, end: 1.12), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeOut));
    _bounceRotacion = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.18), weight: 20),
      TweenSequenceItem(tween: Tween(begin: -0.18, end: 0.18), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 0.18, end: 0.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  void _lanzarAnimacionVisor() {
    final RenderBox? box =
        _botonVisorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final pos = box.localToGlobal(Offset.zero);
    final origen =
        Offset(pos.dx + box.size.width / 2, pos.dy + box.size.height / 2);

    Offset destino;
    final carritoBox =
        _carritoVisorKey.currentContext?.findRenderObject() as RenderBox?;
    if (carritoBox != null) {
      final carritoPos = carritoBox.localToGlobal(Offset.zero);
      destino = Offset(carritoPos.dx + carritoBox.size.width / 2,
          carritoPos.dy + carritoBox.size.height / 2);
    } else {
      final sz = MediaQuery.of(context).size;
      destino = Offset(sz.width - 40, sz.height - 300);
    }

    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AnimacionVuelo(
        origen: origen,
        destino: destino,
        imagen: widget.imagen,
        onDone: () {
          entry.remove();
          if (mounted) _bounceCtrl.forward(from: 0);
        },
      ),
    );
    overlay.insert(entry);
  }

  void _agregarDesdeVisor() {
    if (!widget.estaLogueado) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.lock, color: Colors.white, size: 16),
            SizedBox(width: 8),
            Expanded(
                child: Text('Inicia sesión para agregar al carrito',
                    style: TextStyle(fontSize: 13))),
          ]),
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
    final cantidadActual = _cantidad;
    _lanzarAnimacionVisor();
    setState(() {
      _carritoCount += cantidadActual;
      _cantidad = 1;
    });
    widget.onAgregar(cantidadActual);

    // ✅ Notificación estilo Temu
    NotificacionCarrito.mostrar(
      context,
      nombre: widget.nombre,
      cantidad: cantidadActual,
    );
  }

  Widget _buildImagen() {
    final esUrl = widget.imagen.startsWith('http://') ||
        widget.imagen.startsWith('https://');
    if (esUrl) {
      return Image.network(widget.imagen,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.image, color: Colors.white54, size: 80));
    }
    return Image.asset(widget.imagen,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.image, color: Colors.white54, size: 80));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _transformCtrl,
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(child: _buildImagen()),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withOpacity(0.2), width: 1),
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 22),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 18,
            right: 16,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: Colors.white.withOpacity(0.2), width: 1),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.zoom_in, color: Colors.white70, size: 14),
                  SizedBox(width: 4),
                  Text('Pellizca para zoom',
                      style:
                          TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 240,
            child: AnimatedBuilder(
              animation: _bounceCtrl,
              builder: (_, child) => Transform.rotate(
                angle: _bounceRotacion.value,
                child: Transform.scale(
                    scale: _bounceEscala.value, child: child),
              ),
              child: GestureDetector(
                onTap: widget.onIrAlCarrito,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      key: _carritoVisorKey,
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF26A69A), Color(0xFF00796B)],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.teal.withOpacity(0.55),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Center(
                            child: Icon(Icons.shopping_cart,
                                color: Colors.white, size: 28),
                          ),
                          if (_carritoCount > 0)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                constraints: const BoxConstraints(
                                    minWidth: 22, minHeight: 22),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: _carritoCount < 10
                                      ? BoxShape.circle
                                      : BoxShape.rectangle,
                                  borderRadius: _carritoCount >= 10
                                      ? BorderRadius.circular(11)
                                      : null,
                                  border: Border.all(
                                      color: Colors.black, width: 1.5),
                                ),
                                alignment: Alignment.center,
                                child: Text('$_carritoCount',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.teal.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Carrito',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.82),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(
                    color: Colors.white.withOpacity(0.08), width: 1),
              ),
              padding: EdgeInsets.fromLTRB(
                  20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          widget.nombre,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'S/ ${widget.precio.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF4DD0C4),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // ✅ Fila de cantidad bloqueada si no hay stock
                  Row(
                    children: [
                      const Text('Cantidad:',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500)),
                      const Spacer(),
                      GestureDetector(
                        onTap: widget.stockActual > 0
                            ? () {
                                if (_cantidad > 1) setState(() => _cantidad--);
                              }
                            : null,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: widget.stockActual > 0
                                ? Colors.red.shade400
                                : Colors.grey.shade600, // ✅ gris si sin stock
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.remove,
                              color: Colors.white, size: 20),
                        ),
                      ),
                      Container(
                        width: 52,
                        alignment: Alignment.center,
                        child: Text(
                          '$_cantidad',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.stockActual > 0
                            ? () {
                                if (_cantidad >= widget.stockActual) return;
                                setState(() => _cantidad++);
                              }
                            : null,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: widget.stockActual > 0
                                ? Colors.teal
                                : Colors.grey.shade600, // ✅ gris si sin stock
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // ✅ Botón bloqueado si no hay stock
                  GestureDetector(
                    key: _botonVisorKey,
                    onTap: widget.stockActual > 0 ? _agregarDesdeVisor : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: widget.stockActual > 0
                              ? const [Color(0xFF26A69A), Color(0xFF00695C)]
                              : [Colors.grey.shade400, Colors.grey.shade600], // ✅ gris
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: (widget.stockActual > 0
                                    ? Colors.teal
                                    : Colors.grey)
                                .withOpacity(0.4),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.stockActual > 0
                                ? Icons.shopping_cart
                                : Icons.remove_shopping_cart, // ✅ icono cambia
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            widget.stockActual > 0
                                ? '¡Agregar al carrito!'
                                : 'Sin stock disponible', // ✅ texto cambia
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                          if (widget.stockActual > 0) ...[ // ✅ precio solo si hay stock
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'S/ ${(widget.precio * _cantidad).toStringAsFixed(2)}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animación vuelo al carrito ────────────────────────────────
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
  late Animation<double> _rotacion;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _progreso =
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _escala = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.15), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 1.15, end: 0.1), weight: 90),
    ]).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _opacidad = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.78, 1.0, curve: Curves.easeOut)));
    _rotacion = Tween<double>(begin: 0.0, end: 1.2).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeIn));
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
        const arcAltura = 160.0;
        final dy = widget.origen.dy +
            (widget.destino.dy - widget.origen.dy) * t -
            arcAltura * (1 - (2 * t - 1) * (2 * t - 1));
        final size = 70.0 * _escala.value;
        if (size < 1) return const SizedBox.shrink();
        return Positioned(
          left: dx - size / 2,
          top: dy - size / 2,
          child: Opacity(
            opacity: _opacidad.value.clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: _rotacion.value,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF26A69A), Color(0xFF00695C)],
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.teal.withOpacity(0.5),
                        blurRadius: 16,
                        spreadRadius: 2)
                  ],
                ),
                child: ClipOval(child: _img(widget.imagen)),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _img(String imagen) {
    final esUrl =
        imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) return Image.network(imagen, fit: BoxFit.cover);
    return Image.asset(imagen,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
            color: Colors.teal,
            child: const Icon(Icons.shopping_bag,
                color: Colors.white, size: 28)));
  }
}

// ── Sección recomendados ──────────────────────────────────────
class _SeccionRecomendados extends StatelessWidget {
  final String categoria;
  final String idActual;
  final bool estaLogueado;
  final VoidCallback onLogin;
  final Function(String, int, double, String,
      {String imagen, String categoria}) alAgregar;
  final int totalCarrito;
  final VoidCallback? onIrAlCarrito;

  const _SeccionRecomendados({
    required this.categoria,
    required this.idActual,
    required this.estaLogueado,
    required this.onLogin,
    required this.alAgregar,
    required this.totalCarrito,
    this.onIrAlCarrito,
  });

  Widget _buildImagen(String imagen) {
    final esUrl =
        imagen.startsWith('http://') || imagen.startsWith('https://');
    if (esUrl) {
      return Image.network(imagen,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => Container(
              color: Colors.grey[100],
              child:
                  Icon(Icons.image, color: Colors.grey[400], size: 40)));
    }
    return Image.asset(imagen,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => Container(
            color: Colors.grey[100],
            child:
                Icon(Icons.image, color: Colors.grey[400], size: 40)));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('productos')
          .where('activo', isEqualTo: true)
          .where('categoria', isEqualTo: categoria)
          .limit(8)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final lista =
            snapshot.data!.docs.where((d) => d.id != idActual).toList();
        if (lista.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
              child: Row(children: [
                Container(
                    width: 4,
                    height: 20,
                    decoration: BoxDecoration(
                        color: Colors.teal,
                        borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 10),
                const Text('También te puede interesar',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87)),
              ]),
            ),
            SizedBox(
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: lista.length,
                itemBuilder: (context, i) {
                  final data =
                      lista[i].data() as Map<String, dynamic>;
                  final id = lista[i].id;
                  final nombre = data['nombre'] ?? '';
                  final precio = (data['precio'] ?? 0).toDouble();
                  final subtexto = data['subtexto'] ?? '';
                  final imagen = data['imagen'] ?? 'assets/logo.png';
                  final cat = data['categoria'] ?? '';
                  final stock = (data['stock'] ?? 0) as int;
                  return GestureDetector(
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetalleProductoPage(
                          stock: stock,
                          idProducto: id,
                          nombre: nombre,
                          precio: precio,
                          subtexto: subtexto,
                          imagen: imagen,
                          categoria: cat,
                          estaLogueado: estaLogueado,
                          onLogin: onLogin,
                          alAgregar: alAgregar,
                          totalCarrito: totalCarrito,
                          onIrAlCarrito: onIrAlCarrito,
                        ),
                      ),
                    ),
                    child: Container(
                      width: 160,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.07),
                              blurRadius: 10,
                              offset: const Offset(0, 3))
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16)),
                            child: SizedBox(
                                height: 120,
                                width: double.infinity,
                                child: _buildImagen(imagen)),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(nombre,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                        'S/ ${precio.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                            color: Colors.teal,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14)),
                                    if (stock == 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 5, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade50,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text('Agotado',
                                            style: TextStyle(
                                                fontSize: 9,
                                                color: Colors.red.shade700,
                                                fontWeight:
                                                    FontWeight.bold)),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}