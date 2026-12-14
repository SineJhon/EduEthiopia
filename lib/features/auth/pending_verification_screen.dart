import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/backend_api.dart';
import '../../core/services/local_user_session_store.dart';

class PendingVerificationStore {
  static const _emailKey = 'pending_student_verification_email';
  static const _emailRequestedKey = 'pending_student_verification_requested';
  static const _resendKey = 'pending_student_verification_resend_at';

  static Future<void> saveEmail(
    String email, {
    required bool emailRequested,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_emailKey, email.trim());
    await preferences.setBool(_emailRequestedKey, emailRequested);
  }

  static Future<String?> readEmail() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_emailKey);
  }

  static Future<bool> readEmailRequestConfirmed() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_emailRequestedKey) ?? true;
  }

  static Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_emailKey);
    await preferences.remove(_emailRequestedKey);
    await preferences.remove(_resendKey);
  }

  static Future<DateTime?> readResendTime() async {
    final preferences = await SharedPreferences.getInstance();
    final timestamp = preferences.getInt(_resendKey);
    return timestamp == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(timestamp);
  }

  static Future<void> saveResendTime(DateTime time) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_resendKey, time.millisecondsSinceEpoch);
  }

  static Future<void> clearResendTime() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_resendKey);
  }
}

class PendingVerificationScreen extends StatefulWidget {
  const PendingVerificationScreen({
    required this.email,
    required this.onBackToSignIn,
    required this.onSignedIn,
    this.emailRequestConfirmed = true,
    this.initialMessage,
    super.key,
  });

  final String email;
  final VoidCallback onBackToSignIn;
  final ValueChanged<LocalUserSession> onSignedIn;
  final bool emailRequestConfirmed;
  final String? initialMessage;

  @override
  State<PendingVerificationScreen> createState() =>
      _PendingVerificationScreenState();
}

class _PendingVerificationScreenState extends State<PendingVerificationScreen> {
  final _password = TextEditingController();
  late String _email;
  Timer? _timer;
  DateTime? _resendAvailableAt;
  bool _resending = false;
  bool _checking = false;
  bool _changingEmail = false;
  bool _emailRequestConfirmed = true;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _email = widget.email;
    _emailRequestConfirmed = widget.emailRequestConfirmed;
    _message = widget.initialMessage;
    _messageIsError = widget.initialMessage != null;
    _loadCooldown();
  }

  Future<void> _loadCooldown() async {
    final savedTime = await PendingVerificationStore.readResendTime();
    if (!mounted || savedTime == null || !savedTime.isAfter(DateTime.now())) {
      return;
    }
    setState(() => _resendAvailableAt = savedTime);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_resendAvailableAt == null ||
          !_resendAvailableAt!.isAfter(DateTime.now())) {
        _timer?.cancel();
        if (mounted) setState(() => _resendAvailableAt = null);
      } else if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _resend() async {
    if (_resending || _resendAvailableAt?.isAfter(DateTime.now()) == true) {
      return;
    }
    setState(() {
      _resending = true;
      _message = null;
    });
    try {
      await BackendApi.instance.resendSignupVerification(_email);
      final next = DateTime.now().add(const Duration(seconds: 60));
      await PendingVerificationStore.saveResendTime(next);
      if (!mounted) return;
      setState(() {
        _resending = false;
        _resendAvailableAt = next;
        _message = 'A new verification email was requested. Check your inbox and Spam/Junk folder.';
        _messageIsError = false;
      });
      _startTimer();
    } on Exception catch (error) {
      if (!mounted) return;
      if (error is BackendException && error.statusCode == 429) {
        final next = DateTime.now().add(const Duration(seconds: 60));
        await PendingVerificationStore.saveResendTime(next);
        _resendAvailableAt = next;
        _startTimer();
      }
      setState(() {
        _resending = false;
        _message = BackendApi.instance.authErrorMessage(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _checkAndSignIn() async {
    if (_checking || _password.text.isEmpty) {
      setState(() {
        _message = 'Enter your password to check the account status.';
        _messageIsError = true;
      });
      return;
    }
    setState(() {
      _checking = true;
      _message = null;
    });
    try {
      final profile = await BackendApi.instance.signIn(_email, _password.text);
      await LocalUserSessionStore.instance.write(profile);
      await PendingVerificationStore.clear();
      if (!mounted) return;
      widget.onSignedIn(profile);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _message = BackendApi.instance.authErrorMessage(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _showChangeEmailHelp() async {
    final newEmail = TextEditingController();
    final currentPassword = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change email address'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter the correct address and your registration password. The existing password is checked before the pending account is changed.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: newEmail,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'New email address',
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                    return 'Enter a valid email address.';
                  }
                  if (email.toLowerCase() == _email.toLowerCase()) {
                    return 'Enter a different email address.';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: currentPassword,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your current password.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context, true);
            },
            child: const Text('Verify and change'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      newEmail.dispose();
      currentPassword.dispose();
      return;
    }
    setState(() {
      _changingEmail = true;
      _message = null;
    });
    try {
      final result = await BackendApi.instance.changePendingSignupEmail(
        currentEmail: _email,
        newEmail: newEmail.text.trim().toLowerCase(),
        password: currentPassword.text,
      );
      final changedEmail = newEmail.text.trim().toLowerCase();
      await PendingVerificationStore.saveEmail(
        changedEmail,
        emailRequested: result.verificationEmailRequested,
      );
      await PendingVerificationStore.clearResendTime();
      if (!mounted) return;
      setState(() {
        _email = changedEmail;
        _emailRequestConfirmed = result.verificationEmailRequested;
        _changingEmail = false;
        _message = result.verificationEmailRequested
            ? 'The address was updated and a new verification email was requested. Check your inbox and Spam/Junk.'
            : 'The address was updated, but no email request was confirmed. Use Resend verification email below.';
        _messageIsError = !result.verificationEmailRequested;
        _resendAvailableAt = null;
      });
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _changingEmail = false;
          _message = BackendApi.instance.authErrorMessage(error);
          _messageIsError = true;
        });
      }
    } finally {
      newEmail.dispose();
      currentPassword.dispose();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _resendAvailableAt == null
        ? 0
        : _resendAvailableAt!.difference(DateTime.now()).inSeconds.clamp(0, 60);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to sign in',
          onPressed: widget.onBackToSignIn,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Email verification'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.mark_email_unread_outlined, size: 72),
                  const SizedBox(height: 20),
                  Text(
                    'Verify your email address',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _email.isEmpty
                        ? 'This confirmation link could not be verified. Return to sign in, or register again with a valid email if no account was created.'
                        : _emailRequestConfirmed
                        ? 'We requested a verification message for $_email. Open the link in that email to activate your student account. Check Spam or Junk if it is not in your inbox.'
                        : 'We could not confirm that a verification email was requested for $_email. You can safely retry the resend action below. Check Spam or Junk before requesting another message.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed:
                        _email.isEmpty ||
                            _resending ||
                            _changingEmail ||
                            seconds > 0
                        ? null
                        : _resend,
                    icon: _resending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.forward_to_inbox_outlined),
                    label: Text(
                      seconds > 0
                          ? 'Resend available in ${seconds}s'
                          : 'Resend verification email',
                    ),
                  ),
                  TextButton(
                    onPressed: _changingEmail ? null : _showChangeEmailHelp,
                    child: Text(
                      _changingEmail
                          ? 'Updating email…'
                          : 'Change email address',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      hintText: 'Enter your password to check sign-in',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _checking || _changingEmail
                        ? null
                        : _checkAndSignIn,
                    icon: _checking
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.verified_outlined),
                    label: const Text("I've verified — check and sign in"),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _messageIsError
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: widget.onBackToSignIn,
                    child: const Text('Back to sign in'),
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
