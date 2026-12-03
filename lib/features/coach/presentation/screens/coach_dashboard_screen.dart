import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/client_summary_model.dart';
import '../../data/models/routine_summary_model.dart';
import '../../data/repositories/coach_repository.dart';
import '../../providers/assign_routine_provider.dart';
import '../../providers/coach_dashboard_provider.dart';
import '../widgets/assign_routine_bottom_sheet.dart';

const _kExceptionPrefix = 'Exception: ';

class CoachDashboardScreen extends ConsumerStatefulWidget {
  const CoachDashboardScreen({super.key});

  @override
  ConsumerState<CoachDashboardScreen> createState() =>
      _CoachDashboardScreenState();
}

class _CoachDashboardScreenState extends ConsumerState<CoachDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(coachClientsProvider);
    ref.invalidate(coachRoutinesProvider);
    ref.invalidate(availableClientsProvider);
    ref.invalidate(availableRoutinesProvider);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  Future<void> _openAssignRoutineSheet() async {
    final assigned = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AssignRoutineBottomSheet(),
    );
    if (assigned == true) {
      _showSnack('Rutina asignada correctamente');
      _refreshAll();
    }
  }

  Future<void> _openLinkClientSheet() async {
    ref.invalidate(coachAvailableClientsProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LinkClientBottomSheet(
        onLinked: () {
          _showSnack('Alumno vinculado correctamente');
          _refreshAll();
        },
        onError: (msg) => _showSnack(msg, isError: true),
      ),
    );
  }

  Future<void> _openCreateRoutineDialog() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const _CreateRoutineDialog(),
    );
    if (created == true) {
      _showSnack('Rutina creada exitosamente');
      _refreshAll();
    }
  }

  Future<void> _sendRecommendation(ClientSummary client) async {
    final controller = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Recomendación para ${client.fullName}'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Escribe una recomendación personalizada...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );

    final text = controller.text.trim();
    controller.dispose();
    if (sent != true || text.isEmpty) return;

    try {
      await ref.read(coachRepositoryProvider).sendRecommendation(
            clientId: client.id,
            message: text,
          );
      _showSnack('Recomendación enviada');
    } catch (e) {
      _showSnack(e.toString().replaceFirst(_kExceptionPrefix, ''), isError: true);
    }
  }

  Future<void> _unlinkClient(ClientSummary client) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desvincular alumno'),
        content: Text('¿Deseas desvincular a ${client.fullName} de tu lista?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Desvincular'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(coachRepositoryProvider).unlinkClient(client.id);
      _showSnack('Alumno desvinculado');
      _refreshAll();
    } catch (e) {
      _showSnack(e.toString().replaceFirst(_kExceptionPrefix, ''), isError: true);
    }
  }

  Future<void> _deleteRoutine(RoutineSummary routine) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar rutina'),
        content: Text('¿Seguro que deseas eliminar la rutina «${routine.title}»?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(coachRepositoryProvider).deleteRoutine(routine.id);
      _showSnack('Rutina eliminada');
      _refreshAll();
    } catch (e) {
      _showSnack(e.toString().replaceFirst(_kExceptionPrefix, ''), isError: true);
    }
  }

  void _openClientProgress(ClientSummary client) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ClientProgressSheet(client: client),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clientsAsync = ref.watch(coachClientsProvider);
    final routinesAsync = ref.watch(coachRoutinesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Portal del Entrenador',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Asignar rutina',
            icon: const Icon(Icons.assignment_turned_in_outlined),
            onPressed: _openAssignRoutineSheet,
          ),
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people_outline), text: 'Clientes'),
            Tab(icon: Icon(Icons.fitness_center_outlined), text: 'Rutinas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ClientsTab(
            clientsAsync: clientsAsync,
            onRefresh: _refreshAll,
            onLinkClient: _openLinkClientSheet,
            onViewProgress: _openClientProgress,
            onRecommend: _sendRecommendation,
            onUnlink: _unlinkClient,
          ),
          _RoutinesTab(
            routinesAsync: routinesAsync,
            onRefresh: _refreshAll,
            onCreateRoutine: _openCreateRoutineDialog,
            onAssignRoutine: _openAssignRoutineSheet,
            onDeleteRoutine: _deleteRoutine,
          ),
        ],
      ),
    );
  }
}

class _ClientsTab extends StatelessWidget {
  final AsyncValue<List<ClientSummary>> clientsAsync;
  final VoidCallback onRefresh;
  final VoidCallback onLinkClient;
  final ValueChanged<ClientSummary> onViewProgress;
  final ValueChanged<ClientSummary> onRecommend;
  final ValueChanged<ClientSummary> onUnlink;

  const _ClientsTab({
    required this.clientsAsync,
    required this.onRefresh,
    required this.onLinkClient,
    required this.onViewProgress,
    required this.onRecommend,
    required this.onUnlink,
  });

  @override
  Widget build(BuildContext context) {
    return clientsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => _ErrorState(
        message: err.toString().replaceFirst(_kExceptionPrefix, ''),
        onRetry: onRefresh,
      ),
      data: (clients) => RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Alumnos asignados (${clients.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                FilledButton.icon(
                  onPressed: onLinkClient,
                  icon: const Icon(Icons.person_add_alt_1, size: 18),
                  label: const Text('Vincular'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (clients.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text('Aún no tienes alumnos asignados.'),
                ),
              )
            else
              ...clients.map(
                (client) => _ClientCard(
                  client: client,
                  onViewProgress: () => onViewProgress(client),
                  onRecommend: () => onRecommend(client),
                  onUnlink: () => onUnlink(client),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  final ClientSummary client;
  final VoidCallback onViewProgress;
  final VoidCallback onRecommend;
  final VoidCallback onUnlink;

  const _ClientCard({
    required this.client,
    required this.onViewProgress,
    required this.onRecommend,
    required this.onUnlink,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: cs.primary.withValues(alpha: 0.15),
                  backgroundImage: client.avatarUrl != null && client.avatarUrl!.isNotEmpty
                      ? NetworkImage(client.avatarUrl!)
                      : null,
                  child: client.avatarUrl == null || client.avatarUrl!.isEmpty
                      ? Icon(Icons.person_outline, color: cs.primary)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client.fullName.isNotEmpty ? client.fullName : 'Alumno',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      Text(
                        client.email,
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Desvincular alumno',
                  icon: const Icon(Icons.link_off_rounded, color: Colors.redAccent),
                  onPressed: onUnlink,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniStatChip(icon: Icons.stars_rounded, label: '${client.totalPoints} pts'),
                _MiniStatChip(icon: Icons.local_fire_department_rounded, label: 'Racha ${client.currentStreak}d'),
                _MiniStatChip(icon: Icons.check_circle_outline, label: '${client.compliancePercent}% cumpl.'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onViewProgress,
                    icon: const Icon(Icons.insights_outlined, size: 18),
                    label: const Text('Progreso'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onRecommend,
                    icon: const Icon(Icons.send_outlined, size: 18),
                    label: const Text('Recomendar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutinesTab extends StatelessWidget {
  final AsyncValue<List<RoutineSummary>> routinesAsync;
  final VoidCallback onRefresh;
  final VoidCallback onCreateRoutine;
  final VoidCallback onAssignRoutine;
  final ValueChanged<RoutineSummary> onDeleteRoutine;

  const _RoutinesTab({
    required this.routinesAsync,
    required this.onRefresh,
    required this.onCreateRoutine,
    required this.onAssignRoutine,
    required this.onDeleteRoutine,
  });

  @override
  Widget build(BuildContext context) {
    return routinesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => _ErrorState(
        message: err.toString().replaceFirst(_kExceptionPrefix, ''),
        onRetry: onRefresh,
      ),
      data: (routines) => RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Plantillas (${routines.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                FilledButton.icon(
                  onPressed: onCreateRoutine,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Nueva rutina'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (routines.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text('Aún no has creado plantillas de rutinas.'),
                ),
              )
            else
              ...routines.map(
                (routine) => Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                routine.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Eliminar rutina',
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => onDeleteRoutine(routine),
                            ),
                          ],
                        ),
                        if (routine.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            routine.description,
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MiniStatChip(icon: Icons.bar_chart_rounded, label: routine.nivel),
                            _MiniStatChip(icon: Icons.timer_outlined, label: '${routine.duracion} días'),
                            _MiniStatChip(icon: Icons.checklist_rounded, label: '${routine.totalExercises} hábitos'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: onAssignRoutine,
                            icon: const Icon(Icons.assignment_ind_outlined, size: 18),
                            label: const Text('Asignar a cliente'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LinkClientBottomSheet extends ConsumerWidget {
  final VoidCallback onLinked;
  final ValueChanged<String> onError;

  const _LinkClientBottomSheet({
    required this.onLinked,
    required this.onError,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availableAsync = ref.watch(coachAvailableClientsProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vincular alumno disponible',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: availableAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (users) {
                  if (users.isEmpty) {
                    return const Center(
                      child: Text('No hay alumnos disponibles para vincular.'),
                    );
                  }
                  return ListView.separated(
                    itemCount: users.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (ctx, index) {
                      final user = users[index];
                      return ListTile(
                        title: Text(user.fullName.isNotEmpty ? user.fullName : 'Usuario'),
                        subtitle: Text(user.email),
                        trailing: FilledButton(
                          onPressed: () async {
                            try {
                              await ref.read(coachRepositoryProvider).linkClient(user.id);
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              onLinked();
                            } catch (e) {
                              onError(e.toString().replaceFirst(_kExceptionPrefix, ''));
                            }
                          },
                          child: const Text('Vincular'),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClientProgressSheet extends ConsumerWidget {
  final ClientSummary client;

  const _ClientProgressSheet({required this.client});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(coachClientProgressProvider(client.id));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progreso de ${client.fullName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            progressAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => Text('Error cargando progreso: $e'),
              data: (data) {
                final compliance = data['cumplimiento_global'] ?? client.compliancePercent;
                final streak = data['racha_actual'] ?? data['currentStreak'] ?? client.currentStreak;
                final maxStreak = data['racha_maxima'] ?? data['longestStreak'] ?? 0;
                final points = data['puntos_totales'] ?? data['puntostotales'] ?? client.totalPoints;
                final activeHabits = (data['activeHabits'] ?? data['habits']) as List? ?? const [];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MiniStatChip(icon: Icons.check_circle_outline, label: '$compliance% cumplimiento'),
                        _MiniStatChip(icon: Icons.local_fire_department_rounded, label: 'Racha: $streak d'),
                        _MiniStatChip(icon: Icons.emoji_events_outlined, label: 'Máx: $maxStreak d'),
                        _MiniStatChip(icon: Icons.stars_rounded, label: '$points pts'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Hábitos activos (${activeHabits.length})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    if (activeHabits.isEmpty)
                      const Text('Sin hábitos activos registrados.')
                    else
                      ...activeHabits.take(6).map((h) {
                        final map = h is Map ? h : <String, dynamic>{};
                        final completed = map['completadoHoy'] == true;
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            completed ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: completed ? Colors.green : Colors.grey,
                          ),
                          title: Text((map['nombre'] ?? 'Hábito').toString()),
                        );
                      }),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateRoutineDialog extends ConsumerStatefulWidget {
  const _CreateRoutineDialog();

  @override
  ConsumerState<_CreateRoutineDialog> createState() => _CreateRoutineDialogState();
}

class _CreateRoutineDialogState extends ConsumerState<_CreateRoutineDialog> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _habitsCtrl = TextEditingController();
  String _nivel = 'Intermedio';
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _habitsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      final habits = _habitsCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      await ref.read(coachRepositoryProvider).createRoutine(
            name: _nameCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            nivel: _nivel,
            habitNames: habits,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst(_kExceptionPrefix, ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Crear nueva rutina'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre de la rutina',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _nivel,
              decoration: const InputDecoration(
                labelText: 'Nivel',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Principiante', child: Text('Principiante')),
                DropdownMenuItem(value: 'Intermedio', child: Text('Intermedio')),
                DropdownMenuItem(value: 'Avanzado', child: Text('Avanzado')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _nivel = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _habitsCtrl,
              decoration: const InputDecoration(
                labelText: 'Hábitos (separados por coma)',
                hintText: 'Ej: Beber 2L agua, Caminar 30 min',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Crear'),
        ),
      ],
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniStatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: cs.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
