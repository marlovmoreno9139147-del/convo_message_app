import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

abstract final class AppSnackBar {
  static void showError(BuildContext context, String message) {
    _show(context, message, isError: true);
  }

  static void showSuccess(BuildContext context, String message) {
    _show(context, message, isError: false);
  }

  static void _show(
    BuildContext context,
    String message, {
    required bool isError,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(color: AppColors.textPrimary),
          ),
          backgroundColor: isError
              ? const Color(0xFFB91C1C)
              : AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
