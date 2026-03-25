import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/url_launcher_string.dart';

class AyudaSoportePage extends StatefulWidget {
  const AyudaSoportePage({super.key});

  @override
  State<AyudaSoportePage> createState() => _AyudaSoportePageState();
}

class _AyudaSoportePageState extends State<AyudaSoportePage> {
  // ── CAMBIA ESTOS DATOS ────────────────────────────────────────
  static const String _whatsapp = '573219728449';
  static const String _email = 'granerodelno rte@gmail.com'; // ← cambia por el correo real
  static const String _telefono = '+573219728449';
  // ─────────────────────────────────────────────────────────────

  int? _faqAbierta;

  final List<Map<String, String>> _faqs = const [
    {
      'pregunta': '¿Cómo hago un pedido?',
      'respuesta':
          'Explora nuestro catálogo, agrega los productos que necesitas al carrito y confirma tu pedido. Te contactaremos por WhatsApp para coordinar la entrega y el pago.',
    },
    {
      'pregunta': '¿Cuál es el pedido mínimo?',
      'respuesta':
          'El pedido mínimo es de \$50.000 COP. Para pedidos por debajo de este valor puedes visitarnos directamente en nuestra tienda.',
    },
    {
      'pregunta': '¿Hacen entregas a domicilio?',
      'respuesta':
          'Sí, realizamos entregas en Bogotá y municipios cercanos. El costo del domicilio varía según la distancia y se informa al confirmar el pedido.',
    },
    {
      'pregunta': '¿Cuáles son los métodos de pago?',
      'respuesta':
          'Aceptamos efectivo, transferencia bancaria y pagos por Nequi o Daviplata. El pago se realiza al momento de la entrega o por anticipado según acuerdo.',
    },
    {
      'pregunta': '¿Puedo cancelar o modificar mi pedido?',
      'respuesta':
          'Sí, puedes cancelar o modificar tu pedido siempre que aún esté en estado "pendiente". Contáctanos por WhatsApp lo antes posible.',
    },
    {
      'pregunta': '¿Cómo veo el historial de mis pedidos?',
      'respuesta':
          'En la app ve a la pestaña "Historial" en la barra inferior. Ahí encontrarás todos tus pedidos anteriores con su estado actual.',
    },
  ];

  Future<void> _abrirWhatsApp() async {
    final uri = Uri.parse(
        'https://wa.me/$_whatsapp?text=Hola,%20necesito%20ayuda%20con%20mi%20pedido%20en%20Granero%20del%20Norte');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _abrirEmail() async {
    final uri = Uri.parse('mailto:\$_email?subject=Soporte%20-%20Granero%20del%20Norte');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _llamar() async {
    final uri = Uri.parse('tel:\$_telefono');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Ayuda y Soporte',
            style: TextStyle(
                color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── BANNER ────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.teal, Color(0xFF00695C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                    color: Colors.teal.withOpacity(0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6))
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.support_agent_rounded,
                    color: Colors.white, size: 44),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('¿Necesitas ayuda?',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('Estamos aquí para ayudarte',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── CONTACTO RÁPIDO ───────────────────────────────────
          const Text('Contáctanos',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87)),
          const SizedBox(height: 12),

          Row(children: [
            Expanded(
              child: _buildBotonContacto(
                icono: Icons.chat_rounded,
                label: 'WhatsApp',
                color: const Color(0xFF25D366),
                onTap: _abrirWhatsApp,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildBotonContacto(
                icono: Icons.phone_rounded,
                label: 'Llamar',
                color: Colors.indigo,
                onTap: _llamar,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildBotonContacto(
                icono: Icons.email_rounded,
                label: 'Correo',
                color: Colors.orange.shade700,
                onTap: _abrirEmail,
              ),
            ),
          ]),

          const SizedBox(height: 24),

          // ── PREGUNTAS FRECUENTES ──────────────────────────────
          const Text('Preguntas frecuentes',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87)),
          const SizedBox(height: 12),

          ...List.generate(_faqs.length, (i) => _buildFaq(i)),

          const SizedBox(height: 20),

          // ── FOOTER ────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.teal.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.teal.shade100),
            ),
            child: Row(children: [
              Icon(Icons.access_time_rounded,
                  color: Colors.teal[700], size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Horario de atención:\nLun–Vie 7:00am–6:00pm · Sáb 8:00am–2:00pm',
                  style: TextStyle(
                      fontSize: 13,
                      color: Colors.teal[800],
                      height: 1.5),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildBotonContacto({
    required IconData icono,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icono, color: color, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700])),
          ],
        ),
      ),
    );
  }

  Widget _buildFaq(int index) {
    final faq = _faqs[index];
    final abierta = _faqAbierta == index;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: abierta ? Colors.teal.shade200 : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ExpansionTile(
          initiallyExpanded: false,
          onExpansionChanged: (expanded) =>
              setState(() => _faqAbierta = expanded ? index : null),
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: abierta
                  ? Colors.teal
                  : Colors.teal.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text('${index + 1}',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color:
                          abierta ? Colors.white : Colors.teal)),
            ),
          ),
          title: Text(faq['pregunta']!,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: abierta ? Colors.teal : Colors.black87)),
          trailing: Icon(
            abierta
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            color: abierta ? Colors.teal : Colors.grey,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(faq['respuesta']!,
                  style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      height: 1.6)),
            ),
          ],
        ),
      ),
    );
  }
}