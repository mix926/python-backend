import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_dio.dart';
import '../models/notification_model.dart';

/// Notification API repository.
class NotificationRepository {
  NotificationRepository(this._dio);

  final Dio _dio;

  Future<Result<List<AppNotification>>> list({
    bool unreadOnly = false,
    int limit = 50,
  }) =>
      guard(() async {
        final res = await _dio.get<List<dynamic>>(
          '${AppConstants.apiPrefix}/notifications/',
          queryParameters: {
            if (unreadOnly) 'unread_only': true,
            'limit': limit,
          },
        );
        return (res.data as List)
            .map((e) => AppNotification.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList();
      });

  Future<Result<int>> unreadCount() => guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
            '${AppConstants.apiPrefix}/notifications/unread-count');
        return (res.data!['unread_count'] as num?)?.toInt() ?? 0;
      });

  Future<Result<void>> markRead(String id) => guard(() async {
        await _dio.patch(
            '${AppConstants.apiPrefix}/notifications/$id/read');
      });

  Future<Result<void>> markAllRead() => guard(() async {
        await _dio.post(
            '${AppConstants.apiPrefix}/notifications/mark-all-read');
      });

  Future<Result<void>> delete(String id) => guard(() async {
        await _dio.delete('${AppConstants.apiPrefix}/notifications/$id');
      });
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(authDioProvider)),
);
