import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';
import '../../core/widgets/language_toggle.dart';

class EmailConfirmationSuccessScreen extends StatefulWidget {
  const EmailConfirmationSuccessScreen({
    required this.onSignIn,
    this.isAmharic = false,
    this.onLanguageChanged,
    super.key,
  });

  final VoidCallback onSignIn;
  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;

  @override
  State<EmailConfirmationSuccessScreen> createState() =>
      _EmailConfirmationSuccessScreenState();
}

class _EmailConfirmationSuccessScreenState
    extends State<EmailConfirmationSuccessScreen> {
  late bool _isAmharic = widget.isAmharic;

  @override
  void didUpdateWidget(covariant EmailConfirmationSuccessScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAmharic != widget.isAmharic) {
      _isAmharic = widget.isAmharic;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings(_isAmharic);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.emailVerificationTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: LanguageToggle(
              isAmharic: _isAmharic,
              onChanged: (value) {
                setState(() => _isAmharic = value);
                widget.onLanguageChanged?.call(value);
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 76,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    strings.emailVerifiedTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    strings.emailVerifiedSubtitle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: widget.onSignIn,
                    icon: const Icon(Icons.login_rounded),
                    label: Text(strings.signInButton),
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
