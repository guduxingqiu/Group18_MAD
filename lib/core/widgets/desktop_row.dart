import 'package:flutter/material.dart';

class DesktopRow extends StatelessWidget {
  const DesktopRow({super.key, required this.cells, this.header = false});
  final List<(int, Widget)> cells;
  final bool header;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: header ? 12 : 10),
      color: header ? theme.colorScheme.surfaceContainer : null,
      child: DefaultTextStyle(
        style: (header
            ? theme.textTheme.labelLarge
            : theme.textTheme.bodyMedium)!,
        child: Row(
          children: [
            for (final (flex, child) in cells)
              Expanded(
                flex: flex,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: child,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
