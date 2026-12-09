import 'package:flutter/material.dart';

import 'wth_brand.dart';

class AccountHeader extends StatelessWidget {
  const AccountHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: theme.colorScheme.onPrimaryContainer.withValues(
                alpha: 0.10,
              ),
            ),
          ),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: ExcludeSemantics(child: WthBrand(size: 52)),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'What The Health',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
      ],
    );
  }
}
