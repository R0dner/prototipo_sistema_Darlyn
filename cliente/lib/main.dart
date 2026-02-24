// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/producto_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/auth_provider.dart'; // ← IMPORTANTE: Agregar esta importación
import 'screens/dashboard_screen.dart';
import 'providers/movimiento_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // AuthProvider debe ir PRIMERO
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        
        // Estos providers pueden depender de AuthProvider
        ChangeNotifierProvider(create: (_) => ProductoProvider()..cargarProductos()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()..cargarDashboard()),
        // En MultiProvider, agrega:
        ChangeNotifierProvider(create: (_) => MovimientoProvider()..cargarMovimientos()),
      ],
      child: MaterialApp(
        title: 'Sistema de Inventario Profesional',
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        home: const DashboardScreen(),
      ),
    );
  }
}

// Función para construir el tema
ThemeData _buildTheme() {
  return ThemeData(
    primarySwatch: Colors.blue,
    useMaterial3: true,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
      backgroundColor: Colors.blue,
      foregroundColor: Colors.white,
    ),
    cardTheme: CardThemeData(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: Colors.white,
      shadowColor: Colors.blue.withOpacity(0.2),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Colors.blue,
      foregroundColor: Colors.white,
    ),
  );
}