import 'package:flutter/material.dart';

import '../localization/app_strings.dart';

class LanguageToggle extends StatefulWidget {
  const LanguageToggle({
    required this.isAmharic,
    required this.onChanged,
    this.compact = false,
    this.foregroundColor,
    this.backgroundColor,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool> onChanged;
  final bool compact;
  final Color? foregroundColor;
  final Color? backgroundColor;

  @override
  State<LanguageToggle> createState() => _LanguageToggleState();
}

class _LanguageToggleState extends State<LanguageToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(covariant LanguageToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAmharic != widget.isAmharic) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(widget.isAmharic);
    final colorScheme = Theme.of(context).colorScheme;
    final languageName = widget.isAmharic ? 'አማርኛ' : 'English';
    final languageKey = widget.isAmharic ? 'am' : 'en';

    return Semantics(
      button: true,
      label: '${strings.languageTooltip}: $languageName',
      child: Tooltip(
        message: '${strings.languageTooltip}: $languageName',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => widget.onChanged(!widget.isAmharic),
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 8 : 12,
                vertical: widget.compact ? 8 : 7,
              ),
              decoration: BoxDecoration(
                color:
                    widget.backgroundColor ??
                    colorScheme.primaryContainer.withValues(alpha: 0.58),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: (widget.foregroundColor ?? colorScheme.primary)
                      .withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) => Transform.rotate(
                      angle: _controller.value * 2 * 3.141592653589793,
                      child: child,
                    ),
                    child: Icon(
                      Icons.language_rounded,
                      size: 18,
                      color: widget.foregroundColor ?? colorScheme.primary,
                    ),
                  ),
                  if (!widget.compact) ...[
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.25),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        languageName,
                        key: ValueKey(languageKey),
                        style: TextStyle(
                          color: widget.foregroundColor ?? colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 7),
                  _LanguagePill(
                    label: widget.isAmharic ? 'EN' : 'አማ',
                    color: widget.foregroundColor ?? colorScheme.primary,
                    onColor: widget.foregroundColor == null
                        ? colorScheme.onPrimary
                        : colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguagePill extends StatelessWidget {
  const _LanguagePill({
    required this.label,
    required this.color,
    required this.onColor,
  });

  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 180),
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: animation,
      child: FadeTransition(opacity: animation, child: child),
    ),
    child: Container(
      key: ValueKey(label),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: onColor,
          fontWeight: FontWeight.w800,
          fontSize: 9,
          letterSpacing: 0.3,
        ),
      ),
    ),
  );
}
