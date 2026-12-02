import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../community/data/repositories/community_repository.dart';
import '../data/models/admin_user_model.dart';
import '../data/repositories/admin_repository.dart';

final adminUsersProvider =
    FutureProvider.autoDispose<PaginatedAdminUsers>((ref) {
  return ref.watch(adminRepositoryProvider).getUsers();
});

final adminForumsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) {
  return ref.watch(communityRepositoryProvider).getForums();
});

