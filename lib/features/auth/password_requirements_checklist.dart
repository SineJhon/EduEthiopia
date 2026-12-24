import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';
import 'student_password_policy.dart';

class PasswordRequirementsChecklist extends StatelessWidget {
  const PasswordRequirementsChecklist({
    required this.password,
    this.isAmharic = false,
    super.key,
  });

  final String password;
  final bool isAmharic;

  static const _lightGreen = Color(0xFF2E9E6B);
  static const _darkModeGreen = Color(0xFF66D19E);
  static const _deepGreen = Color(0xFF0D2923);
  static const _champagneGold = Color(0xFFC5A46D);
  static const _warmIvory = Color(0xFFF5F2E9);
  static const _slateGreen = Color(0xFF5D665B);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(isAmharic);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final rules = <(String, bool)>[
      (strings.passwordRuleLength, hasStudentPasswordMinLength(password)),
      (strings.passwordRuleLetter, hasStudentPasswordLetter(password)),
      (strings.passwordRuleNumber, hasStudentPasswordNumber(password)),
      (
        strings.passwordRuleSpecial,
        hasStudentPasswordSpecialCharacter(password),
      ),
    ];

    final metCount = rules.where((r) => r.$2).length;
    final allPassed = metCount == rules.length;

    final satisfiedColor = isDark ? _darkModeGreen : _lightGreen;
    final mutedColor = isDark ? const Color(0xFFA8B4AC) : _slateGreen;
    final containerColor = isDark
        ? _deepGreen.withValues(alpha: 0.45)
        : (allPassed ? const Color(0xFFEEF5F0) : _warmIvory);
    final borderColor = isDark
        ? (allPassed
              ? _darkModeGreen.withValues(alpha: 0.55)
              : _champagneGold.withValues(alpha: 0.32))
        : (allPassed
              ? _lightGreen.withValues(alpha: 0.4)
              : _champagneGold.withValues(alpha: 0.45));
    final titleColor = isDark ? Colors.white : _deepGreen;

    return AnimatedContainer(
      key: const Key('password-requirements-checklist'),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.passwordRequirementsTitle,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: allPassed ? satisfiedColor : titleColor,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.15,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (allPassed ? satisfiedColor : mutedColor).withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$metCount/${rules.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: allPassed ? satisfiedColor : titleColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(rules.length, (i) {
              final active = i < metCount;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 4,
                  margin: EdgeInsets.only(right: i < rules.length - 1 ? 5 : 0),
                  decoration: BoxDecoration(
                    color: active
                        ? satisfiedColor
                        : mutedColor.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          ...rules.map((rule) {
            final met = rule.$2;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    child: met
                        ? Icon(
                            Icons.check_circle_rounded,
                            key: ValueKey('met-${rule.$1}'),
                            size: 16,
                            color: satisfiedColor,
                          )
                        : Container(
                            key: ValueKey('unmet-${rule.$1}'),
                            width: 16,
                            height: 16,
                            alignment: Alignment.center,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: mutedColor.withValues(alpha: 0.75),
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      style:
                          (Theme.of(context).textTheme.bodySmall ??
                                  const TextStyle(fontSize: 12))
                              .copyWith(
                                color: met ? satisfiedColor : mutedColor,
                                fontWeight: met
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                height: 1.3,
                              ),
                      child: Text(rule.$1),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
