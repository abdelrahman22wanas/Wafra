import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Centered progress indicator with an optional caption.
class AppLoader extends StatelessWidget {
  const AppLoader({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: AppSizes.iconXl,
            height: AppSizes.iconXl,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          if (label != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(label!, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
