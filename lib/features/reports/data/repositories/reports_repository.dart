import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/dio_client.dart';
import '../models/habit_stats.dart';

part 'reports_repository.g.dart';

class ReportsRepository {
  final Dio _dio;

  ReportsRepository(this._dio);

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  List<ChartDataPoint> _parseWeeklyProgress(List<dynamic> volumenSemanal) {
    const diasSemana = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final weeklyProgress = <ChartDataPoint>[];
    for (int i = 0; i < volumenSemanal.length && i < diasSemana.length; i++) {
      weeklyProgress.add(ChartDataPoint(
        label: diasSemana[i],
        value: _asDouble(volumenSemanal[i]),
      ));
    }
    return weeklyProgress;
  }

  List<ChartDataPoint> _parseMonthlyProgress(List<dynamic> consistenciaMes) {
    return consistenciaMes
        .whereType<Map>()
        .map((item) => ChartDataPoint(
              label: (item['fecha'] ?? '').toString(),
              value: _asDouble(item['activos']),
            ))
        .toList();
  }

  InsightData? _parseInsight(dynamic raw, {bool includeStreak = false}) {
    if (raw is! Map) return null;
    return InsightData(
      name: (raw['nombre'] ?? 'Hábito').toString(),
      streak: includeStreak ? _asInt(raw['racha']) : 0,
      rate: _asDouble(raw['rate']),
    );
  }

  HabitStats _mapToHabitStats(Map<String, dynamic> data) {
    final globalCompliance = _asDouble(data['cumplimiento_global']);
    return HabitStats(
      weeklyCompliancePercentage: globalCompliance,
      monthlyCompliancePercentage: globalCompliance,
      completedDays: _asInt(data['total_cumplido']),
      totalExpectedDays: _asInt(data['total_esperado']),
      currentStreak: _asInt(data['racha_actual']),
      maxStreak: _asInt(data['racha_maxima']),
      accumulatedPoints: _asInt(data['puntos_totales']),
      smartInsight: (data['insight'] ?? 'Continúa así para mantener tu consistencia.').toString(),
      weeklyProgress: _parseWeeklyProgress(data['volumen_semanal'] is List ? data['volumen_semanal'] as List : const []),
      monthlyProgress: _parseMonthlyProgress(data['consistencia_mes'] is List ? data['consistencia_mes'] as List : const []),
      mostConsistentHabit: _parseInsight(data['mas_constante'], includeStreak: true),
      improvementOpportunity: _parseInsight(data['oportunidad_mejora']),
    );
  }

  Future<HabitStats> getHabitStats(String currentUserId, {String? targetUserId}) async {
    final idToFetch = targetUserId ?? currentUserId;
    try {
      final response = await _dio.get('/reports/user/$idToFetch');

      if (response.statusCode == 200) {
        return _mapToHabitStats(response.data as Map<String, dynamic>);
      } else {
        throw Exception('Failed to load habit stats');
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.statusCode == 404) {
        // Devuelve datos por defecto si el endpoint aún no está completamente implementado
        return const HabitStats(
          weeklyCompliancePercentage: 0.0,
          monthlyCompliancePercentage: 0.0,
          completedDays: 0,
          currentStreak: 0,
          accumulatedPoints: 0,
          weeklyProgress: [],
          monthlyProgress: [],
        );
      }
      throw Exception('Network error fetching habit stats: ${e.message}');
    } catch (e) {
      throw Exception('Error fetching habit stats: $e');
    }
  }
}

@riverpod
ReportsRepository reportsRepository(Ref ref) {
  return ReportsRepository(ref.watch(dioClientProvider));
}
