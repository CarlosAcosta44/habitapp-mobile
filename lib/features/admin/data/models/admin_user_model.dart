class AdminUser {
  final String id;
  final String nombre;
  final String apellido;
  final String email;
  final String role;
  final String status;
  final String? avatarUrl;

  const AdminUser({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.email,
    required this.role,
    required this.status,
    this.avatarUrl,
  });

  String get fullName {
    final combined = '$nombre $apellido'.trim();
    return combined.isNotEmpty ? combined : 'Usuario';
  }

  bool get isCoach {
    final upper = role.toUpperCase();
    return upper == 'ENTRENADOR' || upper == 'TRAINER';
  }

  bool get isSuspended => status.toLowerCase() == 'suspendido';

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: (json['idusuario'] ?? json['id'] ?? '').toString(),
      nombre: (json['nombre'] ?? 'Usuario').toString(),
      apellido: (json['apellido'] ?? '').toString(),
      email: (json['correo'] ?? json['email'] ?? '').toString(),
      role: (json['nombrerol'] ?? json['role'] ?? 'Usuario').toString(),
      status: (json['estado_cuenta'] ?? json['estado'] ?? 'Activo').toString(),
      avatarUrl: (json['fotoperfil'] ?? json['avatar_url']) as String?,
    );
  }
}

class PaginatedAdminUsers {
  final List<AdminUser> users;
  final int total;

  const PaginatedAdminUsers({
    required this.users,
    required this.total,
  });
}

