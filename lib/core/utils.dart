import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'constants.dart';

class AppUtils {
  AppUtils._();

  static final DateFormat _dateFormat = DateFormat('EEE, d MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _dateTimeFormat = DateFormat('EEE, d MMM • h:mm a');
  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');

  static String formatDate(DateTime date) => _dateFormat.format(date);

  static String formatTime(DateTime date) => _timeFormat.format(date);

  static String formatDateTime(DateTime date) => _dateTimeFormat.format(date);

  static String formatDateKey(DateTime date) => _dateKeyFormat.format(date);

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
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
  }

  static void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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

  /// Constrains mobile screens when previewing in a wide Chrome window.
  static Widget wrapMobilePreview(Widget child) {
    if (kIsWeb && devPreviewMode) {
      return ColoredBox(
        color: const Color(0xFFF3F4F6),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.mobilePreviewMaxWidth,
            ),
            child: child,
          ),
        ),
      );
    }
    return child;
  }
}
