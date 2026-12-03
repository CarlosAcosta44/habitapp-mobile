class RoutineSummary {
  final String id;
  final String title;
  final String description;
  final int totalExercises;
  final String tipo;
  final String nivel;
  final int duracion;
  final List<String> habitNames;

  RoutineSummary({
    required this.id,
    required this.title,
    required this.description,
    required this.totalExercises,
    this.tipo = 'General',
    this.nivel = 'Intermedio',
    this.duracion = 30,
    this.habitNames = const [],
  });

  static int _asInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  factory RoutineSummary.fromJson(Map<String, dynamic> json) {
    final habitsList = json['routine_habits'] as List?;
    final parsedNames = habitsList
            ?.map((h) => h is Map ? (h['habit_name'] ?? h['nombre'] ?? '').toString() : h.toString())
            .where((name) => name.isNotEmpty)
            .toList() ??
        const <String>[];

    return RoutineSummary(
      id: (json['id'] ?? json['idrutina'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? json['objetivo'] ?? 'Rutina').toString(),
      description: (json['description'] ?? json['descripcion'] ?? '').toString(),
      totalExercises: json['totalExercises'] as int? ?? parsedNames.length,
      tipo: (json['tipo'] ?? 'General').toString(),
      nivel: (json['nivel'] ?? 'Intermedio').toString(),
      duracion: _asInt(json['duracion'], 30),
      habitNames: parsedNames,
    );
  }
}
