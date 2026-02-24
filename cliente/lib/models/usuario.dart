// lib/models/usuario.dart

class Usuario {
  final int id;
  final String nombre;
  final String email;
  final String rol;
  final bool activo; // ← Se mantiene como bool en Dart
  final DateTime? fechaCreacion;

  Usuario({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.activo,
    this.fechaCreacion,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    // Función para convertir a bool correctamente
    bool toBool(dynamic value) {
      if (value == null) return false;
      if (value is bool) return value;
      if (value is int) return value == 1; // 1 = true, 0 = false
      if (value is String) return value.toLowerCase() == 'true' || value == '1';
      return false;
    }

    return Usuario(
      id: json['id'] ?? 0,
      nombre: json['nombre'] ?? '',
      email: json['email'] ?? '',
      rol: json['rol'] ?? 'vendedor',
      activo: toBool(json['activo']), // ← Usar la función de conversión
      fechaCreacion: json['fecha_creacion'] != null 
          ? DateTime.parse(json['fecha_creacion']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'email': email,
      'rol': rol,
      'activo': activo,
    };
  }
}