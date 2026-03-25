import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

// ✅ DEBE ser top-level (fuera de cualquier clase)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('📩 Background: ${message.notification?.title}');
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _canal = AndroidNotificationChannel(
    'granero_del_norte_channel',
    'Granero del Norte',
    description: 'Notificaciones de pedidos y stock',
    importance: Importance.high,
    playSound: true,
  );

  // ── Inicializar ───────────────────────────────────────────────
  static Future<void> inicializar() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_canal);

    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen(_onForeground);
  }

  // ── Notificación local cuando la app está en primer plano ─────
  static void _onForeground(RemoteMessage message) {
    final n = message.notification;
    if (n == null) return;
    _local.show(
      n.hashCode,
      n.title,
      n.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _canal.id,
          _canal.name,
          channelDescription: _canal.description,
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFF009688),
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── Guardar token al iniciar sesión ───────────────────────────
  // Guarda SOLO en 'fcmToken' — campo único que usa la Cloud Function
  static Future<void> guardarToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final token = await _messaging.getToken();
      if (token == null) return;

      // Guardar solo fcmToken — limpiar campos viejos si existen
      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .set({
        'fcmToken': token,
        'fcmTokenActualizado': FieldValue.serverTimestamp(),
        // Eliminar campos duplicados que causan inconsistencia
        'fcmTokens': FieldValue.delete(),
        'ultimoToken': FieldValue.delete(),
      }, SetOptions(merge: true));

      // Renovar token automáticamente cuando Firebase lo rota
      _messaging.onTokenRefresh.listen((nuevoToken) async {
        final u = FirebaseAuth.instance.currentUser;
        if (u == null) return;
        await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(u.uid)
            .update({
          'fcmToken': nuevoToken,
          'fcmTokenActualizado': FieldValue.serverTimestamp(),
        });
        debugPrint('🔄 FCM Token renovado');
      });

      debugPrint('✅ FCM Token guardado: ${token.substring(0, 20)}...');
    } catch (e) {
      debugPrint('❌ Error guardando token: $e');
    }
  }

  // ── Borrar token al cerrar sesión ─────────────────────────────
  static Future<void> borrarToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .update({'fcmToken': FieldValue.delete()});
      await _messaging.deleteToken();
      debugPrint('🗑️ FCM Token eliminado');
    } catch (_) {}
  }
}