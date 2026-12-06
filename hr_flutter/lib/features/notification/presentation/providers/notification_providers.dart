import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/notification_model.dart';
import '../../data/repositories/notification_repository.dart';

final notificationListProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final result = await repo.list();
  return result.when(
    success: (v) => v,
    failure: (f) => throw f,
  );
});

final unreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final result = await repo.unreadCount();
  return result.valueOrNull ?? 0;
});
