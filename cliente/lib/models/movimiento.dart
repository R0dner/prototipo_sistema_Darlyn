// lib/models/movimiento.dart

import 'package:flutter/material.dart';

class Movimiento {
  final int id;
  final int productoId;
  final String productoNombre;
  final String tipo; // 'venta', 'ajuste', 'baja'
  final int cantidad;
  final double precioUnitario;
  final double total;
  final String? motivo;
  final DateTime fecha;
  final String? usuario;

  Movimiento({
    required this.id,
    required this.productoId,
    required this.productoNombre,
    required this.tipo,
    required this.cantidad,
    required this.precioUnitario,
    required this.total,
    this.motivo,
    required this.fecha,
    this.usuario,
  });

  factory Movimiento.fromJson(Map<String, dynamic> json) {
    // Función auxiliar para convertir a double
    double toDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) {
        // Intentar parsear el string a double
        return double.tryParse(value) ?? 0.0;
      }
      return 0.0;
    }

    // Función auxiliar para convertir a int
    int toInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) {
        return int.tryParse(value) ?? 0;
      }
      return 0;
    }

    return Movimiento(
      id: toInt(json['id']),
      productoId: toInt(json['producto_id']),
      productoNombre: json['producto_nombre'] ?? '',
      tipo: json['tipo'] ?? 'venta',
      cantidad: toInt(json['cantidad']),
      precioUnitario: toDouble(json['precio_unitario']),
      total: toDouble(json['total']),
      motivo: json['motivo'],
      fecha: json['fecha'] != null 
          ? DateTime.parse(json['fecha']) 
          : DateTime.now(),
      usuario: json['usuario_nombre'],
    );
  }

  // Para mostrar en la UI
  Color get colorTipo {
    switch (tipo) {
      case 'venta':
        return Colors.green;
      case 'ajuste':
        return Colors.blue;
      case 'baja':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData get iconoTipo {
    switch (tipo) {
      case 'venta':
        return Icons.shopping_cart;
      case 'ajuste':
        return Icons.tune;
      case 'baja':
        return Icons.remove_circle;
      default:
        return Icons.history;
    }
  }

  String get tipoTexto {
    switch (tipo) {
      case 'venta':
        return 'Venta';
      case 'ajuste':
        return 'Ajuste';
      case 'baja':
        return 'Baja';
      default:
        return tipo;
    }
  }
}