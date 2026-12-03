import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/role_utils.dart';
import '../../../coach/data/models/my_trainer_model.dart';
import '../../../coach/data/repositories/coach_repository.dart';
import '../../../coach/providers/coach_dashboard_provider.dart';
import '../widgets/legal_document_sheet.dart';

import '../../../auth/providers/auth_provider.dart';
import '../../../profile/providers/profile_provider.dart';
import '../../../../core/theme/theme_provider.dart';


import '../../../notifications/providers/notification_provider.dart';
import 'package:audioplayers/audioplayers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // Estados locales (Mockup) para los selectores
  bool _notificationsEnabled = true;
  int _selectedSound = 0; // 0 = Activado, 1 = Desactivado
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _showNotAvailableSnackBar() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Función no disponible en este momento'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _playSound(int index) async {
    setState(() => _selectedSound = index);
    if (index == 0) {
      try {
        await _audioPlayer.play(AssetSource('sounds/sound.mp3'));
      } catch (e) {
        // Ignorar si el archivo no existe aún
      }
    } else {
      await _audioPlayer.stop();
    }
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar Sesión', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('¿Estás seguro de que deseas salir de tu cuenta?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancelar', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(authProvider.notifier).logout();
            },
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.secondary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final userStatsAsync = ref.watch(profileStatsProvider);
    final themeMode = ref.watch(themeProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        title: Row(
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
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(width: 4),
            Text(
              'Ajustes',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.normal, fontSize: 16),
            ),
          ],
        ),
        actions: const [],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileCard(profileState, userStatsAsync),
            if (canAccessCoachPortal(profileState.value?.nombrerol) ||
                canAccessAdminPanel(profileState.value?.nombrerol)) ...[
              const SizedBox(height: 24),
              _buildSectionHeader('PANELES DE GESTIÓN', Icons.workspace_premium_outlined),
              _buildRolePanelsCard(profileState.value?.nombrerol),
            ],
            const SizedBox(height: 24),
            _buildSectionHeader('PREFERENCIAS DE LA APP', Icons.tune),
            _buildThemeCard(themeMode),
            const SizedBox(height: 12),
            _buildToggleCard(
              'Activar notificaciones',
              'Recibir avisos y recordatorios de\nhábitos',
              Icons.notifications_active_outlined,
              _notificationsEnabled,
              (v) async {
                setState(() => _notificationsEnabled = v);
                if (!v) {
                  await ref
                      .read(notificationRepositoryProvider)
                      .cancelAllPendingNotifications();
                }
              },
            ),
            const SizedBox(height: 12),
            _buildSoundCard(),
            const SizedBox(height: 24),
            _buildSectionHeader('BIENESTAR Y PRIVACIDAD', Icons.shield_outlined),
            _buildPrivacyContainer(),
            const SizedBox(height: 24),
            _buildSectionHeader('CUENTAS VINCULADAS', Icons.link),
            _buildLinkedAccountsCard(),
            const SizedBox(height: 24),
            _buildSectionHeader('ACOMPAÑAMIENTO PROFESIONAL', Icons.psychology_outlined),
            _buildCoachCard(ref.watch(myTrainersProvider)),
            const SizedBox(height: 12),
            _buildLegalCard(),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context, ref),
                icon: Icon(Icons.logout, color: Theme.of(context).colorScheme.secondary),
                label: Text('Cerrar sesión', style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Theme.of(context).colorScheme.secondary),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'HabitApp versión 2.4.1 (Build 418)\n© 2026 HabitApp Inc. Hecho con serenidad.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10),
              ),
            ),
            const SizedBox(height: 48), // Padding bottom for the BottomAppBar
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(AsyncValue profileState, AsyncValue userStatsAsync) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    backgroundImage: (profileState.value?.fotoperfil != null) ? NetworkImage(profileState.value!.fotoperfil!) : null,
                    child: (profileState.value?.fotoperfil == null) ? Icon(Icons.person, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 28) : null,
                  ),
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F8A5D),
                      shape: BoxShape.circle,
                      border: Border.all(color: Theme.of(context).colorScheme.surface, width: 2),
                    ),
                  )
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (profileState.value != null) ? '${profileState.value!.nombre} ${profileState.value!.apellido}' : 'Cargando...',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Theme.of(context).colorScheme.onSurface),
                    ),
                    Row(
                      children: [
                        Container(width: 6, height: 6, decoration: BoxDecoration(color: Theme.of(context).colorScheme.secondary, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text(profileState.value?.nombrerol ?? 'Nivel 4 - Serenidad', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_fire_department, color: Theme.of(context).colorScheme.primary, size: 14),
                    const SizedBox(width: 4),
                    Text('${userStatsAsync.value?.rachaActual ?? 0} días', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => context.push('/profile'),
                  icon: Icon(Icons.visibility_outlined, size: 16, color: Theme.of(context).colorScheme.onSurface),
                  label: Text('Ver perfil', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconButton(
                  onPressed: () {},
                  icon: Icon(Icons.share_outlined, color: Theme.of(context).colorScheme.onSurface, size: 20),
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData trailingIcon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1),
          ),
          Icon(trailingIcon, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 18),
        ],
      ),
    );
  }

  int _themeModeToIndex(ThemeMode mode) {
    if (mode == ThemeMode.dark) return 0;
    if (mode == ThemeMode.light) return 1;
    return 2;
  }

  Widget _buildThemeCard(ThemeMode currentThemeMode) {
    final selectedIndex = _themeModeToIndex(currentThemeMode);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                child: Icon(Icons.light_mode_outlined, color: Theme.of(context).colorScheme.secondary, size: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tema y Apariencia', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    Text('Personaliza el contraste visual', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                _buildSegmentButton('Oscuro', Icons.dark_mode_outlined, 0, selectedIndex, (i) => ref.read(themeProvider.notifier).updateTheme(ThemeMode.dark)),
                _buildSegmentButton('Claro', Icons.light_mode, 1, selectedIndex, (i) => ref.read(themeProvider.notifier).updateTheme(ThemeMode.light)),
                _buildSegmentButton('Auto', Icons.settings_suggest_outlined, 2, selectedIndex, (i) => ref.read(themeProvider.notifier).updateTheme(ThemeMode.system)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSegmentButton(String text, IconData icon, int index, int selectedIndex, Function(int) onTap) {
    final isSelected = index == selectedIndex;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isSelected ? [BoxShadow(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2))] : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: isSelected ? Theme.of(context).colorScheme.surface : Theme.of(context).colorScheme.onSurface),
              const SizedBox(width: 6),
              Text(text, style: TextStyle(color: isSelected ? Theme.of(context).colorScheme.surface : Theme.of(context).colorScheme.onSurface, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleCard(String title, String subtitle, IconData icon, bool value, Function(bool) onChanged) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFE8F5E9),
            child: Icon(icon, color: const Color(0xFF0F8A5D), size: 18),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Theme.of(context).colorScheme.surface,
            activeTrackColor: Theme.of(context).colorScheme.primary,
            inactiveTrackColor: Theme.of(context).colorScheme.outlineVariant,
            inactiveThumbColor: Theme.of(context).colorScheme.surface,
          )
        ],
      ),
    );
  }

  Widget _buildSoundCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.orange.withValues(alpha: 0.1),
                child: const Icon(Icons.hearing_outlined, color: Colors.orange, size: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sonidos de Bienestar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    Text('Tono de confirmación al completar hábitos', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildSoundButton('Activado', Icons.notifications_active_outlined, 0),
              const SizedBox(width: 16),
              _buildSoundButton('Desactivado', Icons.volume_off_outlined, 1),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildSoundButton(String text, IconData icon, int index) {
    final isSelected = _selectedSound == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _playSound(index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant, width: 1.5),
            boxShadow: isSelected ? [BoxShadow(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2))] : [],
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: isSelected ? Theme.of(context).colorScheme.surface : Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 6),
              Text(
                text,
                style: TextStyle(
                  color: isSelected ? Theme.of(context).colorScheme.surface : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrivacyContainer() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          _buildPrivacyTile(
            'Apple Health / Google Fit',
            'Conectado - Pasos y sueño',
            Icons.favorite_border,
            Theme.of(context).colorScheme.primary,
            false, // Forced to false
            (v) => _showNotAvailableSnackBar(),
            subtitleDotColor: Theme.of(context).colorScheme.primary,
          ),
          Divider(height: 1, indent: 24, endIndent: 24, color: Theme.of(context).colorScheme.outlineVariant),
          _buildPrivacyTile(
            'Modo Privado en Comunidad',
            'Compartir hábitos de forma anónima',
            Icons.visibility_off_outlined,
            Theme.of(context).colorScheme.primary,
            false, // Forced to false
            (v) => _showNotAvailableSnackBar(),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyTile(String title, String subtitle, IconData icon, Color iconColor, bool value, Function(bool) onChanged, {Color? subtitleDotColor}) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: iconColor.withValues(alpha: 0.1),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Theme.of(context).colorScheme.onSurface)),
                Row(
                  children: [
                    if (subtitleDotColor != null) ...[
                      Container(width: 4, height: 4, decoration: BoxDecoration(color: subtitleDotColor, shape: BoxShape.circle)),
                      const SizedBox(width: 4),
                    ],
                    Expanded(child: Text(subtitle, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))),
                  ],
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Theme.of(context).colorScheme.surface,
            activeTrackColor: Theme.of(context).colorScheme.primary,
            inactiveTrackColor: Theme.of(context).colorScheme.outlineVariant,
            inactiveThumbColor: Theme.of(context).colorScheme.surface,
          )
        ],
      ),
    );
  }

  Future<void> _confirmUnlinkTrainer(MyTrainerInfo trainer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desvincular entrenador'),
        content: Text('¿Deseas desvincularte de ${trainer.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Desvincular'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(coachRepositoryProvider).unlinkMyTrainer(trainer.idEntrenador);
      ref.invalidate(myTrainersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Entrenador desvinculado correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildCoachCard(AsyncValue<List<MyTrainerInfo>> trainersAsync) {
    final cs = Theme.of(context).colorScheme;
    return trainersAsync.when(
      loading: () => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => _buildNoTrainerCard(cs),
      data: (trainers) {
        if (trainers.isEmpty) {
          return _buildNoTrainerCard(cs);
        }
        return Column(
          children: trainers.map((tr) => _buildLinkedTrainerCard(tr, cs)).toList(),
        );
      },
    );
  }

  Widget _buildNoTrainerCard(ColorScheme cs) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.surfaceContainerHighest),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.groups_outlined, color: cs.primary, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            'No tienes un entrenador vinculado actualmente',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Conéctate con un especialista certificado en la comunidad para recibir rutinas de hábitos personalizadas y seguimiento diario.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.go('/community'),
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: const Text('Explorar Entrenadores en Comunidad'),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedTrainerCard(MyTrainerInfo trainer, ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.surfaceContainerHighest),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Supervisión Activa',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (trainer.fechaInicio != null && trainer.fechaInicio!.isNotEmpty)
                Text(
                  'Desde ${trainer.fechaInicio}',
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: cs.primary.withValues(alpha: 0.15),
                backgroundImage: trainer.avatarUrl != null && trainer.avatarUrl!.isNotEmpty
                    ? NetworkImage(trainer.avatarUrl!)
                    : null,
                child: trainer.avatarUrl == null || trainer.avatarUrl!.isEmpty
                    ? Icon(Icons.person_outline, color: cs.primary)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trainer.fullName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: cs.onSurface,
                      ),
                    ),
                    Text(
                      trainer.especialidad,
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Desvincular entrenador',
                icon: const Icon(Icons.link_off_rounded, color: Colors.redAccent),
                onPressed: () => _confirmUnlinkTrainer(trainer),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegalCard() {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.privacy_tip_outlined, color: cs.primary, size: 20),
            ),
            title: Text(
              'Política de Privacidad',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: cs.onSurface),
            ),
            subtitle: Text(
              'Cómo protegemos y tratamos tus datos',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
            trailing: Icon(Icons.chevron_right, color: cs.onSurfaceVariant, size: 20),
            onTap: () => showLegalDocumentSheet(context, LegalDocumentType.privacy),
          ),
          const Divider(height: 1, indent: 20, endIndent: 20),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.gavel_outlined, color: cs.secondary, size: 20),
            ),
            title: Text(
              'Condiciones del Servicio',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: cs.onSurface),
            ),
            subtitle: Text(
              'Términos de uso y convivencia en HabitApp',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
            trailing: Icon(Icons.chevron_right, color: cs.onSurfaceVariant, size: 20),
            onTap: () => showLegalDocumentSheet(context, LegalDocumentType.terms),
          ),
        ],
      ),
    );
  }

  Widget _buildRolePanelsCard(String? roleName) {
    final showCoach = canAccessCoachPortal(roleName);
    final showAdmin = canAccessAdminPanel(roleName);
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          if (showCoach)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              leading: Icon(Icons.fitness_center_rounded, color: cs.primary),
              title: const Text(
                'Portal del Entrenador',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              subtitle: Text(
                'Gestiona alumnos, rutinas y recomendaciones',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
              trailing: Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
              onTap: () => context.push('/coach'),
            ),
          if (showCoach && showAdmin)
            const Divider(height: 1, indent: 20, endIndent: 20),
          if (showAdmin)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              leading: Icon(Icons.admin_panel_settings_outlined, color: cs.secondary),
              title: const Text(
                'Panel de Administración',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              subtitle: Text(
                'Gestión de usuarios, roles y moderación comunitaria',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
              trailing: Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
              onTap: () => context.push('/admin'),
            ),
        ],
      ),
    );
  }

  Widget _buildLinkedAccountsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            leading: Image.asset('assets/images/google_logo.png', width: 24, height: 24, errorBuilder: (c,e,s) => const Icon(Icons.g_mobiledata, size: 32)),
            title: const Text('Google', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            subtitle: Text('Vincular cuenta', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13)),
            trailing: TextButton(
              onPressed: () async {
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                try {
                  await ref.read(authProvider.notifier).linkWithGoogle();
                  scaffoldMessenger.showSnackBar(const SnackBar(content: Text('Cuenta de Google vinculada'), backgroundColor: Colors.green));
                } catch(e) {
                  scaffoldMessenger.showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
                }
              },
              child: const Text('Vincular'),
            ),
          ),
        ],
      ),
    );
  }
}
