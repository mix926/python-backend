import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A compact status/pill badge with colored background.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.small = false,
  });

  final String label;
  final Color color;
  final Color? backgroundColor;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? color.withValues(alpha: 0.12);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(small ? 6 : 999),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: small ? 9 : 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: color,
        ),
      ),
    );
  }
}

/// Role badge using the shared role palette.
class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    final color = switch (role.toUpperCase()) {
      'ADMIN' => AppColors.adminRole,
      'MANAGER' => AppColors.managerRole,
      _ => AppColors.staffRole,
    };
    return StatusBadge(label: role, color: color);
  }
}

/// Avatar with initials fallback when no photo URL is available.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.firstName,
    this.lastName = '',
    this.size = 44,
    this.photoUrl,
  });

  final String firstName;
  final String lastName;
  final double size;
  final String? photoUrl;

  String get _initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty ? lastName[0] : '';
    return (f + l).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: photoUrl == null || photoUrl!.isEmpty
          ? Text(
              _initials,
              style: TextStyle(
                fontSize: size * 0.38,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            )
          : ClipOval(
              child: Image.network(
                photoUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  _initials,
                  style: TextStyle(
                    fontSize: size * 0.38,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
    );
  }
}
