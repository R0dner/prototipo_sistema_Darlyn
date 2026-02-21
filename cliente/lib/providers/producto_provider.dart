import 'package:flutter/material.dart';
import '../models/producto.dart';
import '../services/api_service.dart';

class ProductoProvider extends ChangeNotifier {
  List<Producto> _productos = [];
  bool _isLoading = false;
  String? _error;

  List<Producto> get productos => _productos;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final ApiService _apiService = ApiService();

  // Cargar todos los productos
  Future<void> cargarProductos() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _productos = await _apiService.getProductos();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Agregar un producto
  Future<bool> agregarProducto(String nombre, double precio, int stock) async {
    _isLoading = true;
    notifyListeners();

    try {
      final nuevo = await _apiService.createProducto(nombre, precio, stock);
      _productos.add(nuevo);
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Actualizar un producto
  Future<bool> actualizarProducto(int id, String nombre, double precio, int stock) async {
    _isLoading = true;
    notifyListeners();

    try {
      final actualizado = await _apiService.updateProducto(id, nombre, precio, stock);
      final index = _productos.indexWhere((p) => p.id == id);
      if (index != -1) {
        _productos[index] = actualizado;
      }
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Eliminar un producto
  Future<bool> eliminarProducto(int id) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _apiService.deleteProducto(id);
      _productos.removeWhere((p) => p.id == id);
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}