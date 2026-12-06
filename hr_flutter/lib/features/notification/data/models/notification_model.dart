import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.link,
    required this.isRead,
    this.readAt,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String type; // GENERAL | LEAVE | PAYROLL | ...
  final String title;
  final String message;
  final String? link;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  IconData get icon => switch (type.toUpperCase()) {
        'LEAVE' => Icons.beach_access_outlined,
        'PAYROLL' => Icons.payments_outlined,
        'ATTENDANCE' => Icons.schedule_outlined,
        'ANNOUNCEMENT' => Icons.campaign_outlined,
        _ => Icons.notifications_outlined,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        type: (json['notification_type'] as String?) ?? 'GENERAL',
        title: (json['title'] as String?) ?? '',
        message: (json['message'] as String?) ?? '',
        link: json['link'] as String?,
        isRead: (json['is_read'] as bool?) ?? false,
        readAt: Fmt.parse(json['read_at'] as String?),
        createdAt: Fmt.parse(json['created_at'] as String?),
      );
}
