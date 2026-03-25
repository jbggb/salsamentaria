import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;

/// Servicio de conectividad a internet.
/// Distingue entre "hay red" y "hay internet real" (ping a Google).
class ConectividadService {
  static final ConectividadService _instance = ConectividadService._();
  factory ConectividadService() => _instance;
  ConectividadService._();

  final _ctrl = StreamController<bool>.broadcast();
  Stream<bool> get stream => _ctrl.stream;

  bool _hayInternet = true;
  bool get hayInternet => _hayInternet;

  StreamSubscription? _sub;

  void inicializar() {
    Connectivity().onConnectivityChanged.listen((results) async {
      final sinRed = results.every((r) => r == ConnectivityResult.none);
      if (sinRed) {
        _actualizar(false);
      } else {
        final ping = await _verificarInternet();
        _actualizar(ping);
      }
    });

    // Verificar estado inicial
    _verificarYActualizar();
  }

  Future<void> _verificarYActualizar() async {
    final ping = await _verificarInternet();
    _actualizar(ping);
  }

  Future<bool> _verificarInternet() async {
    try {
      final resp = await http
          .get(Uri.parse('https://www.google.com'))
          .timeout(const Duration(seconds: 5));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  void _actualizar(bool valor) {
    if (_hayInternet != valor) {
      _hayInternet = valor;
      _ctrl.add(valor);
    }
  }

  Future<bool> verificar() => _verificarInternet();

  void dispose() {
    _sub?.cancel();
    _ctrl.close();
  }
}