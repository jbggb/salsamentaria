import 'package:flutter/material.dart';

/// Controlador global para disparar la animación del carrito desde cualquier lugar
class CarritoAnimController {
  static final CarritoAnimController _instance = CarritoAnimController._();
  factory CarritoAnimController() => _instance;
  CarritoAnimController._();

  // Callback que se registra desde el widget del ícono
  VoidCallback? _onBounce;

  // GlobalKey para obtener la posición del ícono del carrito en el navbar
  final GlobalKey carritoKey = GlobalKey();

  void registrar(VoidCallback fn) => _onBounce = fn;
  void lanzarBounce() => _onBounce?.call();
}

/// Ícono del carrito con animación bounce al recibir un producto
class CarritoAnimadoIcon extends StatefulWidget {
  final int count;
  final bool selected;

  const CarritoAnimadoIcon({
    super.key,
    required this.count,
    this.selected = false,
  });

  @override
  State<CarritoAnimadoIcon> createState() => _CarritoAnimadoIconState();
}

class _CarritoAnimadoIconState extends State<CarritoAnimadoIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _escala;
  late Animation<double> _rotacion;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _escala = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.45), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.45, end: 0.85), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0.85, end: 1.15), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 25),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    _rotacion = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.15), weight: 20),
      TweenSequenceItem(tween: Tween(begin: -0.15, end: 0.15), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 0.15, end: 0.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    // Registrar el bounce
    CarritoAnimController().registrar(() {
      if (mounted) {
        _ctrl.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        return Transform.rotate(
          angle: _rotacion.value,
          child: Transform.scale(
            scale: _escala.value,
            child: child,
          ),
        );
      },
      child: Badge(
        key: CarritoAnimController().carritoKey,
        label: Text('${widget.count}'),
        isLabelVisible: widget.count > 0,
        backgroundColor: Colors.red,
        textColor: Colors.white,
        child: Icon(
          widget.selected
              ? Icons.shopping_cart
              : Icons.shopping_cart_outlined,
        ),
      ),
    );
  }
}