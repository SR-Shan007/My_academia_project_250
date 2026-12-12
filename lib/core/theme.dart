import 'package:flutter/material.dart';

import 'constants.dart';

class AppColors {
  AppColors._();

  static const Color seed = Color(0xFF3F51B5); // Deep indigo
  static const Color warningAmber = Color(0xFFD97706);

  static const Color classEvent = Color(0xFF1976D2); // Blue
  static const Color examEvent = Color(0xFFD32F2F); // Red
  static const Color assignmentEvent = Color(0xFFEF6C00); // Orange
  static const Color noticeEvent = Color(0xFF3F51B5); // Indigo
  static const Color successGreen = Color(0xFF2E7D32); // Green

  static Color eventColor(String type) {
    switch (type) {
      case EventTypes.exam:
        return examEvent;
      case EventTypes.assignment:
        return assignmentEvent;
      case EventTypes.notice:
        return noticeEvent;
      case EventTypes.classSession:
      default:
        return classEvent;
    }
  }

  static IconData eventIcon(String type) {
    switch (type) {
      case EventTypes.exam:
        return Icons.quiz;
      case EventTypes.assignment:
        return Icons.assignment;
      case EventTypes.notice:
        return Icons.campaign;
      case EventTypes.classSession:
      default:
        return Icons.school;
    }
  }

  static Color noticeCategoryColor(String category) {
    switch (category) {
      case NoticeCategories.suspension:
        return examEvent;
      case NoticeCategories.exam:
        return assignmentEvent;
      case NoticeCategories.registration:
        return classEvent;
      case NoticeCategories.departmental:
        return successGreen;
      case NoticeCategories.general:
      default:
        return noticeEvent;
    }
  }

  static Color statusColor(String status) {
    switch (status) {
      case ResultStatus.published:
      case AttendanceStatus.present:
      case 'active':
        return successGreen;
      case ResultStatus.approved:
        return classEvent;
      case ResultStatus.submitted:
      case AttendanceStatus.leave:
        return warningAmber;
      case ResultStatus.rejected:
      case AttendanceStatus.absent:
      case 'inactive':
        return examEvent;
      case ResultStatus.draft:
      default:
        return const Color(0xFF616161);
    }
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.light,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
      borderSide: BorderSide(color: colorScheme.outline),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.chip),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize:
              const Size(AppLayout.minTapTarget, AppLayout.minTapTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize:
              const Size(AppLayout.minTapTarget, AppLayout.minTapTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize:
              const Size(AppLayout.minTapTarget, AppLayout.minTapTarget),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
