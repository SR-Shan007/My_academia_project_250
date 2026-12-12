import 'package:flutter/material.dart';

import '../constants.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onSeeAll,
    this.seeAllLabel = 'See all',
  });

  final String title;
  final Widget? trailing;
  final VoidCallback? onSeeAll;
  final String seeAllLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveTrailing = trailing ??
        (onSeeAll != null
            ? TextButton(
                onPressed: onSeeAll,
                child: Text(seeAllLabel),
              )
            : null);

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xl,
        bottom: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (effectiveTrailing != null) effectiveTrailing,
        ],
      ),
    );
  }
}
