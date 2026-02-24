// lib/providers/movimiento_provider.dart

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/movimiento.dart';

class MovimientoProvider extends ChangeNotifier {
  List<Movimiento> _movimientos = [];
  bool _isLoading = false;
  String? _error;

  List<Movimiento> get movimientos => _movimientos;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final ApiService _apiService = ApiService();

  // Obtener últimos 5 movimientos para dashboard
  List<Movimiento> get ultimosMovimientos {
    if (_movimientos.isEmpty) return [];
    return _movimientos.take(5).toList();
  }

  // Cargar historial de movimientos
  Future<void> cargarMovimientos({int limite = 50}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _movimientos = await _apiService.getMovimientos(limite);
      print('Movimientos cargados: ${_movimientos.length}');
    } catch (e) {
      _error = e.toString();
      print('Error cargando movimientos: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Limpiar errores
  void clearError() {
    _error = null;
    notifyListeners();
  }
}