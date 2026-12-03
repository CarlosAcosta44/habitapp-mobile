import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../models/admin_user_model.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(dioClientProvider));
});

class AdminRepository {
  final Dio _dio;

  AdminRepository(this._dio);

  String _extractError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['message'] != null) {
      return data['message'].toString();
    }
    return fallback;
  }

  Future<PaginatedAdminUsers> getUsers({int page = 1, int limit = 100}) async {
    try {
      final response = await _dio.get(
        '/admin/users',
        queryParameters: {'page': page, 'limit': limit},
      );
      final data = response.data;
      if (data is List) {
        final users = data
            .whereType<Map<String, dynamic>>()
            .map(AdminUser.fromJson)
            .toList();
        return PaginatedAdminUsers(users: users, total: users.length);
      }
      if (data is Map<String, dynamic>) {
        final rawList = data['data'] is List ? data['data'] as List : const [];
        final users = rawList
            .whereType<Map<String, dynamic>>()
            .map(AdminUser.fromJson)
            .toList();
        final meta = data['meta'];
        final total = meta is Map && meta['total'] is int
            ? meta['total'] as int
            : users.length;
        return PaginatedAdminUsers(users: users, total: total);
      }
      return const PaginatedAdminUsers(users: [], total: 0);
    } on DioException catch (e) {
      throw Exception(_extractError(e, 'Error al cargar usuarios'));
    }
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    try {
      await _dio.patch(
        '/admin/users/$userId/role',
        data: {'nombrerol': newRole, 'role': newRole},
      );
    } on DioException catch (e) {
      throw Exception(_extractError(e, 'Error al actualizar el rol del usuario'));
    }
  }

  Future<void> updateUserStatus(String userId, String newStatus) async {
    try {
      await _dio.patch(
        '/admin/users/$userId/status',
        data: {'estado': newStatus},
      );
    } on DioException catch (e) {
      throw Exception(_extractError(e, 'Error al actualizar el estado del usuario'));
    }
  }

  Future<void> deleteForum(String forumId) async {
    try {
      await _dio.delete('/admin/forum/$forumId');
    } on DioException catch (e) {
      throw Exception(_extractError(e, 'Error al eliminar el foro'));
    }
  }
}

