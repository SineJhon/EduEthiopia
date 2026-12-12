import 'package:flutter/material.dart';

import '../../core/services/backend_api.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({
    required this.tokenHash,
    required this.isAmharic,
    required this.onPasswordUpdated,
    required this.onContinue,
    super.key,
  });

  final String tokenHash;
  final bool isAmharic;
  final Future<void> Function() onPasswordUpdated;
  final VoidCallback onContinue;

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;
  bool _complete = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_password.text != _confirmation.text) {
      setState(() => _error = widget.isAmharic ? '???? ??? ???????' : 'The passwords do not match.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await BackendApi.instance.completePasswordReset(widget.tokenHash, _password.text);
      await widget.onPasswordUpdated();
      if (!mounted) return;
      setState(() { _saving = false; _complete = true; });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() { _saving = false; _error = error.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final amharic = widget.isAmharic;
    return Scaffold(
      appBar: AppBar(title: Text(amharic ? '???? ?? ???' : 'Reset your password')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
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
                            Text(amharic ? '???? ??? ??????' : 'Your password has been updated.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 12),
                            Text(amharic ? '??? ???? ???? ?? ????' : 'Sign in with your new password to continue.', textAlign: TextAlign.center),
                            const SizedBox(height: 24),
                            FilledButton(onPressed: widget.onContinue, child: Text(amharic ? '?? ???? ????' : 'Return to sign in')),
                          ],
                        )
                      : Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(amharic ? '??? ???? ?? ????' : 'Choose a new password', style: Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 8),
                              Text(amharic ? '???? 10 ?????? ?????' : 'Use at least 10 characters.'),
                              const SizedBox(height: 20),
                              TextFormField(controller: _password, obscureText: true, maxLength: 128, decoration: InputDecoration(labelText: amharic ? '??? ???? ??' : 'New password'), validator: (value) => value == null || value.length < 10 ? (amharic ? '???? 10 ?????? ?????' : 'Use at least 10 characters.') : null),
                              const SizedBox(height: 8),
                              TextFormField(controller: _confirmation, obscureText: true, maxLength: 128, decoration: InputDecoration(labelText: amharic ? '???? ?? ?????' : 'Confirm password'), validator: (value) => value == null || value.isEmpty ? (amharic ? '???? ??? ??????' : 'Confirm your password.') : null),
                              if (_error != null) ...[
                                const SizedBox(height: 8),
                                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                              ],
                              const SizedBox(height: 12),
                              FilledButton(onPressed: _saving ? null : _submit, child: Text(_saving ? (amharic ? '????? ??...' : 'Updating...') : (amharic ? '???? ?? ???' : 'Update password'))),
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
