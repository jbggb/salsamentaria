import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';

class RegistroPage extends StatefulWidget {
  const RegistroPage({super.key});

  @override
  State<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends State<RegistroPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _emailController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _calleController = TextEditingController();
  final _ciudadController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;
  bool _aceptaTerminos = false;

  Future<void> _registrar() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_aceptaTerminos) {
      _mostrarMensaje('Debes aceptar los términos y condiciones', esError: true);
      return;
    }

    setState(() => _isLoading = true);

    final resultado = await AuthService.registrar(
      nombre: _nombreController.text,
      email: _emailController.text,
      password: _passwordController.text,
      telefono: _telefonoController.text,
      calle: _calleController.text,
      ciudad: _ciudadController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (resultado.exitoso) {
      await AuthService.cerrarSesion();
      _mostrarMensaje('¡Cuenta creada! Ahora inicia sesión.', esError: false);
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context, false);
    } else {
      _mostrarMensaje(resultado.mensaje, esError: true);
    }
  }

  void _mostrarMensaje(String mensaje, {required bool esError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(esError ? Icons.error : Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(mensaje)),
          ],
        ),
        backgroundColor: esError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _emailController.dispose();
    _telefonoController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _calleController.dispose();
    _ciudadController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.teal.shade50, shape: BoxShape.circle),
                  child: Image.asset('assets/logo.png', height: 60,
                      errorBuilder: (_, __, ___) => const Icon(Icons.store, color: Colors.teal, size: 60)),
                ),
                const SizedBox(height: 20),
                const Text('Crear cuenta',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 6),
                Text('Regístrate para hacer tus pedidos',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                const SizedBox(height: 28),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Datos personales ──────────────────────
                        _seccionTitulo(Icons.person_outline, 'Datos personales'),
                        const SizedBox(height: 12),
                        _buildCampo(
                          controller: _nombreController,
                          label: 'Nombre completo', hint: 'Ej: Juan Pérez',
                          icono: Icons.person_outline, tipoTeclado: TextInputType.name,
                          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]'))],
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'El nombre es requerido';
                            if (v.trim().length < 3) return 'Mínimo 3 caracteres';
                            if (!v.trim().contains(' ')) return 'Ingresa tu nombre y apellido';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildCampo(
                          controller: _emailController,
                          label: 'Correo electrónico', hint: 'ejemplo@correo.com',
                          icono: Icons.email_outlined, tipoTeclado: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'El correo es requerido';
                            if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$').hasMatch(v.trim())) return 'Correo no válido';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // ✅ Teléfono con límite de 10 dígitos
                        _buildCampo(
                          controller: _telefonoController,
                          label: 'Teléfono', hint: 'Ej: 3001234567',
                          icono: Icons.phone_outlined, tipoTeclado: TextInputType.phone,
                          formatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10), // ✅ máximo 10 dígitos
                          ],
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'El teléfono es requerido';
                            if (v.trim().length < 7) return 'Mínimo 7 dígitos';
                            if (v.trim().length > 10) return 'Máximo 10 dígitos';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // ✅ Hint cambiado
                        _buildCampoPassword(
                          controller: _passwordController,
                          label: 'Contraseña',
                          hint: 'Contraseña', // 
                          visible: _isPasswordVisible,
                          onToggle: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'La contraseña es requerida';
                            if (v.length < 6) return 'Mínimo 6 caracteres';
                            if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Debe tener al menos una mayúscula';
                            if (!RegExp(r'[0-9]').hasMatch(v)) return 'Debe tener al menos un número';
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        _IndicadorFortaleza(password: _passwordController.text),
                        const SizedBox(height: 16),

                        // ✅ Hint cambiado de •••••••• a texto normal
                        _buildCampoPassword(
                          controller: _confirmPasswordController,
                          label: 'Confirmar contraseña',
                          hint: 'Repite tu contraseña', // ✅ antes era ••••••••
                          visible: _isConfirmPasswordVisible,
                          onToggle: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Confirma tu contraseña';
                            if (v != _passwordController.text) return 'Las contraseñas no coinciden';
                            return null;
                          },
                        ),

                        // ── Dirección de entrega ──────────────────
                        const SizedBox(height: 24),
                        _seccionTitulo(Icons.location_on_outlined, 'Dirección de entrega'),
                        const SizedBox(height: 4),
                        Text('Opcional — puedes agregarla después',
                            style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                        const SizedBox(height: 12),
                        _buildCampo(
                          controller: _calleController,
                          label: 'Calle / Dirección',
                          hint: 'Ej: Cra 28 #10-13',
                          icono: Icons.home_outlined,
                          validator: null,
                        ),
                        const SizedBox(height: 16),
                        _buildCampo(
                          controller: _ciudadController,
                          label: 'Ciudad',
                          hint: 'Ej: Sogamoso',
                          icono: Icons.location_city_outlined,
                          validator: null,
                        ),
                        const SizedBox(height: 20),

                        // ── Términos ──────────────────────────────
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 24, height: 24,
                              child: Checkbox(
                                value: _aceptaTerminos, activeColor: Colors.teal,
                                onChanged: (v) => setState(() => _aceptaTerminos = v ?? false),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _aceptaTerminos = !_aceptaTerminos),
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                                    children: [
                                      const TextSpan(text: 'Acepto los '),
                                      TextSpan(text: 'Términos y condiciones',
                                          style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.bold)),
                                      const TextSpan(text: ' y la '),
                                      TextSpan(text: 'Política de privacidad',
                                          style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        SizedBox(
                          width: double.infinity, height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _registrar,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal, foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _isLoading
                                ? const SizedBox(height: 20, width: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text('Crear cuenta',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('¿Ya tienes cuenta? ', style: TextStyle(color: Colors.grey[600])),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Inicia sesión',
                          style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _seccionTitulo(IconData icono, String texto) {
    return Row(
      children: [
        Icon(icono, color: Colors.teal, size: 18),
        const SizedBox(width: 8),
        Text(texto,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
      ],
    );
  }

  Widget _buildCampo({
    required TextEditingController controller,
    required String label, required String hint, required IconData icono,
    TextInputType? tipoTeclado, List<TextInputFormatter>? formatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller, keyboardType: tipoTeclado,
      inputFormatters: formatters, validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: (_) => setState(() {}),
      decoration: _decoracion(label, hint, icono),
    );
  }

  // ✅ Ahora recibe hint como parámetro
  Widget _buildCampoPassword({
    required TextEditingController controller,
    required String label,
    required String hint, // ✅ NUEVO parámetro
    required bool visible,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller, obscureText: !visible,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: (_) => setState(() {}),
      decoration: _decoracion(label, hint, Icons.lock_outline).copyWith(
        suffixIcon: IconButton(
          icon: Icon(visible ? Icons.visibility : Icons.visibility_off, color: Colors.grey[600]),
          onPressed: onToggle,
        ),
      ),
    );
  }

  InputDecoration _decoracion(String label, String hint, IconData icono) {
    return InputDecoration(
      labelText: label, hintText: hint,
      prefixIcon: Icon(icono, color: Colors.teal),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.teal, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 2)),
    );
  }
}

class _IndicadorFortaleza extends StatelessWidget {
  final String password;
  const _IndicadorFortaleza({required this.password});

  int get _nivel {
    int p = 0;
    if (password.length >= 6) p++;
    if (password.length >= 10) p++;
    if (RegExp(r'[A-Z]').hasMatch(password)) p++;
    if (RegExp(r'[0-9]').hasMatch(password)) p++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password)) p++;
    return p;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    final textos = ['', 'Muy débil', 'Débil', 'Regular', 'Fuerte', 'Muy fuerte'];
    final colores = [Colors.transparent, Colors.red, Colors.orange, Colors.yellow[700]!, Colors.lightGreen, Colors.green];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(5, (i) => Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i < 4 ? 4 : 0), height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: i < _nivel ? colores[_nivel] : Colors.grey[200],
              ),
            ),
          )),
        ),
        const SizedBox(height: 4),
        Text(textos[_nivel], style: TextStyle(fontSize: 12, color: colores[_nivel])),
      ],
    );
  }
}