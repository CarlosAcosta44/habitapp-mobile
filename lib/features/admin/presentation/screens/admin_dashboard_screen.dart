import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/admin_user_model.dart';
import '../../data/repositories/admin_repository.dart';
import '../../providers/admin_provider.dart';

const _kExceptionPrefix = 'Exception: ';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(adminUsersProvider);
    ref.invalidate(adminForumsProvider);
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

  Future<void> _changeRole(AdminUser user, String newRole) async {
    try {
      await ref.read(adminRepositoryProvider).updateUserRole(user.id, newRole);
      _showSnack('Rol de ${user.fullName} actualizado a $newRole');
      _refreshAll();
    } catch (e) {
      _showSnack(e.toString().replaceFirst(_kExceptionPrefix, ''), isError: true);
    }
  }

  Future<void> _toggleStatus(AdminUser user) async {
    final nextStatus = user.isSuspended ? 'Activo' : 'Suspendido';
    try {
      await ref.read(adminRepositoryProvider).updateUserStatus(user.id, nextStatus);
      _showSnack('Estado de ${user.fullName} cambiado a $nextStatus');
      _refreshAll();
    } catch (e) {
      _showSnack(e.toString().replaceFirst(_kExceptionPrefix, ''), isError: true);
    }
  }

  Future<void> _deleteForum(String forumId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Moderar y eliminar foro'),
        content: Text('¿Seguro que deseas eliminar «$title» y sus comentarios?'),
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
      await ref.read(adminRepositoryProvider).deleteForum(forumId);
      _showSnack('Foro eliminado correctamente');
      _refreshAll();
    } catch (e) {
      _showSnack(e.toString().replaceFirst(_kExceptionPrefix, ''), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final forumsAsync = ref.watch(adminForumsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Panel de Administración',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Resumen'),
            Tab(icon: Icon(Icons.manage_accounts_outlined), text: 'Usuarios'),
            Tab(icon: Icon(Icons.shield_outlined), text: 'Moderación'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _OverviewTab(
            usersAsync: usersAsync,
            forumsAsync: forumsAsync,
            onRefresh: _refreshAll,
          ),
          _UsersTab(
            usersAsync: usersAsync,
            searchQuery: _searchQuery,
            onSearchChanged: (value) => setState(() => _searchQuery = value),
            onRefresh: _refreshAll,
            onChangeRole: _changeRole,
            onToggleStatus: _toggleStatus,
          ),
          _ModerationTab(
            forumsAsync: forumsAsync,
            onRefresh: _refreshAll,
            onDeleteForum: _deleteForum,
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final AsyncValue<PaginatedAdminUsers> usersAsync;
  final AsyncValue<List<dynamic>> forumsAsync;
  final VoidCallback onRefresh;

  const _OverviewTab({
    required this.usersAsync,
    required this.forumsAsync,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return usersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => _AdminErrorState(
        message: err.toString().replaceFirst(_kExceptionPrefix, ''),
        onRetry: onRefresh,
      ),
      data: (paginated) {
        final users = paginated.users;
        final totalCoaches = users.where((u) => u.isCoach).length;
        final suspended = users.where((u) => u.isSuspended).length;
        final active = users.length - suspended;
        final forumsCount = forumsAsync.value?.length ?? 0;

        return RefreshIndicator(
          onRefresh: () async => onRefresh(),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Indicadores operativos',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _KpiCard(
                    title: 'Usuarios',
                    value: '${paginated.total}',
                    icon: Icons.people_outline,
                    color: Colors.indigo,
                  ),
                  _KpiCard(
                    title: 'Entrenadores',
                    value: '$totalCoaches',
                    icon: Icons.fitness_center_outlined,
                    color: Colors.teal,
                  ),
                  _KpiCard(
                    title: 'Activos / Susp.',
                    value: '$active / $suspended',
                    icon: Icons.verified_user_outlined,
                    color: Colors.green,
                  ),
                  _KpiCard(
                    title: 'Foros activos',
                    value: '$forumsCount',
                    icon: Icons.forum_outlined,
                    color: Colors.orange,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Usuarios recientes',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ...users.take(5).map(
                    (u) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : 'U',
                          ),
                        ),
                        title: Text(
                          u.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('${u.role} • ${u.status}'),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _UsersTab extends StatelessWidget {
  final AsyncValue<PaginatedAdminUsers> usersAsync;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;
  final Future<void> Function(AdminUser user, String role) onChangeRole;
  final Future<void> Function(AdminUser user) onToggleStatus;

  const _UsersTab({
    required this.usersAsync,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onRefresh,
    required this.onChangeRole,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    return usersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => _AdminErrorState(
        message: err.toString().replaceFirst(_kExceptionPrefix, ''),
        onRetry: onRefresh,
      ),
      data: (paginated) {
        final query = searchQuery.trim().toLowerCase();
        final filtered = paginated.users.where((u) {
          if (query.isEmpty) return true;
          return u.fullName.toLowerCase().contains(query) ||
              u.email.toLowerCase().contains(query) ||
              u.role.toLowerCase().contains(query);
        }).toList();

        return RefreshIndicator(
          onRefresh: () async => onRefresh(),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextField(
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, correo o rol...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: Text('No se encontraron usuarios.')),
                )
              else
                ...filtered.map(
                  (user) => _AdminUserCard(
                    user: user,
                    onChangeRole: (role) => onChangeRole(user, role),
                    onToggleStatus: () => onToggleStatus(user),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AdminUserCard extends StatelessWidget {
  final AdminUser user;
  final ValueChanged<String> onChangeRole;
  final VoidCallback onToggleStatus;

  const _AdminUserCard({
    required this.user,
    required this.onChangeRole,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final statusColor = user.isSuspended ? Colors.redAccent : Colors.green;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      Text(
                        user.email,
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    user.status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PopupMenuButton<String>(
                    onSelected: onChangeRole,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'Usuario', child: Text('Usuario')),
                      PopupMenuItem(value: 'Entrenador', child: Text('Entrenador')),
                      PopupMenuItem(value: 'Administrador', child: Text('Administrador')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: cs.outlineVariant),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Rol: ${user.role}', style: const TextStyle(fontSize: 13)),
                          const Icon(Icons.arrow_drop_down, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: onToggleStatus,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: user.isSuspended ? Colors.green : Colors.redAccent,
                  ),
                  child: Text(user.isSuspended ? 'Activar' : 'Suspender'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ModerationTab extends StatelessWidget {
  final AsyncValue<List<dynamic>> forumsAsync;
  final VoidCallback onRefresh;
  final Future<void> Function(String forumId, String title) onDeleteForum;

  const _ModerationTab({
    required this.forumsAsync,
    required this.onRefresh,
    required this.onDeleteForum,
  });

  @override
  Widget build(BuildContext context) {
    return forumsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => _AdminErrorState(
        message: err.toString().replaceFirst(_kExceptionPrefix, ''),
        onRetry: onRefresh,
      ),
      data: (forums) => RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: forums.isEmpty
            ? ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Center(child: Text('No hay foros para moderar.')),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: forums.length,
                itemBuilder: (ctx, index) {
                  final forum = forums[index] is Map
                      ? forums[index] as Map
                      : <dynamic, dynamic>{};
                  final id = (forum['idforo'] ?? forum['id'] ?? '').toString();
                  final title = (forum['titulo'] ?? 'Foro sin título').toString();
                  final description = (forum['descripcion'] ?? '').toString();
                  final category = (forum['categoria'] ?? 'General').toString();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      title: Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (description.isNotEmpty)
                            Text(
                              description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const SizedBox(height: 4),
                          Text(
                            'Categoría: $category',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        tooltip: 'Eliminar foro',
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        onPressed: id.isEmpty ? null : () => onDeleteForum(id, title),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _AdminErrorState({required this.message, required this.onRetry});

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
