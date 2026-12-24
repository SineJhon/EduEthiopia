import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import '../../core/localization/app_strings.dart';
import '../../core/services/local_user_session_store.dart';
import '../../core/services/backend_api.dart';
import 'pending_verification_screen.dart';
import 'forgot_password_screen.dart';
import 'password_requirements_checklist.dart';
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
  bool _obscureConfirmPassword = true;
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
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAmharic != widget.isAmharic) {
      _isAmharic = widget.isAmharic;
    }
  }

  bool get _canSubmitSignUp =>
      meetsStudentPasswordPolicy(_passwordController.text) &&
      _passwordController.text == _confirmPasswordController.text;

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
    if (_isSignUp && !_canSubmitSignUp) return;
    if (_isSignUp && (_loadingUniversities || _universities.isEmpty)) {
      AppNotification.show(
        context,
        message: strings.universitiesUnavailable,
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
        message: strings.passwordsDoNotMatch,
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
            _obscureConfirmPassword = true;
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
                    ? strings.accountCreatedTitle
                    : strings.registrationAttentionTitle,
              ),
              content: Text(
                result.verificationEmailRequested
                    ? strings.accountCreatedBody(email)
                    : strings.accountNotRequestedBody(email),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(strings.openVerificationInstructions),
                ),
              ],
            ),
          );
          if (!mounted) return;
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => PendingVerificationScreen(
                email: email,
                isAmharic: _isAmharic,
                onLanguageChanged: (value) {
                  setState(() => _isAmharic = value);
                  widget.onLanguageChanged?.call(value);
                },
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
              isAmharic: _isAmharic,
              onLanguageChanged: (value) {
                setState(() => _isAmharic = value);
                widget.onLanguageChanged?.call(value);
              },
              emailRequestConfirmed: false,
              initialMessage: strings.emailNotVerifiedNotice,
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
      final isUnauthorized =
          !_isSignUp && error is BackendException && error.statusCode == 401;
      AppNotification.show(
        context,
        message: BackendApi.instance.authErrorMessage(
          error,
          isAmharic: _isAmharic,
        ),
        type: AppNotificationType.error,
        duration: isUnauthorized
            ? const Duration(seconds: 6)
            : const Duration(seconds: 4),
        actionLabel: isUnauthorized ? strings.signupTab : null,
        onAction: isUnauthorized ? () => _toggleMode(true) : null,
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

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    colorScheme.surface,
                    Color.alphaBlend(
                      AppColors.green.withValues(alpha: 0.08),
                      colorScheme.surface,
                    ),
                  ]
                : [
                    Color.alphaBlend(
                      AppColors.green.withValues(alpha: 0.05),
                      colorScheme.surface,
                    ),
                    colorScheme.surface,
                  ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -60,
                right: -50,
                child: IgnorePointer(
                  child: Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.gold.withValues(alpha: 0.16),
                          AppColors.gold.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -60,
                left: -50,
                child: IgnorePointer(
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.green.withValues(alpha: 0.14),
                          AppColors.green.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: strings.backTooltip,
                          onPressed: () => Navigator.of(context).maybePop(),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                colorScheme.surfaceContainerHighest.withValues(
                                  alpha: 0.55,
                                ),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const Spacer(),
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
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          physics: const BouncingScrollPhysics(),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Reveal(
                                  duration: 600,
                                  delay: 80,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const BrandLogo(
                                        size: 62,
                                        borderWidth: 2,
                                        animateOnLoad: false,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Edu Ethiopia',
                                        style: TextStyle(
                                          color: colorScheme.onSurface,
                                          fontSize: 16,
                                          letterSpacing: 0.2,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Reveal(
                                  duration: 600,
                                  delay: 180,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 260),
                                    child: Column(
                                      key: ValueKey(_isSignUp),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _isSignUp
                                              ? strings.signupTitle
                                              : strings.loginTitle,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.headlineSmall
                                              ?.copyWith(
                                                color: colorScheme.onSurface,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: -0.3,
                                              ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _isSignUp
                                              ? strings.signupSubtitle
                                              : strings.loginSubtitle,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                                height: 1.4,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                // Login / Signup pill switcher
                                Reveal(
                                  duration: 550,
                                  delay: 260,
                                  child: FadeTransition(
                                    opacity: _modeFade,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: colorScheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.7),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: colorScheme.outlineVariant
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: _AuthModeTab(
                                              label: strings.loginTab,
                                              icon: Icons.login_rounded,
                                              selected: !_isSignUp,
                                              onTap: () => _toggleMode(false),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: _AuthModeTab(
                                              label: strings.signupTab,
                                              icon: Icons.person_add_rounded,
                                              selected: _isSignUp,
                                              onTap: () => _toggleMode(true),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Form card
                                Reveal(
                                  duration: 600,
                                  delay: 340,
                                  child: AnimatedCard(
                                    color: colorScheme.surface,
                                    borderRadius: 24,
                                    elevation: isDark ? 2 : 6,
                                    padding: const EdgeInsets.all(22),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant
                                          .withValues(alpha: 0.7),
                                    ),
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
                                            ? strings.showPasswordTooltip
                                            : strings.hidePasswordTooltip,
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
                                          return strings.enterPasswordPrompt;
                                        }
                                        if (_isSignUp &&
                                            !meetsStudentPasswordPolicy(
                                              value,
                                            )) {
                                          return strings.passwordPolicyError;
                                        }
                                        return null;
                                      },
                                    ),
                                    if (_isSignUp) ...[
                                      const SizedBox(height: 10),
                                      PasswordRequirementsChecklist(
                                        password: _passwordController.text,
                                        isAmharic: _isAmharic,
                                      ),
                                      const SizedBox(height: 14),
                                      _buildTextField(
                                        controller: _confirmPasswordController,
                                        obscureText: _obscureConfirmPassword,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) =>
                                            _submit(strings),
                                        onChanged: (_) {
                                          setState(() {});
                                          _formKey.currentState?.validate();
                                        },
                                        label: strings.confirmPasswordLabel,
                                        icon: Icons.lock_outline_rounded,
                                        suffixIcon: IconButton(
                                          tooltip: _obscureConfirmPassword
                                              ? strings.showPasswordTooltip
                                              : strings.hidePasswordTooltip,
                                          onPressed: () => setState(
                                            () => _obscureConfirmPassword =
                                                !_obscureConfirmPassword,
                                          ),
                                          icon: Icon(
                                            _obscureConfirmPassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                        ),
                                        validator: (value) =>
                                            value == null || value.isEmpty
                                            ? strings.confirmPasswordPrompt
                                            : value != _passwordController.text
                                            ? strings.passwordsDoNotMatch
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
                                                        onLanguageChanged: (value) {
                                                          setState(
                                                            () => _isAmharic =
                                                                value,
                                                          );
                                                          widget
                                                              .onLanguageChanged
                                                              ?.call(value);
                                                        },
                                                      ),
                                                ),
                                              ),
                                          color: AppColors.burgundy,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                    MagneticButton(
                                      onPressed: _submitting ||
                                              (_isSignUp && !_canSubmitSignUp)
                                          ? null
                                          : () => _submit(strings),
                                      backgroundColor: AppColors.green,
                                      foregroundColor: Colors.white,
                                      label: _submitting
                                          ? strings.submittingWait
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
                                const SizedBox(height: 16),
                                Reveal(
                                  duration: 500,
                                  delay: 420,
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
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
    String? errorText,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      filled: true,
      fillColor: colorScheme.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      prefixIcon: Icon(
        icon,
        color: colorScheme.primary.withValues(alpha: 0.85),
      ),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.green, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.error, width: 1.8),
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
      decoration: _fieldDecoration(
        label: label,
        icon: icon,
        suffixIcon: suffixIcon,
      ),
      validator: validator,
      autovalidateMode: autovalidateMode,
    );
  }

  Widget _buildUniversityDropdown(AppStrings strings) {
    final colorScheme = Theme.of(context).colorScheme;
    if (_loadingUniversities) {
      return InputDecorator(
        decoration: _fieldDecoration(
          label: strings.university,
          icon: Icons.account_balance_outlined,
        ),
        child: const LinearProgressIndicator(),
      );
    }
    if (_universities.isEmpty) {
      return InputDecorator(
        decoration: _fieldDecoration(
          label: strings.university,
          icon: Icons.account_balance_outlined,
        ),
        child: TextButton.icon(
          onPressed: _loadUniversities,
          icon: const Icon(Icons.refresh),
          label: Text(
            _universityLoadFailed
                ? strings.universitiesLoadFailed
                : strings.noUniversitiesAvailable,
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
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            builder: (_) => _UniversityPicker(
              universities: _universities,
              selectedUniversity: _selectedUniversity,
              isAmharic: _isAmharic,
            ),
          );
          if (selected != null) {
            setState(() => _selectedUniversity = selected);
            field.didChange(selected);
          }
        },
        child: InputDecorator(
          decoration: _fieldDecoration(
            label: strings.university,
            icon: Icons.account_balance_outlined,
            errorText: field.errorText,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _selectedUniversity ?? strings.universityHint,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _selectedUniversity == null
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _AuthModeTab extends StatelessWidget {
  const _AuthModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.green : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.green.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: selected
                        ? Colors.white
                        : colorScheme.onSurfaceVariant,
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

class _UniversityPicker extends StatefulWidget {
  const _UniversityPicker({
    required this.universities,
    required this.selectedUniversity,
    required this.isAmharic,
  });
  final List<String> universities;
  final String? selectedUniversity;
  final bool isAmharic;
  @override
  State<_UniversityPicker> createState() => _UniversityPickerState();
}

class _UniversityPickerState extends State<_UniversityPicker> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(widget.isAmharic);
    final colorScheme = Theme.of(context).colorScheme;
    final matches = widget.universities
        .where((name) => name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .7,
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: strings.searchUniversitiesHint,
                  filled: true,
                  fillColor: colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: matches.isEmpty
                    ? Center(child: Text(strings.noMatchingUniversities))
                    : ListView.separated(
                        itemCount: matches.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        itemBuilder: (_, index) {
                          final university = matches[index];
                          final isSelected =
                              university == widget.selectedUniversity;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: Icon(
                              Icons.school_outlined,
                              color: isSelected
                                  ? AppColors.green
                                  : colorScheme.onSurfaceVariant,
                            ),
                            title: Text(
                              university,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.green,
                                  )
                                : null,
                            onTap: () => Navigator.pop(context, university),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
