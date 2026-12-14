import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';
import '../../core/services/backend_api.dart';
import '../../core/widgets/language_toggle.dart';
import 'password_requirements_checklist.dart';
import 'student_password_policy.dart';

typedef PasswordResetCompleter = Future<void> Function(
  String recoveryAccessToken,
  String password,
);

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({
    required this.recoveryAccessToken,
    required this.isAmharic,
    required this.onPasswordUpdated,
    required this.onContinue,
    this.onLanguageChanged,
    this.completeReset,
    super.key,
  });

  final String recoveryAccessToken;
  final bool isAmharic;
  final Future<void> Function() onPasswordUpdated;
  final VoidCallback onContinue;
  final ValueChanged<bool>? onLanguageChanged;
  final PasswordResetCompleter? completeReset;

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  late bool _isAmharic = widget.isAmharic;
  bool _saving = false;
  bool _complete = false;
  bool _showPassword = false;
  bool _showConfirmation = false;
  Object? _lastError;
  String? _error;

  @override
  void didUpdateWidget(covariant PasswordRecoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAmharic != widget.isAmharic) {
      _isAmharic = widget.isAmharic;
      if (_lastError != null) {
        _error = BackendApi.instance.authErrorMessage(
          _lastError!,
          isAmharic: _isAmharic,
        );
      }
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_saving &&
      meetsStudentPasswordPolicy(_password.text) &&
      _password.text == _confirmation.text;

  Future<void> _submit() async {
    if (!_canSubmit || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
      _lastError = null;
    });
    try {
      final update =
          widget.completeReset ??
          (token, password) =>
              BackendApi.instance.completePasswordReset(token, password);
      await update(widget.recoveryAccessToken, _password.text);
      _password.clear();
      _confirmation.clear();
      try {
        await widget.onPasswordUpdated();
      } on Exception {
        // The password update is already confirmed by the backend. Session
        // cleanup must not turn a completed update into a failure message.
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _complete = true;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _lastError = error;
        _error = BackendApi.instance.authErrorMessage(
          error,
          isAmharic: _isAmharic,
        );
      });
    }
  }

  String? _validatePassword(String? value) {
    if (!meetsStudentPasswordPolicy(value ?? '')) {
      return AppStrings(_isAmharic).passwordPolicyError;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final amharic = _isAmharic;
    final strings = AppStrings(amharic);
    return Scaffold(
      appBar: AppBar(
        title: Text(amharic ? 'የይለፍ ቃል ዳግም ያዘጋጁ' : 'Reset your password'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: LanguageToggle(
              isAmharic: amharic,
              onChanged: (value) {
                setState(() {
                  _isAmharic = value;
                  if (_lastError != null) {
                    _error = BackendApi.instance.authErrorMessage(
                      _lastError!,
                      isAmharic: value,
                    );
                  }
                });
                widget.onLanguageChanged?.call(value);
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _complete
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Icon(Icons.check_circle_outline, size: 48),
                            const SizedBox(height: 16),
                            Text(
                              amharic
                                  ? 'የይለፍ ቃልዎ ተቀይሯል።'
                                  : 'Your password has been updated.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              amharic
                                  ? 'ለመቀጠል በአዲሱ የይለፍ ቃልዎ ይግቡ።'
                                  : 'Sign in with your new password to continue.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: widget.onContinue,
                              child: Text(strings.returnToSignIn),
                            ),
                          ],
                        )
                      : Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                amharic
                                    ? 'አዲስ የይለፍ ቃል ያስገቡ'
                                    : 'Choose a new password',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(strings.passwordPolicyError),
                              const SizedBox(height: 20),
                              TextFormField(
                                key: const Key('new-password'),
                                controller: _password,
                                obscureText: !_showPassword,
                                enabled: !_saving,
                                maxLength: 128,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                onChanged: (_) {
                                  setState(() {});
                                  _formKey.currentState?.validate();
                                },
                                validator: _validatePassword,
                                decoration: InputDecoration(
                                  labelText: amharic
                                      ? 'አዲስ የይለፍ ቃል'
                                      : 'New password',
                                  suffixIcon: IconButton(
                                    key: const Key('toggle-new-password'),
                                    tooltip: _showPassword
                                        ? strings.hidePasswordTooltip
                                        : strings.showPasswordTooltip,
                                    onPressed: () => setState(
                                      () => _showPassword = !_showPassword,
                                    ),
                                    icon: Icon(
                                      _showPassword
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              PasswordRequirementsChecklist(
                                password: _password.text,
                                isAmharic: amharic,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                key: const Key('confirm-password'),
                                controller: _confirmation,
                                obscureText: !_showConfirmation,
                                enabled: !_saving,
                                maxLength: 128,
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                onChanged: (_) {
                                  setState(() {});
                                  _formKey.currentState?.validate();
                                },
                                validator: (value) =>
                                    value == null || value.isEmpty
                                    ? strings.confirmPasswordPrompt
                                    : value != _password.text
                                    ? strings.passwordsDoNotMatch
                                    : null,
                                decoration: InputDecoration(
                                  labelText: strings.confirmPasswordLabel,
                                  suffixIcon: IconButton(
                                    key: const Key('toggle-confirm-password'),
                                    tooltip: _showConfirmation
                                        ? strings.hidePasswordTooltip
                                        : strings.showPasswordTooltip,
                                    onPressed: () => setState(
                                      () => _showConfirmation =
                                          !_showConfirmation,
                                    ),
                                    icon: Icon(
                                      _showConfirmation
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                    ),
                                  ),
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _error!,
                                  key: const Key('password-reset-error'),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              FilledButton(
                                key: const Key('update-password'),
                                onPressed: _canSubmit ? _submit : null,
                                child: _saving
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        amharic
                                            ? 'የይለፍ ቃል ያዘምኑ'
                                            : 'Update password',
                                      ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
