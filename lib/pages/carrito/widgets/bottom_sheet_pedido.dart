import 'package:flutter/material.dart';
import '../../../widgets/app_notificacion.dart';
import '../../../models/item_carrito.dart';
import '../../../services/conectividad_service.dart';
import '../../../widgets/sin_conexion_overlay.dart';
import '../services/pedido_service.dart';

class BottomSheetPedido extends StatefulWidget {
  final List<ItemCarrito> items;
  final double total;
  final Map<String, dynamic>? datosUsuario;
  final Future<void> Function({
    required String nombre,
    required String telefono,
    required String calle,
    required String ciudad,
    required String metodoPago,
    String observaciones,
  }) onEnviar;

  const BottomSheetPedido({
    super.key,
    required this.items,
    required this.total,
    required this.datosUsuario,
    required this.onEnviar,
  });

  @override
  State<BottomSheetPedido> createState() => _BottomSheetPedidoState();
}

class _BottomSheetPedidoState extends State<BottomSheetPedido> {
  late TextEditingController _nombreCtrl;
  late TextEditingController _telefonoCtrl;

  String _calle = '';
  String _ciudad = '';
  bool _sinDireccion = false;
  bool _enviando = false;
  bool _yaEnvio = false;
  // ✅ Observaciones
  final TextEditingController _observacionesCtrl = TextEditingController();

  // ✅ Método de pago
  String _metodoPago = 'efectivo';
  final List<Map<String, dynamic>> _metodosPago = [
    {'valor': 'efectivo', 'label': 'Efectivo', 'icono': Icons.payments_outlined},
    {'valor': 'datafono', 'label': 'Datáfono', 'icono': Icons.credit_card_outlined},
    {'valor': 'qr', 'label': 'Código QR', 'icono': Icons.qr_code_outlined},
  ];

  @override
  void initState() {
    super.initState();
    final d = widget.datosUsuario;
    _nombreCtrl = TextEditingController(text: d?['nombre'] ?? '');
    _telefonoCtrl = TextEditingController(text: '${d?['telefono'] ?? ''}');

    // Buscar dirección principal
    final lista = d?['direcciones'] as List<dynamic>? ?? [];
    if (lista.isNotEmpty) {
      final principal = lista.firstWhere(
        (e) => e['principal'] == true,
        orElse: () => lista.first,
      );
      _calle = principal['calle'] ?? '';
      _ciudad = principal['ciudad'] ?? '';
    } else {
      final dir = d?['direccion'] as Map<String, dynamic>? ?? {};
      _calle = dir['calle'] ?? '';
      _ciudad = dir['ciudad'] ?? '';
    }
    _sinDireccion = _calle.isEmpty && _ciudad.isEmpty;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    _observacionesCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (_enviando || _yaEnvio) return;

    // ✅ Verificar conexión antes de enviar
    if (!ConectividadService().hayInternet) {
      RequiereConexion.mostrarMensaje(context,
          mensaje: 'Necesitas internet para hacer un pedido');
      return;
    }

    _yaEnvio = true;

    // ✅ Validar cada campo con mensaje específico
    if (_nombreCtrl.text.trim().isEmpty) {
      _yaEnvio = false;
      AppNotificacion.advertencia(context, 'Falta el nombre',
          subtitulo: 'Ingresa tu nombre completo para continuar');
      return;
    }
    if (_telefonoCtrl.text.trim().isEmpty) {
      _yaEnvio = false;
      AppNotificacion.advertencia(context, 'Falta el teléfono',
          subtitulo: 'Ingresa tu número de teléfono para continuar');
      return;
    }
    if (_calle.isEmpty || _ciudad.isEmpty) {
      _yaEnvio = false;
      AppNotificacion.advertencia(context, 'Falta la dirección',
          subtitulo: 'Ve a Perfil → Mis Direcciones para agregarla');
      return;
    }

    setState(() => _enviando = true);

    // ✅ Guardar teléfono siempre (fix bug teléfono no se guardaba)
    await PedidoService().actualizarDatosUsuario(
      nombre: _nombreCtrl.text.trim(),
      telefono: _telefonoCtrl.text.trim(),
    );

    if (!mounted) return;

    final nombre = _nombreCtrl.text.trim();
    final telefono = _telefonoCtrl.text.trim();

    Navigator.pop(context);

    await widget.onEnviar(
      nombre: nombre,
      telefono: telefono,
      calle: _calle,
      ciudad: _ciudad,
      metodoPago: _metodoPago,
      observaciones: _observacionesCtrl.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Confirmar pedido',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 4),
            Text('Verifica tus datos antes de enviar',
                style: TextStyle(fontSize: 13, color: Colors.grey[600])),
            const SizedBox(height: 20),

            _resumenProductos(),
            const SizedBox(height: 20),

            // Datos cliente
            _seccionTitulo(Icons.person_outline, 'Datos del cliente'),
            const SizedBox(height: 10),
            _campoEditable(_nombreCtrl, 'Nombre completo', Icons.person_outline),
            const SizedBox(height: 10),
            _campoEditable(_telefonoCtrl, 'Teléfono', Icons.phone_outlined,
                tipo: TextInputType.phone),
            const SizedBox(height: 20),

            // Dirección
            _seccionTitulo(Icons.location_on_outlined, 'Dirección de entrega'),
            const SizedBox(height: 10),
            if (_sinDireccion)
              _advertenciaSinDireccion()
            else ...[
              _campoSoloLectura(_calle, 'Calle / Dirección', Icons.home_outlined),
              const SizedBox(height: 10),
              _campoSoloLectura(_ciudad, 'Ciudad', Icons.location_city_outlined),
            ],
            const SizedBox(height: 20),

            // ✅ Método de pago
            _seccionTitulo(Icons.payments_outlined, 'Forma de pago'),
            const SizedBox(height: 10),
            _selectorMetodoPago(),
            const SizedBox(height: 24),

            // ✅ Observaciones
            _seccionTitulo(Icons.edit_note_outlined, 'Observaciones (opcional)'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _observacionesCtrl,
              maxLines: 2,
              maxLength: 150,
              decoration: InputDecoration(
                hintText: 'Ej: Sin cebolla, entregar después de las 5pm...',
                hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
                prefixIcon: const Icon(Icons.edit_note_outlined,
                    color: Colors.teal, size: 20),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.teal, width: 2)),
                contentPadding: const EdgeInsets.symmetric(
                    vertical: 10, horizontal: 14),
                counterStyle: TextStyle(fontSize: 11, color: Colors.grey[400]),
              ),
            ),
            const SizedBox(height: 20),
            // Botón enviar
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _enviando ? null : _confirmar,
                icon: _enviando
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_rounded, size: 22),
                label: Text(
                  _enviando ? 'Enviando...' : 'Enviar por WhatsApp',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Selector de método de pago ────────────────────────────────
  Widget _selectorMetodoPago() {
    return Row(
      children: _metodosPago.map((m) {
        final seleccionado = _metodoPago == m['valor'];
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _metodoPago = m['valor']),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: seleccionado ? Colors.teal : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: seleccionado ? Colors.teal : Colors.grey.shade300,
                  width: seleccionado ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(m['icono'] as IconData,
                      size: 22,
                      color: seleccionado ? Colors.white : Colors.grey[600]),
                  const SizedBox(height: 4),
                  Text(
                    m['label'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: seleccionado ? Colors.white : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _resumenProductos() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.receipt_long, color: Colors.teal, size: 18),
            const SizedBox(width: 8),
            Text('${widget.items.length} producto${widget.items.length != 1 ? "s" : ""}',
                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.teal)),
            const Spacer(),
            Text('Total: ${FormatoCOP.formato(widget.total)}',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[800], fontSize: 15)),
          ]),
          const SizedBox(height: 8),
          ...widget.items.map((item) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '- ${item.cantidad}x ${item.nombre}  ${FormatoCOP.formato(item.precio * item.cantidad)}',
                  style: TextStyle(fontSize: 12, color: Colors.teal[700]),
                ),
              )),
        ],
      ),
    );
  }

  Widget _advertenciaSinDireccion() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'No tienes una dirección guardada.\nVe a Perfil → Mis Direcciones para agregarla.',
            style: TextStyle(fontSize: 13, color: Colors.orange[800]),
          ),
        ),
      ]),
    );
  }

  Widget _seccionTitulo(IconData icono, String texto) {
    return Row(children: [
      Icon(icono, color: Colors.teal, size: 18),
      const SizedBox(width: 8),
      Text(texto,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
    ]);
  }

  Widget _campoEditable(TextEditingController ctrl, String label, IconData icono,
      {TextInputType tipo = TextInputType.text}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: tipo,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icono, color: Colors.teal, size: 20),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.teal, width: 2)),
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      ),
    );
  }

  Widget _campoSoloLectura(String valor, String label, IconData icono) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(children: [
        Icon(icono, color: Colors.grey[500], size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            const SizedBox(height: 2),
            Text(valor.isNotEmpty ? valor : '—',
                style: TextStyle(fontSize: 15, color: Colors.grey[700], fontWeight: FontWeight.w500)),
          ]),
        ),
        Icon(Icons.lock_outline, size: 16, color: Colors.grey[400]),
      ]),
    );
  }
}