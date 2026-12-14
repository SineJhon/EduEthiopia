import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import 'package:flutter_animate/flutter_animate.dart';

import '../../core/localization/app_strings.dart';
import '../../core/services/local_user_session_store.dart';
import '../../core/services/backend_api.dart';
import 'pending_verification_screen.dart';
import 'forgot_password_screen.dart';
import 'student_password_policy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated/animated_widgets.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import '../dashboard/dashboard_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.onSignedOut,
    this.initialEmail,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final ValueChanged<BuildContext>? onSignedOut;
  final String? initialEmail;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isSignUp = false;
  bool _obscurePassword = true;
  late bool _isAmharic;
  String? _selectedUniversity;
  bool _submitting = false;
  bool _loadingUniversities = true;
  bool _universityLoadFailed = false;
  bool _emailInteracted = false;
  List<String> _universities = const [];

  late final AnimationController _modeController;
  late final Animation<double> _modeFade;

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
    _emailController.text = widget.initialEmail ?? '';
    _loadUniversities();
    _modeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _modeFade = CurvedAnimation(
      parent: _modeController,
      curve: Curves.easeInOut,
    );
    _modeController.forward();
  }

  @override
  void dispose() {
    _modeController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUniversities() async {
    if (mounted) setState(() => _loadingUniversities = true);
    try {
      final values = await BackendApi.instance.getUniversities();
      if (!mounted) return;
      setState(() {
        _universities = values;
        _loadingUniversities = false;
        _universityLoadFailed = false;
        if (_selectedUniversity != null &&
            !_universities.contains(_selectedUniversity)) {
          _selectedUniversity = null;
        }
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _universities = const [];
        _loadingUniversities = false;
        _universityLoadFailed = true;
      });
    }
  }

  void _toggleMode(bool isSignUp) {
    if (_isSignUp == isSignUp) return;
    _modeController.reverse().then((_) {
      setState(() {
        _isSignUp = isSignUp;
        _selectedUniversity = null;
        _confirmPasswordController.clear();
      });
      _formKey.currentState?.reset();
      _modeController.forward();
    });
  }

  Future<void> _submit(AppStrings strings) async {
    if (_submitting) return;
    if (_isSignUp && (_loadingUniversities || _universities.isEmpty)) {
      AppNotification.show(
        context,
        message: _isAmharic
            ? strings.invalidUniversity
            : 'University choices are unavailable. Retry loading them first.',
        type: AppNotificationType.error,
      );
      return;
    }
    _emailController.text = _emailController.text.trim();
    if (!_formKey.currentState!.validate()) return;
    if (_isSignUp &&
        _passwordController.text != _confirmPasswordController.text) {
      AppNotification.show(
        context,
        message: _isAmharic ? 'የይለፍ ቃሎች አይዛመዱም።' : 'Passwords do not match.',
        type: AppNotificationType.error,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      if (_isSignUp) {
        final result = await BackendApi.instance.signUp(
          name: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          university: _selectedUniversity ?? '',
          password: _passwordController.text,
        );
        if (result.requiresConfirmation) {
          final email = _emailController.text.trim();
          await PendingVerificationStore.saveEmail(
            email,
            emailRequested: result.verificationEmailRequested,
          );
          _passwordController.clear();
          _confirmPasswordController.clear();
          if (!mounted) return;
          setState(() {
            _submitting = false;
            _obscurePassword = true;
          });
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              icon: Icon(
                result.verificationEmailRequested
                    ? Icons.mark_email_read_rounded
                    : Icons.info_outline_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 42,
              ),
              title: Text(
                result.verificationEmailRequested
                    ? 'Account created successfully!'
                    : 'Registration needs attention',
              ),
              content: Text(
                result.verificationEmailRequested
                    ? "Your Edu Ethiopia account has been created. We've requested a verification email for $email. Open the email and follow its confirmation link to activate your account. Check Spam or Junk if it is not in your inbox."
                    : "We couldn't confirm that a new verification email was requested for $email. If you already registered, sign in or reset your password. You can also try resending a confirmation email.",
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Open verification instructions'),
                ),
              ],
            ),
          );
          if (!mounted) return;
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => PendingVerificationScreen(
                email: email,
                emailRequestConfirmed: result.verificationEmailRequested,
                onBackToSignIn: () => Navigator.of(context).pop(),
                onSignedIn: (profile) {
                  Navigator.of(context).pop();
                  _showDashboard(profile);
                },
              ),
            ),
          );
          return;
        }
      }
      final profile = await BackendApi.instance.signIn(
        _emailController.text.trim(),
        _passwordController.text,
      );
      await LocalUserSessionStore.instance.write(profile);
      if (!mounted) return;
      setState(() => _submitting = false);
      slideFadePushReplacement<void>(
        context,
        (_) => DashboardScreen(
          isAmharic: _isAmharic,
          onLanguageChanged: widget.onLanguageChanged,
          onSignedOut: widget.onSignedOut,
          userName: profile.name,
          university: profile.university,
          userEmail: profile.email,
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      if (!_isSignUp &&
          error is BackendException &&
          error.statusCode == 403 &&
          error.message.toLowerCase().contains('confirm')) {
        final email = _emailController.text.trim();
        await PendingVerificationStore.saveEmail(email, emailRequested: false);
        if (!mounted) return;
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => PendingVerificationScreen(
              email: email,
              emailRequestConfirmed: false,
              initialMessage: 'Your email address has not been verified yet.',
              onBackToSignIn: () => Navigator.of(context).pop(),
              onSignedIn: (profile) {
                Navigator.of(context).pop();
                _showDashboard(profile);
              },
            ),
          ),
        );
        return;
      }
      AppNotification.show(
        context,
        message: BackendApi.instance.authErrorMessage(error),
        type: AppNotificationType.error,
      );
    }
  }

  void _showDashboard(LocalUserSession profile) {
    slideFadePushReplacement<void>(
      context,
      (_) => DashboardScreen(
        isAmharic: _isAmharic,
        onLanguageChanged: widget.onLanguageChanged,
        onSignedOut: widget.onSignedOut,
        userName: profile.name,
        university: profile.university,
        userEmail: profile.email,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: -30,
              right: -30,
              child:
                  Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.gold.withValues(alpha: 0.10),
                    ),
                  ).animate().scale(
                    delay: 300.ms,
                    duration: 1500.ms,
                    curve: Curves.easeInOut,
                    begin: const Offset(0.85, 0.85),
                    end: Offset.zero,
                  ),
            ),
            Positioned(
              bottom: -20,
              left: -20,
              child:
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.green.withValues(alpha: 0.08),
                    ),
                  ).animate().scale(
                    delay: 500.ms,
                    duration: 1500.ms,
                    curve: Curves.easeInOut,
                    begin: const Offset(0.85, 0.85),
                    end: Offset.zero,
                  ),
            ),
            Positioned(
              top: 10,
              left: 8,
              child: IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            Positioned(
              top: 10,
              right: 16,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ThemeToggle(),
                  const SizedBox(width: 10),
                  LanguageToggle(
                    isAmharic: _isAmharic,
                    onChanged: (value) {
                      setState(() => _isAmharic = value);
                      widget.onLanguageChanged?.call(value);
                    },
                  ),
                ],
              ),
            ),
            Positioned.fill(
              top: 58,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Reveal(
                            duration: 700,
                            delay: 100,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipOval(
                                  child: Image.asset(
                                    'assets/images/edu_ethiopia_logo.jpg',
                                    height: 44,
                                    width: 44,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Edu Ethiopia',
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Reveal(
                            duration: 700,
                            delay: 250,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _isSignUp
                                      ? strings.signupTitle
                                      : strings.loginTitle,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontWeight: FontWeight.w900,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _isSignUp
                                      ? strings.signupSubtitle
                                      : strings.loginSubtitle,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                        height: 1.4,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Login / Signup toggle with crossfade
                          Reveal(
                            duration: 600,
                            delay: 400,
                            child: FadeTransition(
                              opacity: _modeFade,
                              child: SegmentedButton<bool>(
                                segments: [
                                  ButtonSegment<bool>(
                                    value: false,
                                    label: Text(strings.loginTab),
                                    icon: const Icon(
                                      Icons.login_rounded,
                                      size: 18,
                                    ),
                                  ),
                                  ButtonSegment<bool>(
                                    value: true,
                                    label: Text(strings.signupTab),
                                    icon: const Icon(
                                      Icons.person_add_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ],
                                selected: {_isSignUp},
                                onSelectionChanged: (selection) =>
                                    _toggleMode(selection.first),
                                style: SegmentedButton.styleFrom(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .surface,
                                  foregroundColor: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  selectedBackgroundColor: AppColors.green,
                                  selectedForegroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          // Form card
                          Reveal(
                            duration: 700,
                            delay: 500,
                            child: AnimatedCard(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: 22,
                              padding: const EdgeInsets.all(20),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (_isSignUp) ...[
                                      _buildTextField(
                                        controller: _fullNameController,
                                        label: strings.fullName,
                                        icon: Icons.person_outline_rounded,
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().length < 2) {
                                            return strings.invalidName;
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 14),
                                      _buildUniversityDropdown(strings),
                                      const SizedBox(height: 14),
                                    ],
                                    _buildTextField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      label: strings.email,
                                      icon: Icons.email_outlined,
                                      autovalidateMode: _emailInteracted
                                          ? AutovalidateMode.onUserInteraction
                                          : AutovalidateMode.disabled,
                                      onChanged: (_) {
                                        if (!_emailInteracted) {
                                          setState(
                                            () => _emailInteracted = true,
                                          );
                                        }
                                      },
                                      validator: (value) {
                                        if (!RegExp(
                                          r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$',
                                        ).hasMatch(value?.trim() ?? '')) {
                                          return strings.invalidEmail;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                    _buildTextField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: _isSignUp
                                          ? TextInputAction.next
                                          : TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(strings),
                                      label: strings.password,
                                      icon: Icons.lock_outline_rounded,
                                      onChanged: (_) {
                                        setState(() {});
                                        _formKey.currentState?.validate();
                                      },
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return _isAmharic
                                              ? strings.invalidPassword
                                              : 'Enter your password.';
                                        }
                                        if (_isSignUp && value.length > 128) {
                                          return 'Use no more than 128 characters.';
                                        }
                                        if (_isSignUp &&
                                            !meetsStudentPasswordPolicy(
                                              value,
                                            )) {
                                          if (value.length < 8) {
                                            return 'Use at least 8 characters.';
                                          }
                                          if (!RegExp(r'\d').hasMatch(value)) {
                                            return 'Add at least one number.';
                                          }
                                          return 'Add at least one special character.';
                                        }
                                        return null;
                                      },
                                    ),
                                    if (_isSignUp) ...[
                                      const SizedBox(height: 8),
                                      _buildPasswordRequirements(),
                                    ],
                                    if (_isSignUp) ...[
                                      const SizedBox(height: 14),
                                      _buildTextField(
                                        controller: _confirmPasswordController,
                                        obscureText: true,
                                        label: _isAmharic
                                            ? 'የይለፍ ቃል ያረጋግጡ'
                                            : 'Confirm password',
                                        icon: Icons.lock_outline_rounded,
                                        validator: (value) =>
                                            value == null || value.isEmpty
                                            ? (_isAmharic
                                                  ? 'እባክዎ የይለፍ ቃሉን ያረጋግጡ'
                                                  : 'Please confirm your password')
                                            : value != _passwordController.text
                                            ? 'Passwords do not match.'
                                            : null,
                                      ),
                                    ],
                                    if (!_isSignUp) ...[
                                      const SizedBox(height: 12),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: MagneticTextButton(
                                          label: strings.forgotPassword,
                                          onPressed: () => Navigator.of(context)
                                              .push<void>(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      ForgotPasswordScreen(
                                                        initialEmail:
                                                            _emailController
                                                                .text,
                                                        isAmharic: _isAmharic,
                                                      ),
                                                ),
                                              ),
                                          color: AppColors.burgundy,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                    MagneticButton(
                                      onPressed: _submitting
                                          ? null
                                          : () => _submit(strings),
                                      backgroundColor: AppColors.green,
                                      foregroundColor: Colors.white,
                                      label: _submitting
                                          ? 'Just a moment...'
                                          : (_isSignUp
                                                ? strings.signupAction
                                                : strings.loginAction),
                                      height: 54,
                                      icon: _submitting
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 20,
                                            ),
                                      duration: 500,
                                      delay: 50,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Reveal(
                            duration: 600,
                            delay: 900,
                            child: MagneticTextButton(
                              label: _isSignUp
                                  ? strings.loginTab
                                  : strings.signupTab,
                              onPressed: () => _toggleMode(!_isSignUp),
                              color: AppColors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    void Function(String)? onFieldSubmitted,
    void Function(String)? onChanged,
    AutovalidateMode autovalidateMode = AutovalidateMode.onUserInteraction,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      onChanged: onChanged,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          icon,
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
        ),
        suffixIcon: suffixIcon,
      ),
      validator: validator,
      autovalidateMode: autovalidateMode,
    );
  }

  Widget _buildUniversityDropdown(AppStrings strings) {
    if (_loadingUniversities) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: strings.university,
          prefixIcon: const Icon(Icons.account_balance_outlined),
        ),
        child: const LinearProgressIndicator(),
      );
    }
    if (_universities.isEmpty) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: strings.university,
          prefixIcon: const Icon(Icons.account_balance_outlined),
        ),
        child: TextButton.icon(
          onPressed: _loadUniversities,
          icon: const Icon(Icons.refresh),
          label: Text(
            _universityLoadFailed
                ? 'Could not load universities. Tap to retry.'
                : 'No universities are available right now.',
          ),
        ),
      );
    }
    return FormField<String>(
      initialValue: _selectedUniversity,
      validator: (value) => value == null ? strings.invalidUniversity : null,
      builder: (field) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final selected = await showModalBottomSheet<String>(
            context: context,
            isScrollControlled: true,
            builder: (_) => _UniversityPicker(universities: _universities),
          );
          if (selected != null) {
            setState(() => _selectedUniversity = selected);
            field.didChange(selected);
          }
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: strings.university,
            prefixIcon: const Icon(Icons.account_balance_outlined),
            errorText: field.errorText,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _selectedUniversity ?? strings.universityHint,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.search_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordRequirements() {
    final password = _passwordController.text;
    final checks = <(String, bool)>[
      ('8 to 128 characters', password.length >= 8 && password.length <= 128),
      ('Contains a number', RegExp(r'\d').hasMatch(password)),
      ('Contains a special character', _hasSpecialCharacter(password)),
    ];
    final passed = checks.where((check) => check.$2).length;
    final strength = passed < 2
        ? 'Weak'
        : passed == 2
        ? 'Fair'
        : 'Strong';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Password strength: $strength',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        ...checks.map(
          (check) => Row(
            children: [
              Icon(
                check.$2 ? Icons.check_circle : Icons.cancel,
                size: 16,
                color: check.$2
                    ? Colors.green
                    : Theme.of(context).colorScheme.error,
              ),
              const SizedBox(width: 8),
              Text(check.$1, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  bool _hasSpecialCharacter(String value) =>
      hasStudentPasswordSpecialCharacter(value);
}

class _UniversityPicker extends StatefulWidget {
  const _UniversityPicker({required this.universities});
  final List<String> universities;
  @override
  State<_UniversityPicker> createState() => _UniversityPickerState();
}

class _UniversityPickerState extends State<_UniversityPicker> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final matches = widget.universities
        .where((name) => name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .7,
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search universities',
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: matches.isEmpty
                    ? const Center(child: Text('No matching universities.'))
                    : ListView.builder(
                        itemCount: matches.length,
                        itemBuilder: (_, index) => ListTile(
                          title: Text(matches[index]),
                          onTap: () => Navigator.pop(context, matches[index]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
