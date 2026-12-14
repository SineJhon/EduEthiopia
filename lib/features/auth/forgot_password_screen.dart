import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/backend_api.dart';
import '../../core/widgets/language_toggle.dart';

typedef PasswordResetRequester = Future<String> Function(String email);

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    this.initialEmail = '',
    this.isAmharic = false,
    this.onLanguageChanged,
    this.requestReset,
    super.key,
  });

  final String initialEmail;
  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final PasswordResetRequester? requestReset;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const _cooldownDuration = Duration(seconds: 60);
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  late bool _isAmharic = widget.isAmharic;
  Timer? _cooldownTimer;
  bool _submitting = false;
  bool _requestSent = false;
  int _cooldownSeconds = 0;
  Object? _lastError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void didUpdateWidget(covariant ForgotPasswordScreen oldWidget) {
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
    _cooldownTimer?.cancel();
    _email.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty ||
        email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      return _isAmharic
          ? 'ትክክለኛ የኢሜይል አድራሻ ያስገቡ።'
          : 'Enter a valid email address.';
    }
    return null;
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = _cooldownDuration.inSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
      } else if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting || _cooldownSeconds > 0) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
      _lastError = null;
    });
    try {
      final request =
          widget.requestReset ?? BackendApi.instance.requestPasswordReset;
      await request(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _requestSent = true;
      });
      _startCooldown();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _lastError = error;
        _error = BackendApi.instance.authErrorMessage(
          error,
          isAmharic: _isAmharic,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final amharic = _isAmharic;
    return Scaffold(
      appBar: AppBar(
        title: Text(amharic ? 'የይለፍ ቃል ማስመለስ' : 'Forgot password'),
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.lock_reset_rounded,
                          size: 42,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _requestSent
                              ? (amharic ? 'ኢሜይልዎን ይመልከቱ' : 'Check your email')
                              : (amharic
                                    ? 'የይለፍ ቃልዎን ያስመልሱ'
                                    : 'Reset your password'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _requestSent
                              ? (amharic
                                    ? 'ከዚህ አድራሻ ጋር የሚዛመድ መለያ ካለ፣ የማስመለሻ መመሪያዎች ይላካሉ። አገናኙን በዚህ Android መሣሪያ ላይ ይክፈቱ።'
                                    : 'If an account matches this address, password recovery instructions will be sent. Follow the link on this Android device.')
                              : (amharic
                                    ? 'ለEdu Ethiopia መለያዎ የተመዘገበውን ኢሜይል ያስገቡ። መለያ ከተዛመደ የማስመለሻ መመሪያዎችን እንልካለን።'
                                    : 'Enter the email address for your Edu Ethiopia account. We will send recovery instructions if an account matches.'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          key: const Key('recovery-email'),
                          controller: _email,
                          enabled: !_submitting && _cooldownSeconds == 0,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: _validateEmail,
                          decoration: InputDecoration(
                            labelText: amharic ? 'የኢሜይል አድራሻ' : 'Email address',
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            key: const Key('recovery-error'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          key: const Key('send-recovery-email'),
                          onPressed: _submitting || _cooldownSeconds > 0
                              ? null
                              : _submit,
                          child: _submitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _requestSent
                                      ? (amharic
                                            ? 'ኢሜይሉን እንደገና ላክ'
                                            : 'Resend recovery email')
                                      : (amharic
                                            ? 'የማስመለሻ ኢሜይል ላክ'
                                            : 'Send recovery email'),
                                ),
                        ),
                        if (_cooldownSeconds > 0) ...[
                          const SizedBox(height: 10),
                          Text(
                            amharic
                                ? 'ሌላ ኢሜይል ከ$_cooldownSeconds ሰከንድ በኋላ መጠየቅ ይችላሉ።'
                                : 'You can request another email in $_cooldownSeconds seconds.',
                            key: const Key('recovery-cooldown'),
                            textAlign: TextAlign.center,
                          ),
                        ],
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
