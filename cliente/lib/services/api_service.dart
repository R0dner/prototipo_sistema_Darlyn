// lib/services/api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/producto.dart';
import '../models/dashboard_stats.dart';
import '../models/usuario.dart';
import '../models/movimiento.dart';

class ApiService {
  static const String _baseUrl = 'http://localhost:3000/api';

  // ==================== PRODUCTOS ====================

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
      print('Error de conexión en getProductos: $e');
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
      print('Error en updateProducto: $e');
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
      print('Error en deleteProducto: $e');
      throw Exception('Error de conexión');
    }
  }

  // ==================== DASHBOARD ====================
  
  // ⭐⭐⭐ NUEVO: Obtener estadísticas del dashboard ⭐⭐⭐
  Future<DashboardStats> getDashboardStats() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/dashboard/stats'));
      
      if (response.statusCode == 200) {
        return DashboardStats.fromJson(json.decode(response.body));
      } else {
        throw Exception('Error cargando estadísticas: ${response.statusCode}');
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
        throw Exception('Error cargando productos bajo stock: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en getProductosBajoStock: $e');
      throw Exception('Error de conexión al cargar productos bajo stock');
    }
  }

  // ==================== VENTAS ====================

  // Registrar una venta
  Future<Map<String, dynamic>> registrarVenta(
      List<Map<String, dynamic>> productosVendidos, 
      String token
    ) async {
      try {
        final response = await http.post(
          Uri.parse('$_baseUrl/ventas'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode({'productosVendidos': productosVendidos}),
        );

        if (response.statusCode == 200) {
          return json.decode(response.body);
        } else {
          print('Error en venta: ${response.statusCode} - ${response.body}');
          throw Exception('Error al registrar venta: ${response.body}');
        }
      } catch (e) {
        print('Error en registrarVenta: $e');
        throw Exception('Error de conexión');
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

  // ==================== AUTENTICACIÓN ====================

  // Login
  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      print('Intentando login con: $email');
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );

      print('Respuesta login status: ${response.statusCode}');
      print('Respuesta login body: ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print('Error en login: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error en login (catch): $e');
      return null;
    }
  }

  // Registrar usuario (solo admin)
  Future<Map<String, dynamic>?> registrarUsuario(
    String nombre, 
    String email, 
    String password, 
    String rol,
    String token
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/register'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'nombre': nombre,
          'email': email,
          'password': password,
          'rol': rol,
        }),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        print('Error registrando usuario: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error en registrarUsuario: $e');
      return null;
    }
  }

  // Obtener todos los usuarios (solo admin)
  Future<List<Usuario>> getUsuarios(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/auth/usuarios'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        return data.map((json) => Usuario.fromJson(json)).toList();
      } else {
        print('Error obteniendo usuarios: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      print('Error en getUsuarios: $e');
      return [];
    }
  }

  // Actualizar usuario
  Future<bool> actualizarUsuario(int id, Map<String, dynamic> datos, String token) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/auth/usuarios/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(datos),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error en actualizarUsuario: $e');
      return false;
    }
  }

  // Eliminar usuario
  Future<bool> eliminarUsuario(int id, String token) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/auth/usuarios/$id'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error en eliminarUsuario: $e');
      return false;
    }
  }

  // ==================== MOVIMIENTOS ====================

  // Obtener historial de movimientos
  Future<List<Movimiento>> getMovimientos(int limite) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/movimientos?limite=$limite'),
      );
      
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        return data.map((json) => Movimiento.fromJson(json)).toList();
      } else {
        throw Exception('Error cargando movimientos');
      }
    } catch (e) {
      print('Error en getMovimientos: $e');
      throw Exception('Error de conexión');
    }
  }

  // Ajustar stock manualmente
  Future<Map<String, dynamic>> ajustarStock(int id, int cantidad, String motivo, String token) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/productos/ajustar-stock'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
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
        throw Exception(errorData['error'] ?? 'Error al ajustar stock');
      }
    } catch (e) {
      print('Error en ajustarStock: $e');
      throw Exception('Error de conexión');
    }
  }

}