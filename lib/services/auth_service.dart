import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Usuario actual ───────────────────────────────────────────
  static User? get usuarioActual => _auth.currentUser;
  static Stream<User?> get estadoAuth => _auth.authStateChanges();

  // ─── REGISTRO ─────────────────────────────────────────────────
  static Future<ResultadoAuth> registrar({
    required String nombre,
    required String email,
    required String password,
    required String telefono,
    String calle = '',   // ✅ NUEVO
    String ciudad = '',  // ✅ NUEVO
  }) async {
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credencial.user!.uid;

      await credencial.user!.updateDisplayName(nombre.trim());

      // ✅ Guardar con direcciones como lista
      await _db.collection('usuarios').doc(uid).set({
        'uid': uid,
        'nombre': nombre.trim(),
        'email': email.trim(),
        'telefono': telefono.trim(),
        'rol': 'cliente',
        'creadoEn': FieldValue.serverTimestamp(),
        'ultimoAcceso': FieldValue.serverTimestamp(),
        // ✅ NUEVO: lista de direcciones
        'direcciones': (calle.trim().isNotEmpty || ciudad.trim().isNotEmpty)
            ? [
                {
                  'calle': calle.trim(),
                  'ciudad': ciudad.trim(),
                  'principal': true,
                }
              ]
            : [],
      });

      return ResultadoAuth(exitoso: true, mensaje: '¡Cuenta creada exitosamente!');
    } on FirebaseAuthException catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: _traducirError(e.code));
    } catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: 'Error inesperado. Intenta de nuevo.');
    }
  }

  // ─── LOGIN ────────────────────────────────────────────────────
  static Future<ResultadoAuth> iniciarSesion({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Actualizar último acceso
      final uid = _auth.currentUser!.uid;
      await _db.collection('usuarios').doc(uid).update({
        'ultimoAcceso': FieldValue.serverTimestamp(),
      });

      return ResultadoAuth(exitoso: true, mensaje: '¡Sesión iniciada exitosamente!');
    } on FirebaseAuthException catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: _traducirError(e.code));
    } catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: 'Error inesperado. Intenta de nuevo.');
    }
  }

  // ─── CERRAR SESIÓN ────────────────────────────────────────────
  static Future<void> cerrarSesion() async {
    await _auth.signOut();
  }

  // ─── RECUPERAR CONTRASEÑA ─────────────────────────────────────
  static Future<ResultadoAuth> recuperarPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return ResultadoAuth(
        exitoso: true,
        mensaje: 'Se envió un correo para restablecer tu contraseña.',
      );
    } on FirebaseAuthException catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: _traducirError(e.code));
    }
  }

  // ─── ELIMINAR CUENTA ──────────────────────────────────────────
  static Future<ResultadoAuth> eliminarCuenta() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return ResultadoAuth(exitoso: false, mensaje: 'No hay sesión activa.');

      // Eliminar de Firestore
      await _db.collection('usuarios').doc(user.uid).delete();

      // Eliminar de Firebase Auth
      await user.delete();

      return ResultadoAuth(exitoso: true, mensaje: 'Cuenta eliminada correctamente.');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return ResultadoAuth(exitoso: false, mensaje: 'Por seguridad debes cerrar sesión, volver a iniciar y luego eliminar tu cuenta.');
      }
      return ResultadoAuth(exitoso: false, mensaje: _traducirError(e.code));
    } catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: 'Error al eliminar la cuenta.');
    }
  }

  // ─── LOGIN CON GOOGLE ─────────────────────────────────────────
  static Future<ResultadoAuth> iniciarSesionConGoogle() async {
    try {
      // Forzar siempre el selector de cuentas
      final googleSignIn = GoogleSignIn();
      await googleSignIn.signOut(); // limpia la sesión previa para mostrar picker
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        return ResultadoAuth(exitoso: false, mensaje: 'Inicio de sesión cancelado.');
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user!;

      final doc = await _db.collection('usuarios').doc(user.uid).get();
      if (!doc.exists) {
        await _db.collection('usuarios').doc(user.uid).set({
          'uid': user.uid,
          'nombre': user.displayName ?? 'Usuario',
          'email': user.email ?? '',
          'telefono': '',
          'rol': 'cliente',
          'direcciones': [],
          'creadoEn': FieldValue.serverTimestamp(),
          'ultimoAcceso': FieldValue.serverTimestamp(),
        });
      } else {
        await _db.collection('usuarios').doc(user.uid).update({
          'ultimoAcceso': FieldValue.serverTimestamp(),
        });
      }

      return ResultadoAuth(exitoso: true, mensaje: '¡Sesión iniciada con Google!');
    } on FirebaseAuthException catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: _traducirError(e.code));
    } catch (e) {
      return ResultadoAuth(exitoso: false, mensaje: 'Error al iniciar con Google.');
    }
  }

  // ─── OBTENER DATOS DEL USUARIO ────────────────────────────────
  static Future<Map<String, dynamic>?> obtenerDatosUsuario() async {
    final uid = usuarioActual?.uid;
    if (uid == null) return null;
    final doc = await _db.collection('usuarios').doc(uid).get();
    return doc.data();
  }

  // ─── GUARDAR DIRECCIONES ✅ NUEVO ─────────────────────────────
  static Future<void> guardarDirecciones(List<Map<String, dynamic>> direcciones) async {
    final uid = usuarioActual?.uid;
    if (uid == null) return;
    await _db.collection('usuarios').doc(uid).update({
      'direcciones': direcciones,
    });
  }

  // ─── TRADUCIR ERRORES DE FIREBASE ────────────────────────────
  static String _traducirError(String codigo) {
    switch (codigo) {
      case 'email-already-in-use':
        return 'Este correo ya está registrado. Intenta iniciar sesión.';
      case 'invalid-email':
        return 'El formato del correo no es válido.';
      case 'weak-password':
        return 'La contraseña debe tener al menos 6 caracteres.';
      case 'user-not-found':
        return 'No existe una cuenta con este correo.';
      case 'wrong-password':
        return 'La contraseña es incorrecta.';
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';
      case 'user-disabled':
        return 'Esta cuenta ha sido deshabilitada.';
      case 'too-many-requests':
        return 'Demasiados intentos fallidos. Espera un momento e intenta de nuevo.';
      case 'network-request-failed':
        return 'Sin conexión a internet. Verifica tu red.';
      default:
        return 'Ocurrió un error. Intenta de nuevo.';
    }
  }
}

// ─── Modelo de resultado ──────────────────────────────────────
class ResultadoAuth {
  final bool exitoso;
  final String mensaje;
  ResultadoAuth({required this.exitoso, required this.mensaje});
}