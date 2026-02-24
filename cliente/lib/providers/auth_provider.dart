// lib/providers/auth_provider.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ← ESTA ES LA QUE FALTABA
import 'dart:convert'; // ← ESTA TAMBIÉN ES NECESARIA
import '../services/api_service.dart';
import '../models/usuario.dart';

class AuthProvider extends ChangeNotifier {
  Usuario? _usuario;
  String? _token;
  bool _isLoading = false;
  String? _error;

  // Getters
  Usuario? get usuario => _usuario;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _token != null && _usuario != null;

  final ApiService _apiService = ApiService();

  AuthProvider() {
    _cargarSesion();
  }

  // Cargar sesión guardada
  Future<void> _cargarSesion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('token');
      final usuarioJson = prefs.getString('usuario');
      
      if (_token != null && usuarioJson != null) {
        try {
          final Map<String, dynamic> usuarioMap = json.decode(usuarioJson);
          _usuario = Usuario.fromJson(usuarioMap);
          print('Sesión cargada: ${_usuario?.nombre}');
          notifyListeners();
        } catch (e) {
          print('Error cargando usuario: $e');
          await _limpiarSesion();
        }
      }
    } catch (e) {
      print('Error en _cargarSesion: $e');
    }
  }

  // Iniciar sesión
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      print('Intentando login con: $email');
      final response = await _apiService.login(email, password);
      
      if (response != null && response.containsKey('token') && response.containsKey('usuario')) {
        _token = response['token'];
        _usuario = Usuario.fromJson(response['usuario']);
        
        // Guardar sesión
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', _token!);
        await prefs.setString('usuario', json.encode(_usuario!.toJson()));
        
        print('Login exitoso: ${_usuario?.nombre}');
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = 'Credenciales incorrectas';
        print('Login falló: respuesta inválida');
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      print('Error en login: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Cerrar sesión
  Future<void> logout() async {
    await _limpiarSesion();
    notifyListeners();
  }

  Future<void> _limpiarSesion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('usuario');
    } catch (e) {
      print('Error limpiando sesión: $e');
    }
    _token = null;
    _usuario = null;
  }

  // Registrar nuevo usuario (solo admin)
  Future<bool> registrarUsuario(String nombre, String email, String password, String rol) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (_token == null) {
        _error = 'No hay token de autenticación';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final response = await _apiService.registrarUsuario(
        nombre, email, password, rol, _token!
      );
      
      _isLoading = false;
      notifyListeners();
      return response != null;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Obtener lista de usuarios (solo admin)
  Future<List<Usuario>> getUsuarios() async {
    try {
      if (_token == null) return [];
      return await _apiService.getUsuarios(_token!);
    } catch (e) {
      print('Error obteniendo usuarios: $e');
      return [];
    }
  }

  // Actualizar usuario
  Future<bool> actualizarUsuario(int id, Map<String, dynamic> datos) async {
    try {
      if (_token == null) return false;
      return await _apiService.actualizarUsuario(id, datos, _token!);
    } catch (e) {
      print('Error actualizando usuario: $e');
      return false;
    }
  }

  // Eliminar usuario
  Future<bool> eliminarUsuario(int id) async {
    try {
      if (_token == null) return false;
      return await _apiService.eliminarUsuario(id, _token!);
    } catch (e) {
      print('Error eliminando usuario: $e');
      return false;
    }
  }

  // Verificar si el usuario actual es admin
  bool get isAdmin {
    return _usuario?.rol == 'admin';
  }
}