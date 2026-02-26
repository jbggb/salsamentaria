import 'package:cloud_firestore/cloud_firestore.dart';

class CategoriaService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// ✅ Obtener todas las categorías EN TIEMPO REAL (sin orderBy para evitar errores)
  Stream<List<Map<String, dynamic>>> obtenerCategoriasStream() {
    print('🔄 Obteniendo categorías...');
    
    return _firestore
        .collection('tipo_producto')
        .where('activo', isEqualTo: true)
        // .orderBy('nombre')  // ❌ Comenta esto temporalmente
        .snapshots()
        .map((snapshot) {
          print('✅ Se obtuvieron ${snapshot.docs.length} categorías');
          
          final categorias = snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            print('📌 Categoría: ${data['nombre']}');
            return data;
          }).toList();
          
          // Ordena en el código en lugar de en Firestore
          categorias.sort((a, b) => 
            (a['nombre'] as String).compareTo(b['nombre'] as String)
          );
          
          return categorias;
        })
        .handleError((error) {
          print('❌ Error al obtener categorías: $error');
          return [];
        });
  }

  /// Crear una nueva categoría
  Future<Map<String, dynamic>> crearCategoria({
    required String nombre,
    String? descripcion,
  }) async {
    try {
      final docRef = await _firestore.collection('tipo_producto').add({
        'nombre': nombre,
        'descripcion': descripcion ?? '',
        'activo': true,
        'fechaCreacion': FieldValue.serverTimestamp(),
      });

      print('✅ Categoría creada: $nombre');

      return {
        'exito': true,
        'mensaje': 'Categoría creada exitosamente',
        'id': docRef.id,
      };
    } catch (e) {
      print('❌ Error al crear categoría: $e');
      return {
        'exito': false,
        'mensaje': 'Error al crear categoría: $e',
      };
    }
  }

  /// Eliminar una categoría (marcar como inactiva)
  Future<Map<String, dynamic>> eliminarCategoria(String idCategoria) async {
    try {
      await _firestore
          .collection('tipo_producto')
          .doc(idCategoria)
          .update({'activo': false});

      return {
        'exito': true,
        'mensaje': 'Categoría eliminada exitosamente',
      };
    } catch (e) {
      return {
        'exito': false,
        'mensaje': 'Error al eliminar categoría: $e',
      };
    }
  }
}
