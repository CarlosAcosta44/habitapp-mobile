import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/screens/splash_screen.dart';
import '../../../../core/auth/role_utils.dart';

import '../../../habits/presentation/widgets/habit_card.dart';
import '../../../habits/providers/habits_provider.dart';
import '../../../profile/providers/profile_provider.dart';
import '../../providers/retos_provider.dart';


class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedDayOffset = 0; // 0 = Hoy, 1 = Mañana, etc.

  IconData _getCategoryIcon(String? iconName) {
    if (iconName == null) return Icons.category_outlined;
    switch (iconName.toLowerCase()) {
      case 'water_drop':
      case 'agua':
        return Icons.water_drop_outlined;
      case 'fitness_center':
      case 'deporte':
        return Icons.fitness_center;
      case 'self_improvement':
      case 'mindfulness':
      case 'mente':
        return Icons.self_improvement;
      case 'bedtime':
      case 'descanso':
        return Icons.bedtime_outlined;
      case 'restaurant':
      case 'nutricion':
        return Icons.restaurant_outlined;
      case 'checklist':
        return Icons.checklist_rtl_outlined;
      case 'salud':
        return Icons.favorite_outline;
      case 'lectura':
        return Icons.menu_book;
      default:
        return Icons.category_outlined;
    }
  }

  String _getShortDayName(int weekday) {
    switch (weekday) {
      case DateTime.monday: return 'Lun';
      case DateTime.tuesday: return 'Mar';
      case DateTime.wednesday: return 'Mié';
      case DateTime.thursday: return 'Jue';
      case DateTime.friday: return 'Vie';
      case DateTime.saturday: return 'Sáb';
      case DateTime.sunday: return 'Dom';
      default: return '';
    }
  }

  String _getMonthName(int month) {
    const months = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];
    return months[month - 1];
  }

  List<dynamic> _filterActiveHabitsForDate(List<dynamic> allHabits, DateTime selectedDate, int selectedWeekday) {
    return allHabits.where((h) {
      if (h.estado != 'Activo') return false;
      if (h.fechaInicio != null) {
        try {
          final startDate = DateTime.parse(h.fechaInicio!);
          final startDateOnly = DateTime(startDate.year, startDate.month, startDate.day);
          final selectedDateOnly = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
          if (selectedDateOnly.isBefore(startDateOnly)) return false;
        } catch (_) {}
      }
      return h.diasSemana.isEmpty || h.diasSemana.contains(selectedWeekday);
    }).toList();
  }

  int _countCompletedHabits(List<dynamic> habits, String selectedDateString) {
    return habits.where((h) {
      if (_selectedDayOffset == 0) return h.completadoHoy == true;
      return h.fechasCompletadas.contains(selectedDateString);
    }).length;
  }

  Color _resolveWeekDotColor(bool isSelected, int offsetFromToday) {
    if (isSelected) return Theme.of(context).colorScheme.surface;
    if (offsetFromToday == 0) return const Color(0xFF0F8A5D);
    return Colors.transparent;
  }

  Widget _buildWeekStrip(DateTime now) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: List.generate(7, (index) {
            final offsetFromToday = index - 3;
            final dayDate = now.add(Duration(days: offsetFromToday));
            final isSelected = offsetFromToday == _selectedDayOffset;
            final dayName = _getShortDayName(dayDate.weekday);

            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedDayOffset = offsetFromToday),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                  decoration: BoxDecoration(
                    color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        dayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Theme.of(context).colorScheme.surface : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${dayDate.day}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                            color: isSelected ? Theme.of(context).colorScheme.surface : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _resolveWeekDotColor(isSelected, offsetFromToday),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildHabitsListSection(List<dynamic> habits, String selectedDateString) {
    if (habits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text('No hay hábitos programados para hoy.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: habits.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final habit = habits[index];
        final isNumeric = habit.metaDiaria > 1;
        final rightText = isNumeric ? '${habit.progresoHoy.toInt()}/${habit.metaDiaria.toInt()}\n${habit.unidadMedida}' : null;
        final badgeText = isNumeric ? '${habit.rachaActual}d' : null;
        final isCompleted = _selectedDayOffset == 0 ? habit.completadoHoy : habit.fechasCompletadas.contains(selectedDateString);

        return GestureDetector(
          onTap: () => context.push('/habit/${habit.id}'),
          child: HabitCard(
            title: habit.nombre,
            subtitle: habit.descripcion ?? 'Sin descripción',
            icon: _getCategoryIcon(habit.categoria?.icono ?? habit.categoria?.nombre),
            iconColor: habit.categoria?.parsedColor ?? Theme.of(context).colorScheme.primary,
            badgeText: badgeText,
            isCompleted: isCompleted,
            isNumeric: isNumeric,
            rightText: rightText,
            onToggle: _selectedDayOffset == 0
                ? () => ref.read(habitsDashboardProvider.notifier).toggleHabit(habit.id)
                : null,
          ),
        );
      },
    );
  }

  double _extractRetoProgress(Map<dynamic, dynamic> reto) {
    final rawPct = reto['progreso_porcentaje'] ?? reto['progressPercentage'];
    if (rawPct is num) {
      return (rawPct > 1 ? rawPct / 100.0 : rawPct.toDouble()).clamp(0.0, 1.0);
    }
    final current = (reto['progreso_usuario'] ??
        reto['currentProgress'] ??
        reto['current_progress'] ??
        reto['progreso'] ??
        0);
    final target = (reto['duracion_dias'] ??
        reto['targetCount'] ??
        reto['target_count'] ??
        reto['meta'] ??
        7);
    final currentNum = current is num ? current.toDouble() : double.tryParse(current.toString()) ?? 0.0;
    final targetNum = target is num ? target.toDouble() : double.tryParse(target.toString()) ?? 7.0;
    if (targetNum <= 0) return 0.0;
    return (currentNum / targetNum).clamp(0.0, 1.0);
  }

  String _extractRetoId(Map<dynamic, dynamic> reto) {
    return (reto['id'] ?? reto['id_reto'] ?? reto['idReto'] ?? reto['idreto'] ?? '').toString();
  }

  Widget _buildRetosCarousel(AsyncValue<List<dynamic>> retosAsync) {
    return SizedBox(
      height: 170,
      child: retosAsync.when(
        data: (retos) {
          if (retos.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Aún no estás inscrito en ningún reto.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/challenges'),
                    icon: const Icon(Icons.emoji_events_outlined, size: 18),
                    label: const Text('Explorar retos'),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: retos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final reto = retos[index] as Map<dynamic, dynamic>;
              final color = index % 2 == 0 ? Theme.of(context).colorScheme.secondary : const Color(0xFF0F8A5D);
              final progress = _extractRetoProgress(reto);
              final retoId = _extractRetoId(reto);
              final puntos = reto['puntosRecompensa'] ?? reto['puntos_recompensa'] ?? reto['puntos'] ?? 50;

              return GestureDetector(
                onTap: retoId.isNotEmpty
                    ? () => context.push('/community/challenge/$retoId')
                    : null,
                child: _ChallengeCard(
                  title: (reto['titulo'] ?? reto['nombre'] ?? 'Reto').toString(),
                  subtitle: (reto['descripcion'] ?? 'Reto activo').toString(),
                  progressText: '${(progress * 100).round()}% completado',
                  progress: progress,
                  color: color,
                  badgeText: '$puntos pts',
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Error al cargar retos')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final habitsAsync = ref.watch(habitsDashboardProvider);
    final retosAsync = ref.watch(retosProvider);
    final profileState = ref.watch(profileProvider);
    final now = DateTime.now();

    final selectedDate = now.add(Duration(days: _selectedDayOffset));
    final selectedWeekday = selectedDate.weekday;
    final selectedDateString = "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";
    final dynamicQuote = SplashData.dailyQuote;
    final splashImage = SplashData.splashImage;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(habitsDashboardProvider.notifier).refresh();
            ref.invalidate(retosProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header Custom ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Image.asset(
                            'assets/images/logo-habitapp.png',
                            width: 24,
                            height: 24,
                            errorBuilder: (context, error, stackTrace) =>
                                Icon(Icons.extension, color: Theme.of(context).colorScheme.primary, size: 24),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'HabitApp',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurface),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          if (canAccessCoachPortal(profileState.value?.nombrerol))
                            IconButton(
                              tooltip: 'Portal del Entrenador',
                              icon: Icon(
                                Icons.fitness_center_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              onPressed: () => context.push('/coach'),
                            ),
                          if (canAccessAdminPanel(profileState.value?.nombrerol))
                            IconButton(
                              tooltip: 'Panel de Administración',
                              icon: Icon(
                                Icons.admin_panel_settings_outlined,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                              onPressed: () => context.push('/admin'),
                            ),
                          GestureDetector(
                            onTap: () => context.push('/profile'),
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.15),
                              backgroundImage: (profileState.value?.fotoperfil != null)
                                  ? NetworkImage(profileState.value!.fotoperfil!)
                                  : null,
                              child: (profileState.value?.fotoperfil == null)
                                  ? Icon(Icons.person_outline, color: Theme.of(context).colorScheme.secondary, size: 20)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                habitsAsync.when(
                  data: (allHabits) {
                    final habits = _filterActiveHabitsForDate(allHabits, selectedDate, selectedWeekday);
                    final completedCount = _countCompletedHabits(habits, selectedDateString);
                    final totalCount = habits.length;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),
                          
                          // ── Fila de Fecha y Nivel ──
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3), width: 1.5),
                                ),
                                child: Icon(Icons.calendar_today_rounded, color: Theme.of(context).colorScheme.secondary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${selectedDate.day} ${_getMonthName(selectedDate.month)}, ${selectedDate.year}',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '$completedCount de $totalCount hábitos',
                                          style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                        ),
                                        Text(
                                          '${totalCount > 0 ? (completedCount / totalCount * 100).round() : 0}%',
                                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 8,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: totalCount > 0 ? completedCount / totalCount : 0,
                                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                                          valueColor: AlwaysStoppedAnimation(Theme.of(context).colorScheme.primary),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          
                          // ── Calendario Semanal Strip ──
                          _buildWeekStrip(now),
                          const SizedBox(height: 24),
                          
                          // ── Banner Paisaje Motivacional ──
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              image: DecorationImage(
                                image: AssetImage(splashImage),
                                fit: BoxFit.cover,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
                                  color: Colors.black.withValues(alpha: 0.35),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        dynamicQuote != null ? '«${dynamicQuote.phrase}»' : '«Cada nuevo amanecer es una nueva oportunidad»',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 16, 
                                          fontWeight: FontWeight.w800, 
                                          color: Colors.white,
                                          shadows: [
                                            Shadow(color: Colors.black87, blurRadius: 8, offset: Offset(0, 2))
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        dynamicQuote != null && dynamicQuote.author.isNotEmpty ? '- ${dynamicQuote.author}' : '',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12, 
                                          fontWeight: FontWeight.w600, 
                                          fontStyle: FontStyle.italic,
                                          color: Colors.white.withValues(alpha: 0.9),
                                          shadows: const [
                                            Shadow(color: Colors.black87, blurRadius: 6, offset: Offset(0, 1))
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          
                          // ── Encabezado Lista de Hábitos ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '$totalCount tareas',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                              ),
                              Text('Ver todos', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // ── Lista de Hábitos ──
                          _buildHabitsListSection(habits, selectedDateString),
                            
                          const SizedBox(height: 24),
                          
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => context.push('/archived-habits'),
                              icon: Icon(Icons.archive_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              label: Text('Ver hábitos archivados', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                            ),
                          ),

                          const SizedBox(height: 28),
                          
                          // ── Tus Retos ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Tus retos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                              GestureDetector(
                                onTap: () => context.push('/challenges'),
                                child: const Row(
                                  children: [
                                    Text('Ver todos', style: TextStyle(color: Color(0xFF0F8A5D), fontWeight: FontWeight.w700, fontSize: 13)),
                                    Icon(Icons.chevron_right, color: Color(0xFF0F8A5D), size: 16),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildRetosCarousel(retosAsync),


                          const SizedBox(height: 120), // Margen inferior para FAB y BottomNav
                        ],
                      ),
                    );
                  },
                  loading: () => const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator())),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 48.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 48,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            error.toString().replaceFirst('Exception: ', ''),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => ref.invalidate(habitsDashboardProvider),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  Widgets Auxiliares
// ─────────────────────────────────────────────────────────

class _ChallengeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String progressText;
  final double progress;
  final Color color;
  final String badgeText;

  const _ChallengeCard({
    required this.title,
    required this.subtitle,
    required this.progressText,
    required this.progress,
    required this.color,
    required this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.emoji_events_outlined, color: color, size: 20),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text(badgeText, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Expanded(
            child: Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Progreso', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
              Text(progressText, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }
}
