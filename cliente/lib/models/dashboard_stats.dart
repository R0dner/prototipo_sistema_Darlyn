// lib/models/dashboard_stats.dart

class DashboardStats {
  final int totalProductos;
  final int totalUnidades;
  final double valorTotal;
  final int productosBajoStock;
  final int productosSinStock;

  DashboardStats({
    required this.totalProductos,
    required this.totalUnidades,
    required this.valorTotal,
    required this.productosBajoStock,
    required this.productosSinStock,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    // Función auxiliar para convertir cualquier valor a int de forma segura
    int toInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) {
        // Intentar parsear el string a número
        return int.tryParse(value) ?? 0;
      }
      return 0;
    }

    // Función auxiliar para convertir cualquier valor a double
    double toDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) {
        return double.tryParse(value) ?? 0.0;
      }
      return 0.0;
    }

    return DashboardStats(
      totalProductos: toInt(json['totalProductos']),
      totalUnidades: toInt(json['totalUnidades']),
      valorTotal: toDouble(json['valorTotal']),
      productosBajoStock: toInt(json['productosBajoStock']),
      productosSinStock: toInt(json['productosSinStock']),
    );
  }
}