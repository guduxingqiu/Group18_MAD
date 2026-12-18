import 'package:flutter/material.dart';

import 'wth_brand.dart';

/// Concentric range rings echo the outbreak map around the health shield.
class HealthEmblem extends StatelessWidget {
  const HealthEmblem({super.key, this.size = 108});
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (final scale in [1.0, .82, .64])
              Container(
                width: size * scale,
                height: size * scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ink.withValues(alpha: .055),
                  border: Border.all(color: ink.withValues(alpha: .18)),
                ),
              ),
            WthBrand(size: size * .48),
          ],
        ),
      ),
    );
  }
}

class AccountHeader extends StatelessWidget {
  const AccountHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const HealthEmblem(),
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
