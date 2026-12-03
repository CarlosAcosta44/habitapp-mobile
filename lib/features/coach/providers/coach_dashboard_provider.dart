import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/models/client_summary_model.dart';
import '../data/models/my_trainer_model.dart';
import '../data/models/routine_summary_model.dart';
import '../data/repositories/coach_repository.dart';

final myTrainersProvider = FutureProvider.autoDispose<List<MyTrainerInfo>>((ref) async {
  final isAuthenticated = ref.watch(authProvider).value ?? false;
  if (!isAuthenticated) return [];
  return ref.watch(coachRepositoryProvider).getMyTrainers();
});

final coachClientsProvider = FutureProvider.autoDispose<List<ClientSummary>>((ref) {
  return ref.watch(coachRepositoryProvider).getClients();
});

final coachRoutinesProvider = FutureProvider.autoDispose<List<RoutineSummary>>((ref) {
  return ref.watch(coachRepositoryProvider).getRoutines();
});

final coachAvailableClientsProvider =
    FutureProvider.autoDispose<List<ClientSummary>>((ref) {
  return ref.watch(coachRepositoryProvider).getAvailableClients();
});

final coachClientProgressProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, clientId) {
  return ref.watch(coachRepositoryProvider).getClientProgress(clientId);
});

