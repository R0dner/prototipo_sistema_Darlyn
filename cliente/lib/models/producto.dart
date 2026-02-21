// lib/models/producto.dart

class Producto {
  final int id;
  final String nombre;
  final double precio;  // ← Se mantiene como double
  final int stock;

  Producto({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.stock,
  });

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: json['id'] ?? 0,
      nombre: json['nombre'] ?? '',
      // SOLUCIÓN: Convertir a double de forma segura
      precio: _parsePrecio(json['precio']),
      stock: json['stock'] ?? 0,
    );
  }

  // Función auxiliar para convertir el precio a double
  static double _parsePrecio(dynamic precio) {
    if (precio == null) return 0.0;
    if (precio is double) return precio;
    if (precio is int) return precio.toDouble();
    if (precio is String) {
      // Intentar convertir el string a double
      return double.tryParse(precio) ?? 0.0;
    }
    return 0.0;
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'precio': precio,  // Flutter lo envía como número
      'stock': stock,
    };
  }
}