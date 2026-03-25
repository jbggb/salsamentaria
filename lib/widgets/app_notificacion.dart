import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum TipoNotificacion {
  exito, error, advertencia, info, carrito, stock, pedido,
}

class AppNotificacion {
  static OverlayEntry mostrar(
    BuildContext context, {
    required String titulo,
    String? subtitulo,
    TipoNotificacion tipo = TipoNotificacion.info,
    String? imagen,
    Duration duracion = const Duration(seconds: 3),
    VoidCallback? onTap,
    String? etiquetaAccion,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _NotificacionWidget(
        titulo: titulo,
        subtitulo: subtitulo,
        tipo: tipo,
        imagen: imagen,
        duracion: duracion,
        onTap: onTap,
        etiquetaAccion: etiquetaAccion,
        onCerrar: () { if (entry.mounted) entry.remove(); },
      ),
    );
    overlay.insert(entry);
    Future.delayed(duracion + const Duration(milliseconds: 400), () {
      if (entry.mounted) entry.remove();
    });
    return entry;
  }

  static OverlayEntry exito(BuildContext context, String titulo,
          {String? subtitulo}) =>
      mostrar(context, titulo: titulo, subtitulo: subtitulo,
          tipo: TipoNotificacion.exito);

  static OverlayEntry error(BuildContext context, String titulo,
          {String? subtitulo}) =>
      mostrar(context, titulo: titulo, subtitulo: subtitulo,
          tipo: TipoNotificacion.error, duracion: const Duration(seconds: 4));

  static OverlayEntry advertencia(BuildContext context, String titulo,
          {String? subtitulo, VoidCallback? onTap, String? etiquetaAccion}) =>
      mostrar(context, titulo: titulo, subtitulo: subtitulo,
          tipo: TipoNotificacion.advertencia,
          duracion: const Duration(seconds: 4),
          onTap: onTap, etiquetaAccion: etiquetaAccion);

  static OverlayEntry info(BuildContext context, String titulo,
          {String? subtitulo}) =>
      mostrar(context, titulo: titulo, subtitulo: subtitulo,
          tipo: TipoNotificacion.info);

  static OverlayEntry productoAgregado(BuildContext context,
      String nombreProducto, {String? imagen, double? precio,
      VoidCallback? onTap}) {
    final sub = precio != null ? 'Precio: ${_formatCOP(precio)}' : null;
    return mostrar(context,
      titulo: 'Agregado al carrito',
      subtitulo: sub != null ? '$nombreProducto · $sub' : nombreProducto,
      tipo: TipoNotificacion.carrito,
      imagen: imagen,
      onTap: onTap,
      etiquetaAccion: onTap != null ? 'Ver carrito →' : null,
    );
  }

  static OverlayEntry stockAgotado(BuildContext context, String nombre,
          {String? imagen}) =>
      mostrar(context, titulo: 'Sin stock disponible',
          subtitulo: '$nombre se agotó', tipo: TipoNotificacion.stock,
          imagen: imagen, duracion: const Duration(seconds: 4));

  static OverlayEntry stockInsuficiente(BuildContext context, String nombre,
          int disponible, {String? imagen}) =>
      mostrar(context,
          titulo: 'Stock insuficiente',
          subtitulo: '$nombre · Solo $disponible unidad(es) disponible(s)',
          tipo: TipoNotificacion.stock, imagen: imagen,
          duracion: const Duration(seconds: 4));

  static OverlayEntry pedidoEnviado(BuildContext context, {double? total}) =>
      mostrar(context, titulo: '¡Pedido enviado!',
          subtitulo: total != null ? 'Total: ${_formatCOP(total)}' : null,
          tipo: TipoNotificacion.pedido,
          duracion: const Duration(seconds: 4));

  static OverlayEntry minimoNoAlcanzado(BuildContext context,
          double actual, double minimo) =>
      mostrar(context,
          titulo: 'Mínimo de pedido no alcanzado',
          subtitulo:
              'Tienes ${_formatCOP(actual)} · Faltan ${_formatCOP(minimo - actual)}',
          tipo: TipoNotificacion.advertencia,
          duracion: const Duration(seconds: 4));

  /// ✅ Notificación que lleva directamente al login al tocarla
  static OverlayEntry sesionRequerida(BuildContext context, {
    required String titulo,
    String? subtitulo,
    required VoidCallback onIrAlLogin,
  }) =>
      mostrar(context,
          titulo: titulo,
          subtitulo: subtitulo ?? 'Toca aquí para iniciar sesión',
          tipo: TipoNotificacion.advertencia,
          duracion: const Duration(seconds: 5),
          onTap: onIrAlLogin,
          etiquetaAccion: 'Iniciar sesión →');

  static String _formatCOP(double valor) {
    final f = NumberFormat.decimalPattern('es_CO');
    return '\$${f.format(valor.round())}';
  }
}

// ══════════════════════════════════════════════════════════════
// WIDGET — diseño original restaurado + acción opcional
// ══════════════════════════════════════════════════════════════
class _NotificacionWidget extends StatefulWidget {
  final String titulo;
  final String? subtitulo;
  final TipoNotificacion tipo;
  final String? imagen;
  final Duration duracion;
  final VoidCallback? onTap;
  final String? etiquetaAccion;
  final VoidCallback onCerrar;

  const _NotificacionWidget({
    required this.titulo, required this.subtitulo, required this.tipo,
    required this.imagen, required this.duracion, required this.onCerrar,
    this.onTap, this.etiquetaAccion,
  });

  @override
  State<_NotificacionWidget> createState() => _NotificacionWidgetState();
}

class _NotificacionWidgetState extends State<_NotificacionWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _slide;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 380));
    _slide = Tween<Offset>(begin: const Offset(1.2, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
    Future.delayed(widget.duracion, () {
      if (mounted) _ctrl.reverse();
    });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _cerrar() => _ctrl.reverse().then((_) => widget.onCerrar());
  void _ejecutarAccion() { _cerrar(); widget.onTap?.call(); }

  _ConfigTipo get _config {
    switch (widget.tipo) {
      case TipoNotificacion.exito:
        return _ConfigTipo(color: const Color(0xFF1B8A5A),
            icono: Icons.check_circle_rounded, etiqueta: 'Éxito');
      case TipoNotificacion.error:
        return _ConfigTipo(color: const Color(0xFFD32F2F),
            icono: Icons.error_rounded, etiqueta: 'Error');
      case TipoNotificacion.advertencia:
        return _ConfigTipo(color: const Color(0xFFE65100),
            icono: Icons.warning_rounded, etiqueta: 'Atención');
      case TipoNotificacion.carrito:
        return _ConfigTipo(color: Colors.teal.shade700,
            icono: Icons.shopping_cart_rounded, etiqueta: 'Carrito');
      case TipoNotificacion.stock:
        return _ConfigTipo(color: const Color(0xFFC62828),
            icono: Icons.remove_shopping_cart_rounded, etiqueta: 'Sin stock');
      case TipoNotificacion.pedido:
        return _ConfigTipo(color: const Color(0xFF1565C0),
            icono: Icons.receipt_long_rounded, etiqueta: 'Pedido');
      case TipoNotificacion.info:
      default:
        return _ConfigTipo(color: const Color(0xFF37474F),
            icono: Icons.info_rounded, etiqueta: 'Info');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _config;
    final topPadding = MediaQuery.of(context).padding.top;
    final tieneAccion = widget.onTap != null && widget.etiquetaAccion != null;

    return Positioned(
      top: topPadding + 12,
      right: 12,
      left: 12,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: widget.onTap != null ? _ejecutarAccion : null,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 420),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: cfg.color.withOpacity(0.25),
                        blurRadius: 20, offset: const Offset(0, 6)),
                    BoxShadow(color: Colors.black.withOpacity(0.08),
                        blurRadius: 8, offset: const Offset(0, 2)),
                  ],
                ),
                // ✅ ClipRRect para que la barra lateral respete el borderRadius
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── Fila principal ───────────────────
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Barra lateral de color (altura se adapta al contenido)
                          Container(
                            width: 5,
                            height: tieneAccion ? 80 : 70,
                            color: cfg.color,
                          ),
                          // Ícono o imagen
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 14),
                            child: _buildIcono(cfg),
                          ),
                          // Texto
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: cfg.color.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(cfg.etiqueta.toUpperCase(),
                                        style: TextStyle(fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: cfg.color,
                                            letterSpacing: 0.8)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(widget.titulo,
                                      style: const TextStyle(fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  if (widget.subtitulo != null) ...[
                                    const SizedBox(height: 2),
                                    Text(widget.subtitulo!,
                                        style: TextStyle(fontSize: 12,
                                            color: Colors.grey[600]),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          // X cerrar
                          GestureDetector(
                            onTap: _cerrar,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(4, 10, 10, 10),
                              child: Icon(Icons.close, size: 16,
                                  color: Colors.grey[400]),
                            ),
                          ),
                        ],
                      ),
                      // ── Barra de acción solo si tiene onTap ──
                      if (tieneAccion)
                        Container(
                          width: double.infinity,
                          color: cfg.color.withOpacity(0.07),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 7),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Icon(Icons.touch_app_outlined,
                                  size: 13, color: cfg.color),
                              const SizedBox(width: 4),
                              Text(widget.etiquetaAccion!,
                                  style: TextStyle(fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: cfg.color)),
                            ],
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
    );
  }

  Widget _buildIcono(_ConfigTipo cfg) {
    if (widget.imagen != null && widget.imagen!.isNotEmpty) {
      return _PulsatingImage(
          imageUrl: widget.imagen!, color: cfg.color, icono: cfg.icono);
    }
    return _AnimatedIcon(icono: cfg.icono, color: cfg.color);
  }
}

// ── Ícono bounce ──────────────────────────────────────────────
class _AnimatedIcon extends StatefulWidget {
  final IconData icono;
  final Color color;
  const _AnimatedIcon({required this.icono, required this.color});
  @override
  State<_AnimatedIcon> createState() => _AnimatedIconState();
}

class _AnimatedIconState extends State<_AnimatedIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _scale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
          color: widget.color.withOpacity(0.12), shape: BoxShape.circle),
      child: Icon(widget.icono, color: widget.color, size: 22),
    ),
  );
}

// ── Imagen pulsante ───────────────────────────────────────────
class _PulsatingImage extends StatefulWidget {
  final String imageUrl;
  final Color color;
  final IconData icono;
  const _PulsatingImage(
      {required this.imageUrl, required this.color, required this.icono});
  @override
  State<_PulsatingImage> createState() => _PulsatingImageState();
}

class _PulsatingImageState extends State<_PulsatingImage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale, _border;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.08).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _border = Tween<double>(begin: 2.0, end: 3.5).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => Transform.scale(
      scale: _scale.value,
      child: Container(
        width: 42, height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: widget.color.withOpacity(0.6), width: _border.value),
        ),
        child: ClipOval(
          child: Image.network(widget.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                  color: widget.color.withOpacity(0.1),
                  child: Icon(widget.icono, color: widget.color, size: 22))),
        ),
      ),
    ),
  );
}

class _ConfigTipo {
  final Color color;
  final IconData icono;
  final String etiqueta;
  const _ConfigTipo(
      {required this.color, required this.icono, required this.etiqueta});
}

// ── Formato COP ───────────────────────────────────────────────
class FormatoCOP {
  static final _formatter = NumberFormat.decimalPattern('es_CO');
  static String formato(double valor) =>
      '\$${_formatter.format(valor.round())}';
  static String formatoInt(int valor) => '\$${_formatter.format(valor)}';
}