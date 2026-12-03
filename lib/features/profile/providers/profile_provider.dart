import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../data/models/user_profile.dart';
import '../data/models/user_stats.dart';
import '../data/profile_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/providers/auth_provider.dart';

part 'profile_provider.g.dart';

@riverpod
Future<UserStats> profileStats(Ref ref) async {
  final isAuthenticated = ref.watch(authProvider).value ?? false;
  if (!isAuthenticated) {
    return UserStats(
      activeHabitsCount: 0,
      tasaExito: 0,
      diasTotales: 0,
      rachaActual: 0,
    );
  }
  ref.watch(profileProvider);
  return ref.watch(profileRepositoryProvider).getUserStats();
}

@Riverpod(keepAlive: true)
class ProfileNotifier extends _$ProfileNotifier {
  @override
  FutureOr<UserProfile?> build() async {
    final isAuthenticated = ref.watch(authProvider).value ?? false;
    if (!isAuthenticated) return null;
    return _fetchProfile();
  }

  Future<UserProfile?> _fetchProfile() async {
    try {
      final repository = ref.read(profileRepositoryProvider);
      return await repository.getProfile();
    } catch (e) {
      // Si falla al obtener el perfil, devolvemos null
      return null;
    }
  }

  Future<void> refreshProfile() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchProfile());
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(profileRepositoryProvider);
      final updatedProfile = await repository.updateProfile(data);
      state = AsyncValue.data(updatedProfile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updatePassword(String currentPassword, String newPassword) async {
    final currentProfile = state.value;
    if (currentProfile == null || currentProfile.correo == null) {
      throw Exception('Perfil no encontrado o sin correo');
    }

    try {
      final authRepo = ref.read(authRepositoryProvider);
      
      // 1. Validate current password by attempting to login
      try {
        await authRepo.login(currentProfile.correo!, currentPassword);
      } catch (e) {
        throw Exception('La contraseña actual es incorrecta');
      }

      // 2. Update to new password
      await authRepo.updatePassword(newPassword);
    } catch (e) {
      rethrow;
    }
  }
  
  Future<void> uploadAvatar(String filePath) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(profileRepositoryProvider);
      await repository.uploadAvatar(filePath);
      await refreshProfile();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  void clearProfile() {
    state = const AsyncValue.data(null);
  }
}
