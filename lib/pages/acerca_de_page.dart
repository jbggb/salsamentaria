import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// ══════════════════════════════════════════════════════════════
// ACERCA DE
// ══════════════════════════════════════════════════════════════
class AcercaDePage extends StatelessWidget {
  const AcercaDePage({super.key});

  // ── CAMBIA ESTOS DATOS ────────────────────────────────────────
  static const String _version = '1.0.0';
  static const String _descripcion =
      'Granero del Norte es una distribuidora mayorista de insumos alimentarios '
      'con más de 10 años de experiencia en el mercado. Ofrecemos productos '
      'de la más alta calidad a los mejores precios para negocios y emprendedores.';
  static const String _direccion = 'Cra 15 #23-45, Bogotá, Colombia';
  static const String _horario = 'Lunes a Viernes: 7:00am – 6:00pm\nSábados: 8:00am – 2:00pm';
  static const String _telefono = '+57 300 000 0000';
  static const String _whatsapp = '573000000000'; // sin + ni espacios
  static const String _email = 'contacto@elgranmolino.com';
  // ─────────────────────────────────────────────────────────────

  Future<void> _abrirWhatsApp() async {
    final uri = Uri.parse('https://wa.me/$_whatsapp');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _abrirEmail() async {
    final uri = Uri.parse('mailto:$_email');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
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
        title: const Text('Acerca de',
            style: TextStyle(
                color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── LOGO Y NOMBRE ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Image.asset(
                    'assets/logo.png',
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.store_rounded,
                        color: Colors.teal,
                        size: 50),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Granero del Norte',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87)),
                const SizedBox(height: 4),
                Text('Insumos Mayoristas',
                    style: TextStyle(
                        fontSize: 14, color: Colors.grey[500])),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.teal.shade200),
                  ),
                  child: Text('Versión $_version',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.teal[700],
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── DESCRIPCIÓN ───────────────────────────────────────
          _buildCard(
            icono: Icons.info_outline_rounded,
            titulo: 'Sobre nosotros',
            color: Colors.teal,
            child: Text(_descripcion,
                style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.6)),
          ),

          const SizedBox(height: 12),

          // ── DIRECCIÓN ─────────────────────────────────────────
          _buildCard(
            icono: Icons.location_on_outlined,
            titulo: 'Dirección',
            color: Colors.indigo,
            child: Text(_direccion,
                style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.5)),
          ),

          const SizedBox(height: 12),

          // ── HORARIO ───────────────────────────────────────────
          _buildCard(
            icono: Icons.access_time_rounded,
            titulo: 'Horario de atención',
            color: Colors.orange.shade700,
            child: Text(_horario,
                style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.6)),
          ),

          const SizedBox(height: 12),

          // ── CONTACTO ──────────────────────────────────────────
          _buildCard(
            icono: Icons.contact_phone_outlined,
            titulo: 'Contacto',
            color: Colors.green.shade700,
            child: Column(
              children: [
                _buildContactoItem(
                  icono: Icons.phone_outlined,
                  texto: _telefono,
                  color: Colors.green.shade700,
                ),
                const SizedBox(height: 10),
                _buildContactoItem(
                  icono: Icons.email_outlined,
                  texto: _email,
                  color: Colors.indigo,
                  onTap: _abrirEmail,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _abrirWhatsApp,
                    icon: const Icon(Icons.chat, size: 18),
                    label: const Text('Escribir por WhatsApp',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Center(
            child: Text('© ${DateTime.now().year} Granero del Norte',
                style:
                    TextStyle(fontSize: 12, color: Colors.grey[400])),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildCard({
    required IconData icono,
    required String titulo,
    required Color color,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Text(titulo,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
          ]),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildContactoItem({
    required IconData icono,
    required String texto,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(children: [
        Icon(icono, color: color, size: 18),
        const SizedBox(width: 10),
        Text(texto,
            style: TextStyle(
                fontSize: 14,
                color: onTap != null ? color : Colors.grey[700],
                decoration: onTap != null
                    ? TextDecoration.underline
                    : TextDecoration.none)),
      ]),
    );
  }
}