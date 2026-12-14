import 'package:flutter/material.dart';

import '../../core/services/backend_api.dart';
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
    this.completeReset,
    super.key,
  });

  final String recoveryAccessToken;
  final bool isAmharic;
  final Future<void> Function() onPasswordUpdated;
  final VoidCallback onContinue;
  final PasswordResetCompleter? completeReset;

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;
  bool _complete = false;
  bool _showPassword = false;
  bool _showConfirmation = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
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
        _error = BackendApi.instance.authErrorMessage(error);
      });
    }
  }

  String? _validatePassword(String? value) {
    if (!meetsStudentPasswordPolicy(value ?? '')) {
      return widget.isAmharic
          ? '8 እስከ 128 ቁምፊዎች፣ ቁጥር እና ልዩ ምልክት ይጠቀሙ።'
          : 'Use 8 to 128 characters, including a number and a special character.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final amharic = widget.isAmharic;
    return Scaffold(
      appBar: AppBar(
        title: Text(amharic ? 'የይለፍ ቃል ዳግም ያዘጋጁ' : 'Reset your password'),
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
                              amharic ? 'ለመቀጠል በአዲሱ የይለፍ ቃልዎ ይግቡ።' : 'Sign in with your new password to continue.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: widget.onContinue,
                              child: Text(
                                amharic ? 'ወደ መግቢያ ይመለሱ' : 'Return to sign in',
                              ),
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
                              Text(
                                amharic
                                    ? '8 እስከ 128 ቁምፊዎች፣ ቁጥር እና ልዩ ምልክት ይጠቀሙ።'
                                    : 'Use 8 to 128 characters, one number, and one special character.',
                              ),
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
                                onChanged: (_) =>
                                    _formKey.currentState?.validate(),
                                validator: _validatePassword,
                                decoration: InputDecoration(
                                  labelText: amharic
                                      ? 'አዲስ የይለፍ ቃል'
                                      : 'New password',
                                  suffixIcon: IconButton(
                                    key: const Key('toggle-new-password'),
                                    tooltip: _showPassword
                                        ? (amharic ? 'ይደብቁ' : 'Hide password')
                                        : (amharic ? 'ያሳዩ' : 'Show password'),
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
                              const SizedBox(height: 8),
                              TextFormField(
                                key: const Key('confirm-password'),
                                controller: _confirmation,
                                obscureText: !_showConfirmation,
                                enabled: !_saving,
                                maxLength: 128,
                                onChanged: (_) =>
                                    _formKey.currentState?.validate(),
                                validator: (value) =>
                                    value == null || value.isEmpty
                                    ? (amharic
                                          ? 'የይለፍ ቃልዎን ያረጋግጡ።'
                                          : 'Confirm your password.')
                                    : value != _password.text
                                    ? (amharic
                                          ? 'የይለፍ ቃሎቹ አይዛመዱም።'
                                          : 'Passwords do not match.')
                                    : null,
                                decoration: InputDecoration(
                                  labelText: amharic
                                      ? 'የይለፍ ቃል ያረጋግጡ'
                                      : 'Confirm password',
                                  suffixIcon: IconButton(
                                    key: const Key('toggle-confirm-password'),
                                    tooltip: _showConfirmation
                                        ? (amharic ? 'ይደብቁ' : 'Hide password')
                                        : (amharic ? 'ያሳዩ' : 'Show password'),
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
                              const SizedBox(height: 12),
                              FilledButton(
                                key: const Key('update-password'),
                                onPressed: _saving ? null : _submit,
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
