import 'package:flutter/cupertino.dart' show showCupertinoModalPopup;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_theme.dart';

/// A tinted symbol for grouped settings and actions.
class HealthSymbol extends StatelessWidget {
  const HealthSymbol(this.icon, {super.key, this.color});
  final IconData icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: ink.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: ink, size: 21),
    );
  }
}

/// Stable category colours shared by the compact and desktop charts.
Color diseaseInk(BuildContext context, String name) {
  final scheme = Theme.of(context).colorScheme;
  final dark = scheme.brightness == Brightness.dark;
  return switch (name) {
    'Dengue Fever' => scheme.primary,
    'Tuberculosis (TB)' => scheme.tertiary,
    'Leptospirosis' => dark ? const Color(0xffc4a6ff) : const Color(0xff7953c6),
    'Influenza & Pneumonia' =>
      dark ? const Color(0xffffbc73) : const Color(0xffac5a08),
    _ => scheme.secondary,
  };
}

class IosPressable extends StatefulWidget {
  const IosPressable({
    super.key,
    required this.child,
    this.onPressed,
    this.observe = false,
  });

  final Widget child;
  final VoidCallback? onPressed;

  /// Observe an existing button without replacing its keyboard/accessibility actions.
  final bool observe;

  @override
  State<IosPressable> createState() => _IosPressableState();
}

class _IosPressableState extends State<IosPressable> {
  bool _pressed = false;
  bool _focused = false;

  void _hold(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _activate() {
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.observe || widget.onPressed != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final held = enabled && _pressed;
    final duration = reduceMotion
        ? Duration.zero
        : Duration(milliseconds: held ? 90 : 240);
    final curve = held ? Curves.easeOut : Curves.easeOutBack;
    final visual = AnimatedScale(
      duration: duration,
      curve: curve,
      scale: held && !reduceMotion ? 0.96 : 1,
      child: AnimatedOpacity(
        duration: duration,
        curve: Curves.easeOut,
        opacity: held ? 0.85 : 1,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: IosSurface.control.copyWith(
              side: _focused
                  ? BorderSide(color: Theme.of(context).colorScheme.primary)
                  : BorderSide.none,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
    if (!enabled) return visual;
    final tracked = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        _hold(true);
        if (widget.observe) HapticFeedback.lightImpact();
      },
      onPointerUp: (_) => _hold(false),
      onPointerCancel: (_) => _hold(false),
      child: visual,
    );
    if (widget.observe) return tracked;
    return FocusableActionDetector(
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => _activate(),
        ),
      },
      child: Semantics(
        button: true,
        onTap: _activate,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _activate,
          child: tracked,
        ),
      ),
    );
  }
}

class IosCard extends StatelessWidget {
  const IosCard({super.key, required this.child, this.onPressed});

  final Widget child;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IosPressable(
    onPressed: onPressed,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: DecoratedBox(
        decoration: IosSurface.decoration(context),
        child: Material(
          type: MaterialType.transparency,
          shape: IosSurface.card,
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    ),
  );
}

enum AmbientTint { dashboard, map, reports, profile, login, register, reset }

class AnimatedAmbientBackground extends StatefulWidget {
  const AnimatedAmbientBackground({
    super.key,
    this.tint = AmbientTint.login,
    this.fromTint,
    required this.child,
  });

  final AmbientTint tint;
  final AmbientTint? fromTint;
  final Widget child;

  @override
  State<AnimatedAmbientBackground> createState() =>
      _AnimatedAmbientBackgroundState();
}

class _AnimatedAmbientBackgroundState extends State<AnimatedAmbientBackground> {
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    if (widget.fromTint != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _entered = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (lightColor, darkColor) = switch (!_entered &&
            !MediaQuery.disableAnimationsOf(context)
        ? widget.fromTint ?? widget.tint
        : widget.tint) {
      AmbientTint.dashboard => (
        const Color(0xFFDDEEFF),
        const Color(0xFF192D47),
      ),
      AmbientTint.map => (const Color(0xFFDDF6EF), const Color(0xFF17363A)),
      AmbientTint.reports => (const Color(0xFFEBE4FA), const Color(0xFF252543)),
      AmbientTint.profile => (const Color(0xFFF4E9E4), const Color(0xFF202A3D)),
      AmbientTint.login => (const Color(0xFFE9F4FC), const Color(0xFF192637)),
      AmbientTint.register => (
        const Color(0xFFE3EFFA),
        const Color(0xFF202B40),
      ),
      AmbientTint.reset => (const Color(0xFFEEF5FC), const Color(0xFF1B2938)),
    };
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [dark ? darkColor : lightColor, IosSurface.canvas(context)],
          stops: const [0, 0.88],
        ),
      ),
      child: widget.child,
    );
  }
}

class IosPicker<T> extends StatelessWidget {
  const IosPicker({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onSelected,
    this.icon,
  });

  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;
  final IconData? icon;

  Future<void> _open(BuildContext context) async {
    if (MediaQuery.sizeOf(context).width >= 1024) {
      final selected = await showDialog<T>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(title),
          children: [
            for (final item in options.entries)
              ListTile(
                selected: item.key == value,
                title: Text(item.value),
                trailing: item.key == value ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, item.key),
              ),
          ],
        ),
      );
      if (context.mounted && selected != null && selected != value)
        onSelected(selected);
      return;
    }
    final selected = await showCupertinoModalPopup<T>(
      context: context,
      builder: (context) => SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: 0.65,
          widthFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: IosCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    trailing: CloseButton(
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final option in options.entries)
                          IosPressable(
                            onPressed: () => Navigator.pop(context, option.key),
                            child: ListTile(
                              title: Text(option.value),
                              trailing: option.key == value
                                  ? const Icon(Icons.check)
                                  : null,
                              selected: option.key == value,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (context.mounted && selected != null && selected != value) {
      onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) => IosPressable(
    onPressed: () => _open(context),
    child: ListTile(
      leading: icon == null ? null : HealthSymbol(icon!),
      title: Text(title),
      subtitle: Text(options[value] ?? ''),
      trailing: const Icon(Icons.unfold_more),
    ),
  );
}

class IosExpandableCard extends StatefulWidget {
  const IosExpandableCard({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    required this.children,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final List<Widget> children;

  @override
  State<IosExpandableCard> createState() => _IosExpandableCardState();
}

class _IosExpandableCardState extends State<IosExpandableCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);
    return IosCard(
      child: Column(
        children: [
          Semantics(
            expanded: _expanded,
            child: IosPressable(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: ListTile(
                leading: widget.leading,
                title: widget.title,
                subtitle: widget.subtitle,
                trailing: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: duration,
                  child: const Icon(Icons.keyboard_arrow_down),
                ),
              ),
            ),
          ),
          AnimatedSize(
            alignment: Alignment.topCenter,
            duration: duration,
            curve: Curves.easeInOutCubic,
            child: _expanded
                ? Column(children: widget.children)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class IosTextButton extends StatelessWidget {
  const IosTextButton({
    super.key,
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => IosPressable(
    observe: onPressed != null,
    child: TextButton(onPressed: onPressed, child: child),
  );
}
