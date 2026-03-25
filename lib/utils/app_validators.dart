import 'package:flutter/services.dart';

// ══════════════════════════════════════════════════════════════
// VALIDADORES GLOBALES DE LA APP
// ══════════════════════════════════════════════════════════════

class AppValidators {
  // Límites
  static const int limiteNombre = 100;
  static const int limiteTelefono = 10;
  static const int limiteCorreo = 100;
  static const int limiteCalle = 120;
  static const int limiteCiudad = 80;

  // Dominios de correo permitidos
  static const List<String> _dominiosPermitidos = [
    'gmail.com',
    'hotmail.com',
    'outlook.com',
    'hotmail.es',
    'outlook.es',
    'live.com',
    'live.es',
  ];

  /// Valida nombre: solo letras y espacios, mín 3, máx 100
  static String? nombre(String? v) {
    if (v == null || v.trim().isEmpty) return 'El nombre es requerido';
    if (v.trim().length < 3) return 'Mínimo 3 caracteres';
    if (v.trim().length > limiteNombre) return 'Máximo $limiteNombre caracteres';
    if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$').hasMatch(v.trim())) {
      return 'Solo se permiten letras y espacios';
    }
    return null;
  }

  /// Valida teléfono: solo números, empieza en 3, exactamente 10 dígitos
  static String? telefono(String? v) {
    if (v == null || v.trim().isEmpty) return 'El teléfono es requerido';
    final t = v.trim();
    if (!t.startsWith('3')) return 'El teléfono debe empezar por 3';
    if (t.length < limiteTelefono) return 'Debe tener $limiteTelefono dígitos';
    if (t.length > limiteTelefono) return 'Máximo $limiteTelefono dígitos';
    return null;
  }

  /// Valida correo: formato válido + dominio permitido + máx 100
  static String? correo(String? v) {
    if (v == null || v.trim().isEmpty) return 'El correo es requerido';
    final email = v.trim().toLowerCase();
    if (email.length > limiteCorreo) return 'Máximo $limiteCorreo caracteres';
    if (!RegExp(r'^[\w\.\-]+@[\w\.\-]+\.\w{2,}$').hasMatch(email)) {
      return 'Correo no válido';
    }
    final dominio = email.split('@').last;
    if (!_dominiosPermitidos.contains(dominio)) {
      return 'Solo se acepta Gmail, Hotmail u Outlook';
    }
    return null;
  }

  /// Valida calle/dirección (opcional en registro, requerido en pedido)
  static String? calle(String? v, {bool requerido = true}) {
    if (v == null || v.trim().isEmpty) {
      return requerido ? 'La dirección es requerida' : null;
    }
    if (v.trim().length > limiteCalle) return 'Máximo $limiteCalle caracteres';
    return null;
  }

  /// Valida ciudad
  static String? ciudad(String? v, {bool requerido = true}) {
    if (v == null || v.trim().isEmpty) {
      return requerido ? 'La ciudad es requerida' : null;
    }
    if (v.trim().length > limiteCiudad) return 'Máximo $limiteCiudad caracteres';
    return null;
  }
}

// ══════════════════════════════════════════════════════════════
// INPUT FORMATTERS REUTILIZABLES
// ══════════════════════════════════════════════════════════════

class AppFormatters {
  /// Solo letras y espacios (para nombre)
  static final soloLetras = FilteringTextInputFormatter.allow(
    RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]'),
  );

  /// Solo dígitos (para teléfono)
  static final soloDigitos = FilteringTextInputFormatter.digitsOnly;

  /// Límite de caracteres para nombre
  static final limiteNombre =
      LengthLimitingTextInputFormatter(AppValidators.limiteNombre);

  /// Límite de caracteres para teléfono
  static final limiteTelefono =
      LengthLimitingTextInputFormatter(AppValidators.limiteTelefono);

  /// Límite de caracteres para correo
  static final limiteCorreo =
      LengthLimitingTextInputFormatter(AppValidators.limiteCorreo);

  /// Límite de caracteres para calle
  static final limiteCalle =
      LengthLimitingTextInputFormatter(AppValidators.limiteCalle);

  /// Límite de caracteres para ciudad
  static final limiteCiudad =
      LengthLimitingTextInputFormatter(AppValidators.limiteCiudad);
}