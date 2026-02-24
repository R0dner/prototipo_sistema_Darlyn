// lib/providers/dashboard_provider.dart

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/dashboard_stats.dart';
import '../models/producto.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardStats? _stats;
  List<Producto> _productosBajoStock = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  DashboardStats? get stats => _stats;
  List<Producto> get productosBajoStock => _productosBajoStock;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final ApiService _apiService = ApiService();

  // Cargar todos los datos del dashboard
  Future<void> cargarDashboard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Cargar en paralelo para mayor eficiencia
      await Future.wait([
        cargarStats(),
        cargarProductosBajoStock(),
      ]);
    } catch (e) {
      _error = e.toString();
      print('Error en cargarDashboard: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Cargar estadísticas
  Future<void> cargarStats() async {
    try {
      _stats = await _apiService.getDashboardStats();
    } catch (e) {
      print('Error específico en cargarStats: $e');
      throw Exception('Error cargando estadísticas: $e');
    }
  }

  // Cargar productos con bajo stock
  Future<void> cargarProductosBajoStock() async {
    try {
      _productosBajoStock = await _apiService.getProductosBajoStock(10);
    } catch (e) {
      print('Error específico en cargarProductosBajoStock: $e');
      throw Exception('Error cargando productos bajo stock: $e');
    }
  }

  // Refrescar datos manualmente
  Future<void> refrescarDashboard() async {
    await cargarDashboard();
  }
}