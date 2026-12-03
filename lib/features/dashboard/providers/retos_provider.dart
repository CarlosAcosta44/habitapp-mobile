import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/providers/profile_provider.dart';

bool isUserEnrolledInReto(dynamic reto, String? currentUserId) {
  if (reto is! Map) return false;
  if (reto['isJoined'] == true ||
      reto['is_joined'] == true ||
      reto['joined'] == true ||
      reto['inscrito'] == true) {
    return true;
  }
  final participants = reto['usuarios_participando'];
  if (participants is List &&
      currentUserId != null &&
      currentUserId.isNotEmpty) {
    return participants.any((id) => id.toString() == currentUserId);
  }
  return false;
}

final retosProvider = FutureProvider<List<dynamic>>((ref) async {
  final isAuthenticated = ref.watch(authProvider).value ?? false;
  if (!isAuthenticated) return [];

  final profile = ref.watch(profileProvider).value;
  final currentUserId = profile?.idusuario;
  final dio = ref.watch(dioClientProvider);

  try {
    final response = await dio.get('/users/community/retos');
    final allRetos = response.data is List ? response.data as List<dynamic> : <dynamic>[];
    return allRetos
        .where((reto) => isUserEnrolledInReto(reto, currentUserId))
        .toList();
  } catch (e) {
    debugPrint('Error fetching retos: $e');
    return [];
  }
});
