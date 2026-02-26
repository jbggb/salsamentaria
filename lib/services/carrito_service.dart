import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_carrito.dart';

class CarritoService {
  static final _db = FirebaseFirestore.instance;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // Referencia al documento del carrito del usuario
  static DocumentReference? get _carritoRef {
    if (_uid == null) return null;
    return _db.collection('carritos').doc(_uid);
  }

  // ── Guardar carrito completo en Firestore ─────────────────────
  static Future<void> guardar(List<ItemCarrito> items) async {
    if (_carritoRef == null) return;
    try {
      await _carritoRef!.set({
        'uid': _uid,
        'items': items.map((e) => e.toMap()).toList(),
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  // ── Cargar carrito desde Firestore ────────────────────────────
  static Future<List<ItemCarrito>> cargar() async {
    if (_carritoRef == null) return [];
    try {
      final doc = await _carritoRef!.get();
      if (!doc.exists) return [];
      final data = doc.data() as Map<String, dynamic>;
      final lista = data['items'] as List<dynamic>? ?? [];
      return lista.map((e) => ItemCarrito(
        nombre: e['nombre'],
        cantidad: e['cantidad'],
        precio: (e['precio'] as num).toDouble(),
        idProducto: e['idProducto'],
        imagen: e['imagen'] ?? '',
        categoria: e['categoria'] ?? '', // ✅ NUEVO
      )).toList();
    } catch (_) {
      return [];
    }
  }

  // ── Borrar carrito en Firestore (al vaciar o enviar pedido) ───
  static Future<void> borrar() async {
    if (_carritoRef == null) return;
    try {
      await _carritoRef!.delete();
    } catch (_) {}
  }
}