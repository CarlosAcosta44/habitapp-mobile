import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../data/models/habit_stats.dart';
import '../../providers/reports_provider.dart';
import '../../providers/pdf_report_provider.dart';

const _kGreen = Color(0xFF4CAF50);
const _kOrange = Color(0xFFFF9800);

class ReportsScreen extends ConsumerStatefulWidget {
  final String? userId;
  const ReportsScreen({super.key, this.userId});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(habitStatsProvider(targetUserId: widget.userId));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: widget.userId != null 
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text(
          widget.userId != null ? 'Progreso del Cliente' : 'Progreso y Métricas',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.shadow
                        .withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.ios_share,
                size: 16,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            // INFO 3: Lógica para Compartir
            // Aquí se conectará el botón superior derecho con la librería 'share_plus'
            // para enviar una captura del reporte o los datos principales por redes sociales.
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: reportAsync.when(
        data: (stats) => _buildBody(stats),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_rounded, size: 44, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 12),
                Text(
                  e.toString().replaceFirst('Exception: ', ''),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(habitStatsProvider(targetUserId: widget.userId)),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(HabitStats stats) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSegmentedControl(),
          const SizedBox(height: 20),
          _buildGlobalCompliance(stats),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStreakCard(
                  'Racha actual',
                  '${stats.currentStreak} días',
                  'Activa hoy',
                  true,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStreakCard(
                  'Racha máxima',
                  '${stats.maxStreak} días',
                  'Récord histórico',
                  false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInsightsCards(stats),
          const SizedBox(height: 16),
          _buildWeeklyVolume(stats),
          const SizedBox(height: 16),
          _buildMonthConsistency(stats),
          const SizedBox(height: 16),
          _buildSmartInsight(stats),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () async {
              await ref
                  .read(pdfReportProvider.notifier)
                  .generateAndDownload(stats, timeframe: 'General');
            },
            icon: const Icon(Icons.download, size: 18),
            label: const Text('Descargar reporte (PDF)'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSegmentedControl() {
    return const SizedBox.shrink(); // Tabs eliminadas por solicitud del usuario
  }

  Widget _buildGlobalCompliance(HabitStats stats) {
    final cumplimiento = stats.weeklyCompliancePercentage;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CUMPLIMIENTO GLOBAL',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      '${cumplimiento.round()}%',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '+6% vs sem. ant.',
                        style: TextStyle(
                          color: _kGreen,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${stats.completedDays} de ${stats.totalExpectedDays} completados esta semana',
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 70,
            height: 70,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: cumplimiento / 100,
                  strokeWidth: 8,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest,
                  color: Theme.of(context).colorScheme.primary,
                ),
                Center(
                  child: Text(
                    '${stats.completedDays}/${stats.totalExpectedDays}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(
    String title,
    String value,
    String subtitle,
    bool isCurrent,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? Theme.of(context).colorScheme.primary
                            .withValues(alpha: 0.1)
                      : _kOrange.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCurrent ? Icons.local_fire_department : Icons.emoji_events,
                  size: 16,
                  color: isCurrent
                      ? Theme.of(context).colorScheme.primary
                      : _kOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                isCurrent ? Icons.trending_up : Icons.star,
                size: 12,
                color: isCurrent ? _kGreen : _kOrange,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isCurrent ? _kGreen : _kOrange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsCards(HabitStats stats) {
    final constante = stats.mostConsistentHabit;
    final oportunidad = stats.improvementOpportunity;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          if (constante == null && oportunidad == null)
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                'Completa tus hábitos para desbloquear tus insights.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
            ),
          if (constante != null)
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.water_drop, color: _kGreen),
              ),
              title: const Text(
                'MÁS CONSTANTE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _kGreen,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    constante.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Racha activa de ${constante.streak} días seguidos',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${constante.rate}%',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _kGreen,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'cumplido',
                    style: TextStyle(
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          if (constante != null && oportunidad != null) const Divider(height: 1),
          if (oportunidad != null)
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kOrange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.menu_book, color: _kOrange),
              ),
              title: const Text(
                'OPORTUNIDAD DE MEJORA',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _kOrange,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    oportunidad.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Cumplimiento del ${oportunidad.rate}%',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${oportunidad.rate}%',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _kOrange,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'cumplido',
                    style: TextStyle(
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  double _calculateMaxChartY(List<dynamic> chartData) {
    double maxY = 10.0;
    for (final data in chartData) {
      if (data.y > maxY) {
        maxY = data.y;
      }
    }
    return (maxY * 1.2).ceilToDouble();
  }

  Widget _buildBottomTitleWidget(double value) {
    const days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final isToday = DateTime.now().weekday == value.toInt() + 1;
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Text(
        days[value.toInt()],
        style: TextStyle(
          color: isToday ? colorScheme.primary : colorScheme.onSurfaceVariant,
          fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  BarChartGroupData _buildBarGroup(dynamic spot, double maxY) {
    final i = spot.x.toInt();
    final isToday = DateTime.now().weekday == i + 1;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    return BarChartGroupData(
      x: i,
      barRods: [
        BarChartRodData(
          toY: spot.y,
          color: isToday ? primary : primary.withValues(alpha: 0.5),
          width: 20,
          borderRadius: BorderRadius.circular(4),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: maxY,
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyVolume(HabitStats stats) {
    final chartDataAsync = ref.watch(weeklyProgressChartDataProvider(targetUserId: widget.userId));

    return chartDataAsync.when(
      data: (chartData) {
        final totalSemanal = chartData.fold<double>(0, (a, b) => a + b.y);
        final maxY = _calculateMaxChartY(chartData);

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Volumen Semanal',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Meta: 7/día',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Hábitos completados por día',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 150,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: maxY,
                    barTouchData: const BarTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) => _buildBottomTitleWidget(value),
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 36, // Más espacio para números grandes
                          getTitlesWidget: (val, meta) => Text(
                            val.toInt().toString(),
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 3,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: chartData.map((spot) => _buildBarGroup(spot, maxY)).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'Total semanal : ',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${totalSemanal.toInt()} completados',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error cargando gráfico: $e')),
    );
  }

  Widget _buildMonthConsistency(HabitStats stats) {
    // Aquí implementamos un heatmap sencillo o UI de días activos.
    // Para no excedernos de complejidad, mostraremos la UI base con un texto descriptivo o grilla sencilla.
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Consistencia del Mes',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Últimos 30 días',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Mapa de actividad de hábitos',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          // Grilla heatmap con datos reales
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: stats.monthlyProgress.length,
            itemBuilder: (context, index) {
              final dp = stats.monthlyProgress[index];
              int completed = dp.value.toInt();
              
              Color color = Theme.of(context).colorScheme.surfaceContainerHighest;
              if (completed == 1) {
                color = Theme.of(context).colorScheme.primary.withValues(alpha: 0.3);
              } else if (completed == 2) {
                color = Theme.of(context).colorScheme.primary.withValues(alpha: 0.6);
              } else if (completed >= 3) {
                color = Theme.of(context).colorScheme.primary;
              }
              return Tooltip(
                message: '${dp.label}: $completed completados',
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSmartInsight(HabitStats stats) {
    if (stats.smartInsight.isEmpty) return const SizedBox.shrink();
    
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? colorScheme.primaryContainer.withValues(alpha: 0.2) : const Color(0xFFEBF3FE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: colorScheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Insight Inteligente de IA',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            stats.smartInsight,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurface,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
