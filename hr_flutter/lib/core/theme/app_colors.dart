import 'package:flutter/material.dart';

/// Centralized design tokens for the HR app.
class AppColors {
  AppColors._();

  // ── Brand ───────────────────────────────────────────────
  static const Color primary = Color(0xFF1B5E9E);      // corporate blue
  static const Color primaryDark = Color(0xFF0D3B66);
  static const Color primaryLight = Color(0xFFE3F2FD);
  static const Color accent = Color(0xFF00B894);        // teal green

  // ── Status ──────────────────────────────────────────────
  static const Color success = Color(0xFF2E7D32);
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF2563EB);
  static const Color infoLight = Color(0xFFDBEAFE);

  // ── Neutrals ────────────────────────────────────────────
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFE5E7EB);
  static const Color shimmerBase = Color(0xFFE0E0E0);
  static const Color shimmerHighlight = Color(0xFFF5F5F5);

  // ── Role badges ─────────────────────────────────────────
  static const Color adminRole = Color(0xFF7C3AED);
  static const Color managerRole = Color(0xFF0EA5E9);
  static const Color staffRole = Color(0xFF64748B);

  // Attendance status colors
  static Color attendanceStatus(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT':
      case 'APPROVED':
        return success;
      case 'LATE':
      case 'PENDING':
        return warning;
      case 'ABSENT':
      case 'REJECTED':
        return danger;
      default:
        return textSecondary;
    }
  }
}

/// Text styles used across the app, theme-agnostic.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle headline = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static const TextStyle title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    letterSpacing: 0.4,
  );
}

/// Shared corner radii and spacing scale.
class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;
}
