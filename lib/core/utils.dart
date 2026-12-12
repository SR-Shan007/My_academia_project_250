import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'constants.dart';
import 'theme.dart';

/// Parsed identity derived from a SUST university email address.
class SustEmailInfo {
  const SustEmailInfo({
    required this.normalizedEmail,
    required this.role,
    this.studentId,
    this.batch,
    this.deptCode,
    this.roll,
  });

  final String normalizedEmail;
  final String role; // student | teacher
  final String? studentId;
  final String? batch;
  final String? deptCode;
  final String? roll;

  bool get isStudent => role == AppRoles.student;
  bool get isTeacher => role == AppRoles.teacher;
}

/// Validates and parses SUST student and IICT teacher emails.
class SustEmailParser {
  SustEmailParser._();

  static const String studentSuffix = '@student.sust.edu';
  static const String teacherSuffix = 'iict@sust.edu';
  static final RegExp _tenDigits = RegExp(r'^\d{10}$');

  /// Returns parsed info if valid, or throws [FormatException] with a clear message.
  static SustEmailInfo parse(String rawEmail) {
    final email = rawEmail.trim().toLowerCase();
    if (email.isEmpty || !email.contains('@')) {
      throw const FormatException('Enter a valid SUST email address.');
    }

    // DEV ONLY - remove before release
    if (devTeacherEmails.contains(email)) {
      return SustEmailInfo(
        normalizedEmail: email,
        role: AppRoles.teacher,
      );
    }

    if (email.endsWith(teacherSuffix) && email.indexOf('@') > 0) {
      return SustEmailInfo(
        normalizedEmail: email,
        role: AppRoles.teacher,
      );
    }

    if (email.endsWith(studentSuffix)) {
      final local = email.substring(0, email.length - studentSuffix.length);
      if (!_tenDigits.hasMatch(local)) {
        throw const FormatException(
          'Student email must start with a 10-digit registration number (e.g. 2023831031@student.sust.edu).',
        );
      }
      return SustEmailInfo(
        normalizedEmail: email,
        role: AppRoles.student,
        studentId: local,
        batch: local.substring(0, 4),
        deptCode: local.substring(4, 7),
        roll: local.substring(8, 10),
      );
    }

    throw const FormatException(
      'Only @student.sust.edu (students) and *iict@sust.edu (teachers) emails are allowed.',
    );
  }

  /// Returns null when valid, or an error string for form validation.
  static String? validate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    try {
      parse(value);
      return null;
    } on FormatException catch (e) {
      return e.message;
    }
  }

  /// Hint text for the selected mobile toggle side (never sets the actual role).
  static String hintForSide(String selectedSide) {
    return selectedSide == AppRoles.teacher
        ? 'name.iict@sust.edu'
        : '2023831031@student.sust.edu';
  }

  /// Client-side validation matching the selected mobile toggle side.
  /// Returns an inline error telling the user to switch the toggle or fix the email.
  static String? validateForSide(String? value, String selectedSide) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final email = value.trim().toLowerCase();
    // DEV ONLY - remove before release
    final isDevTeacher = devTeacherEmails.contains(email);
    final isTeacherMatch =
        isDevTeacher || (email.endsWith(teacherSuffix) && email.indexOf('@') > 0);

    if (selectedSide == AppRoles.student) {
      if (email.endsWith(studentSuffix)) {
        final local = email.substring(0, email.length - studentSuffix.length);
        if (!_tenDigits.hasMatch(local)) {
          return 'Student email must start with a 10-digit ID (e.g. 2023831031@student.sust.edu).';
        }
        return null;
      }
      if (isTeacherMatch) {
        return 'This looks like a Teacher email. Switch to Teacher or enter a @student.sust.edu email.';
      }
      return 'Use a 10-digit @student.sust.edu email, or switch to Teacher.';
    }

    if (isTeacherMatch) {
      return null;
    }
    if (email.endsWith(studentSuffix)) {
      return 'This looks like a Student email. Switch to Student or enter an iict@sust.edu email.';
    }
    return 'Use an email ending with iict@sust.edu, or switch to Student.';
  }

  static SustEmailInfo? tryParse(String? value) {
    if (value == null) return null;
    try {
      return parse(value);
    } on FormatException {
      return null;
    }
  }
}

class AppUtils {
  AppUtils._();

  static final DateFormat _dateFormat = DateFormat('EEE, d MMM yyyy');
  static final DateFormat _dayMonthFormat = DateFormat('EEE, d MMM');
  static final DateFormat _shortDateFormat = DateFormat('d MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _dateTimeFormat = DateFormat('EEE, d MMM • h:mm a');
  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');

  static String formatDate(DateTime date) => _dateFormat.format(date);

  static String formatDayMonth(DateTime date) => _dayMonthFormat.format(date);

  static String formatShortDate(DateTime date) => _shortDateFormat.format(date);

  static String formatTime(DateTime date) => _timeFormat.format(date);

  static String formatTimeRange(String startHHmm, String endHHmm) {
    final s = parseTimeOfDay(startHHmm);
    final e = parseTimeOfDay(endHHmm);
    final now = DateTime.now();
    final sDt = DateTime(now.year, now.month, now.day, s.hour, s.minute);
    final eDt = DateTime(now.year, now.month, now.day, e.hour, e.minute);
    return '${_timeFormat.format(sDt)} - ${_timeFormat.format(eDt)}';
  }

  static String formatDateTime(DateTime date) => _dateTimeFormat.format(date);

  static String formatRelativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _shortDateFormat.format(date);
  }

  static String formatDateKey(DateTime date) => _dateKeyFormat.format(date);

  static String formatTimeOfDay(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static TimeOfDay parseTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 9, minute: 0);
    final h = int.tryParse(parts[0]) ?? 9;
    final m = int.tryParse(parts[1]) ?? 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  static Future<void> openExternalUrl(
    BuildContext context,
    String rawUrl,
  ) async {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      showErrorSnackBar(context, 'Invalid link URL.');
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        showErrorSnackBar(context, 'Could not open the link.');
      }
    } catch (_) {
      if (context.mounted) {
        showErrorSnackBar(context, 'Failed to open the link.');
      }
    }
  }

  static void showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Row(
            children: [
              Icon(
                Icons.error_outline,
                color: Theme.of(context).colorScheme.onError,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onError,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  static void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.success,
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }

  static String? validateRequired(String? value, {String label = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final requiredError = validateRequired(value, label: 'Email');
    if (requiredError != null) return requiredError;
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? validateUrl(String? value, {String label = 'URL'}) {
    final requiredError = validateRequired(value, label: label);
    if (requiredError != null) return requiredError;
    final uri = Uri.tryParse(value!.trim());
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      return 'Enter a valid http(s) URL';
    }
    return null;
  }

  static String? validateOptionalUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return validateUrl(value);
  }

  static String? validateNumberRange(
    String? value, {
    required double min,
    required double max,
    bool optional = false,
    String label = 'Value',
  }) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return optional ? null : '$label is required';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null) return 'Enter a valid number';
    if (parsed < min || parsed > max) {
      return 'Must be between $min and $max';
    }
    return null;
  }

  /// Constrains mobile screens when previewing in a wide Chrome window.
  static Widget wrapMobilePreview(Widget child) {
    if (kIsWeb && devPreviewMode) {
      return Builder(
        builder: (context) => ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.mobilePreviewMaxWidth,
              ),
              child: child,
            ),
          ),
        ),
      );
    }
    return child;
  }
}
