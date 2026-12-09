import 'package:flutter/material.dart';

class WthBrand extends StatelessWidget {
  const WthBrand({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    Icons.health_and_safety,
    size: size,
    color: Theme.of(context).colorScheme.primary,
    semanticLabel: 'What The Health',
  );
}
