import 'package:flutter/material.dart';

import 'constants.dart';

class AppColors {
  AppColors._();

  static const Color seed = Color(0xFF3F51B5); // Deep indigo
  static const Color lightScaffold = Color(0xFFF6F7FB);

  // Semantic colors
  static const Color success = Color(0xFF2E7D32); // Green
  static const Color warning = Color(0xFFD97706); // Amber
  static const Color danger = Color(0xFFD32F2F); // Red
  static const Color info = Color(0xFF1976D2); // Blue
  static const Color neutralGrey = Color(0xFF616161);

  // Legacy/domain aliases
  static const Color warningAmber = warning;
  static const Color successGreen = success;
  static const Color classEvent = info;
  static const Color examEvent = danger;
  static const Color noticeEvent = seed;

  static Color eventColor(String type) {
    switch (type) {
      case EventTypes.exam:
        return danger;
      case EventTypes.notice:
        return seed;
      case EventTypes.classSession:
      default:
        return info;
    }
  }

  static IconData eventIcon(String type) {
    switch (type) {
      case EventTypes.exam:
        return Icons.quiz;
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
        return danger;
      case NoticeCategories.exam:
        return warning;
      case NoticeCategories.registration:
        return info;
      case NoticeCategories.departmental:
        return success;
      case NoticeCategories.general:
      default:
        return seed;
    }
  }

  static Color statusColor(String status) {
    switch (status) {
      case ResultStatus.published:
        return seed; // Indigo
      case ResultStatus.approved:
      case AttendanceStatus.present:
      case 'active':
        return success; // Green
      case ResultStatus.submitted:
        return info; // Blue
      case AttendanceStatus.leave:
        return warning; // Amber
      case ResultStatus.rejected:
      case AttendanceStatus.absent:
      case 'inactive':
        return danger; // Red
      case ResultStatus.draft:
      default:
        return neutralGrey; // Grey
    }
  }
}

class AppTheme {
  AppTheme._();

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.light,
    );
    final colorScheme = baseScheme.copyWith(surface: Colors.white);
    return _buildTheme(
      colorScheme,
      scaffoldBg: AppColors.lightScaffold,
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.dark,
    );
    return _buildTheme(
      colorScheme,
      scaffoldBg: colorScheme.surface,
    );
  }

  static ThemeData _buildTheme(
    ColorScheme colorScheme, {
    required Color scaffoldBg,
  }) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
      borderSide: BorderSide(color: colorScheme.outline),
    );

    final baseText = ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
    ).textTheme;

    final textTheme = baseText.copyWith(
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 14,
        color: colorScheme.onSurface,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurfaceVariant,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          fontSize: 20,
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
        filled: true,
        fillColor: colorScheme.surface,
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
        errorMaxLines: 2,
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
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.bottomSheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(
          colorScheme.surfaceContainerHighest.withAlpha(140),
        ),
        headingTextStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        dividerThickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
    );
  }
}
