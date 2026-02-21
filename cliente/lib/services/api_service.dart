// lib/services/api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/producto.dart';
import '../models/dashboard_stats.dart'; // ← IMPORTANTE: Agregar esta importación

class ApiService {
  static const String _baseUrl = 'http://localhost:3000/api';

  // Obtener todos los productos
  Future<List<Producto>> getProductos() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/productos'));
      
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        return data.map((json) => Producto.fromJson(json)).toList();
      } else {
        throw Exception('Error ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('Error de conexión: $e');
      throw Exception('No se pudo conectar con el servidor');
    }
  }

  // Crear un producto
  Future<Producto> createProducto(String nombre, double precio, int stock) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/productos'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nombre': nombre,
          'precio': precio,
          'stock': stock,
        }),
      );

      if (response.statusCode == 201) {
        return Producto.fromJson(json.decode(response.body));
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Error al crear producto');
      }
    } catch (e) {
      print('Error en createProducto: $e');
      throw Exception('Error de conexión: $e');
    }
  }

  // Actualizar un producto
  Future<Producto> updateProducto(int id, String nombre, double precio, int stock) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/productos/$id'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nombre': nombre,
          'precio': precio,
          'stock': stock,
        }),
      );

      if (response.statusCode == 200) {
        return Producto.fromJson(json.decode(response.body));
      } else {
        throw Exception('Error al actualizar: ${response.body}');
      }
    } catch (e) {
      print('Error: $e');
      throw Exception('Error de conexión');
    }
  }

  // Eliminar un producto
  Future<void> deleteProducto(int id) async {
    try {
      final response = await http.delete(Uri.parse('$_baseUrl/productos/$id'));
      
      if (response.statusCode != 200) {
        throw Exception('Error al eliminar');
      }
    } catch (e) {
      print('Error: $e');
      throw Exception('Error de conexión');
    }
  }

  // Registrar una venta
  Future<Map<String, dynamic>> registrarVenta(List<Map<String, dynamic>> productosVendidos) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/ventas'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'productosVendidos': productosVendidos}),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error al registrar venta: ${response.body}');
      }
    } catch (e) {
      print('Error: $e');
      throw Exception('Error de conexión');
    }
  }

  // ===== NUEVOS MÉTODOS PARA DASHBOARD =====

  // Obtener estadísticas del dashboard
  Future<DashboardStats> getDashboardStats() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/dashboard/stats'));
      
      if (response.statusCode == 200) {
        return DashboardStats.fromJson(json.decode(response.body));
      } else {
        throw Exception('Error cargando estadísticas');
      }
    } catch (e) {
      print('Error en getDashboardStats: $e');
      throw Exception('Error de conexión al cargar estadísticas');
    }
  }

  // Obtener productos con bajo stock
  Future<List<Producto>> getProductosBajoStock(int limite) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/productos/bajo-stock/$limite'));
      
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        return data.map((json) => Producto.fromJson(json)).toList();
      } else {
        throw Exception('Error cargando productos bajo stock');
      }
    } catch (e) {
      print('Error en getProductosBajoStock: $e');
      throw Exception('Error de conexión al cargar productos bajo stock');
    }
  }

  // Registrar baja de producto
  Future<Map<String, dynamic>> registrarBaja(int id, int cantidad, String motivo) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/productos/baja'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'id': id,
          'cantidad': cantidad,
          'motivo': motivo,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Error al registrar baja');
      }
    } catch (e) {
      print('Error en registrarBaja: $e');
      throw Exception('Error de conexión al registrar baja');
    }
  }
}