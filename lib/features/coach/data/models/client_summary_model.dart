class ClientSummary {
  final String id;
  final String fullName;
  final String email;
  final String? avatarUrl;
  final int totalPoints;
  final int currentStreak;
  final int compliancePercent;
  final int completedToday;
  final int totalHabits;

  ClientSummary({
    required this.id,
    required this.fullName,
    required this.email,
    this.avatarUrl,
    this.totalPoints = 0,
    this.currentStreak = 0,
    this.compliancePercent = 0,
    this.completedToday = 0,
    this.totalHabits = 0,
  });

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  factory ClientSummary.fromJson(Map<String, dynamic> json) {
    final clientData = json['client'] is Map<String, dynamic>
        ? json['client'] as Map<String, dynamic>
        : json;
    final composedName =
        '${clientData['nombre'] ?? ''} ${clientData['apellido'] ?? ''}'.trim();
    return ClientSummary(
      id: (clientData['id'] ?? clientData['idusuario'] ?? '').toString(),
      fullName: (clientData['fullName'] ??
              clientData['full_name'] ??
              clientData['name'] ??
              composedName)
          .toString(),
      email: (clientData['email'] ?? clientData['correo'] ?? '').toString(),
      avatarUrl: (clientData['avatarUrl'] ??
          clientData['avatar_url'] ??
          clientData['fotoperfil']) as String?,
      totalPoints: _asInt(clientData['total_points'] ?? clientData['puntostotales']),
      currentStreak: _asInt(clientData['racha_actual'] ?? clientData['currentStreak']),
      compliancePercent: _asInt(clientData['cumplimiento'] ?? clientData['cumplimiento_global']),
      completedToday: _asInt(clientData['completados_hoy']),
      totalHabits: _asInt(clientData['total_habitos']),
    );
  }
}
