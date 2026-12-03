class MyTrainerInfo {
  final String idEntrenador;
  final String fullName;
  final String email;
  final String? avatarUrl;
  final String especialidad;
  final int experiencia;
  final String? fechaInicio;

  const MyTrainerInfo({
    required this.idEntrenador,
    required this.fullName,
    required this.email,
    this.avatarUrl,
    this.especialidad = 'Entrenador de hábitos',
    this.experiencia = 0,
    this.fechaInicio,
  });

  factory MyTrainerInfo.fromJson(Map<String, dynamic> json) {
    final composed = '${json['nombre'] ?? ''} ${json['apellido'] ?? ''}'.trim();
    final rawExp = json['experiencia'];
    final exp = rawExp is num
        ? rawExp.round()
        : int.tryParse(rawExp?.toString() ?? '') ?? 0;

    return MyTrainerInfo(
      idEntrenador: (json['identrenador'] ?? json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? (composed.isNotEmpty ? composed : 'Entrenador')).toString(),
      email: (json['email'] ?? json['correo'] ?? '').toString(),
      avatarUrl: (json['fotoperfil'] ?? json['avatar_url']) as String?,
      especialidad: (json['especialidad'] ?? 'Especialista en hábitos').toString(),
      experiencia: exp,
      fechaInicio: json['fechainicio'] as String?,
    );
  }
}

