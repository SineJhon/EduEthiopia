import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/services/local_user_session_store.dart';
import 'core/services/backend_api.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/password_recovery_screen.dart';
import 'features/auth/pending_verification_screen.dart';
import 'features/auth/email_confirmation_success_screen.dart';
import 'features/auth/recovery_link.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/welcome/welcome_screen.dart';

class EduEthiopiaApp extends StatefulWidget {
  const EduEthiopiaApp({super.key});

  @override
  State<EduEthiopiaApp> createState() => _EduEthiopiaAppState();
}

class _RecoveryLinkErrorScreen extends StatelessWidget {
  const _RecoveryLinkErrorScreen({
    required this.message,
    required this.onContinue,
  });

  final String message;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Password recovery')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.link_off_rounded,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 20),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onContinue,
                    child: const Text('Return to sign in'),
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

class _EduEthiopiaAppState extends State<EduEthiopiaApp> {
  bool _isAmharic = false;
  bool _loadingSession = true;
  LocalUserSession? _session;
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _appLinkSubscription;
  String? _recoveryAccessToken;
  bool _recoveryIsVerifying = false;
  String? _recoveryError;
  final _recoveryDeduplicator = RecoveryLinkDeduplicator();
  String? _pendingVerificationEmail;
  bool _pendingVerificationEmailRequested = true;
  bool _confirmationSucceeded = false;
  String? _confirmationError;
  String? _lastConfirmationToken;
  String? _signInPrefillEmail;
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    _appLinkSubscription = _appLinks.uriLinkStream.listen(_handleAppLink);
    unawaited(_readInitialLink());
    _restoreSession();
  }

  Future<void> _readInitialLink() async {
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) _handleAppLink(initial);
    } on Exception {
      // A missing or malformed launch link should not block app startup.
    }
  }

  void _handleAppLink(Uri uri) {
    if (uri.scheme != 'com.example.eduethiopia' || uri.host != 'auth') return;
    if (uri.path == '/signin') {
      unawaited(_openSignInFromConfirmation());
      return;
    }
    if (uri.path == '/recovery') {
      _handleRecoveryLink(uri);
      return;
    }
    if (uri.path == '/confirm') {
      final tokenHash = uri.queryParameters['token_hash'];
      if (uri.queryParameters['type'] != 'email' ||
          tokenHash == null ||
          tokenHash.length < 20 ||
          tokenHash.length > 2048) {
        setState(() {
          _confirmationError = 'This confirmation link is invalid.';
          _confirmationSucceeded = false;
        });
        return;
      }
      if (_lastConfirmationToken == tokenHash) return;
      _lastConfirmationToken = tokenHash;
      unawaited(_confirmStudentEmail(tokenHash));
    }
  }

  void _popToRootRoute() {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }

  void _handleRecoveryLink(Uri uri) {
    final recoveryLink = RecoveryLink.parse(uri);
    if (recoveryLink == null) return;
    final fingerprint = recoveryLink.fingerprint;
    if (fingerprint == null) {
      if (kDebugMode) {
        debugPrint(
          'Recovery deep link rejected locally: ${recoveryLink.failureReason?.name ?? 'unknown'}.',
        );
      }
      _setRecoveryError();
      _popToRootRoute();
      return;
    }
    if (!_recoveryDeduplicator.shouldProcess(fingerprint)) {
      if (kDebugMode) {
        debugPrint('Recovery deep link ignored: duplicate_recovery_link.');
      }
      _popToRootRoute();
      return;
    }
    _popToRootRoute();
    unawaited(_verifyRecoveryLink(tokenHash: recoveryLink.tokenHash));
  }

  void _setRecoveryError([
    String message = 'This recovery link is invalid or expired. Request a new password reset email and open its link on this device.',
  ]) {
    setState(() {
      _recoveryAccessToken = null;
      _recoveryIsVerifying = false;
      _recoveryError = message;
    });
  }

  Future<void> _verifyRecoveryLink({required String? tokenHash}) async {
    setState(() {
      _recoveryAccessToken = null;
      _recoveryError = null;
      _recoveryIsVerifying = true;
    });
    try {
      if (tokenHash == null) {
        _setRecoveryError();
        return;
      }
      final recoveryAccessToken = await BackendApi.instance.verifyPasswordReset(
        tokenHash,
      );
      if (!mounted) return;
      setState(() {
        _recoveryAccessToken = recoveryAccessToken;
        _recoveryIsVerifying = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      if (kDebugMode) {
        final detail = error is BackendException
            ? 'status=${error.statusCode} code=${error.code ?? 'none'}'
            : error.runtimeType.toString();
        debugPrint('Recovery OTP verification failed: $detail.');
      }
      _recoveryDeduplicator.reset();
      setState(() {
        _recoveryAccessToken = null;
        _recoveryIsVerifying = false;
        _recoveryError = BackendApi.instance.authErrorMessage(error);
      });
    }
  }

  Future<void> _openSignInFromConfirmation() async {
    final email = await PendingVerificationStore.readEmail();
    await PendingVerificationStore.clear();
    if (!mounted) return;
    setState(() {
      _signInPrefillEmail = email;
      _confirmationSucceeded = false;
      _confirmationError = null;
      _pendingVerificationEmail = null;
    });
    _popToRootRoute();
  }

  Future<void> _confirmStudentEmail(String tokenHash) async {
    try {
      final email = await PendingVerificationStore.readEmail();
      await BackendApi.instance.confirmEmail(tokenHash);
      if (!mounted) return;
      await PendingVerificationStore.clear();
      setState(() {
        _confirmationSucceeded = true;
        _confirmationError = null;
        _pendingVerificationEmail = null;
        _signInPrefillEmail = email;
      });
      _popToRootRoute();
    } on Exception catch (error) {
      if (!mounted) return;
      final pendingEmail = await PendingVerificationStore.readEmail();
      setState(() {
        _pendingVerificationEmail = pendingEmail;
        _confirmationError = BackendApi.instance.authErrorMessage(error);
        _confirmationSucceeded = false;
      });
      _popToRootRoute();
    }
  }

  Future<void> _onPasswordUpdated() async {
    await LocalUserSessionStore.instance.signOut();
    if (!mounted) return;
    setState(() => _session = null);
  }

  void _finishRecovery() {
    setState(() {
      _recoveryAccessToken = null;
      _recoveryError = null;
      _recoveryIsVerifying = false;
    });
  }

  @override
  void dispose() {
    unawaited(_appLinkSubscription?.cancel());
    super.dispose();
  }

  Future<void> _restoreSession() async {
    LocalUserSession? session;
    try {
      session = await BackendApi.instance.restore();
    } on Exception {
      await LocalUserSessionStore.instance.signOut();
    }
    final pendingEmail = await PendingVerificationStore.readEmail();
    final emailRequested =
        await PendingVerificationStore.readEmailRequestConfirmed();
    if (!mounted) return;
    setState(() {
      _session = session?.isSignedIn == true ? session : null;
      _pendingVerificationEmail = session == null ? pendingEmail : null;
      _pendingVerificationEmailRequested = emailRequested;
      _loadingSession = false;
    });
  }

  void _onSignedOut(BuildContext dashboardContext) {
    setState(() => _session = null);
    Navigator.of(dashboardContext).pushAndRemoveUntil<void>(
      MaterialPageRoute(
        builder: (_) => WelcomeScreen(
          isAmharic: _isAmharic,
          onLanguageChanged: (value) => setState(() => _isAmharic = value),
        ),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: ValueListenableBuilder<bool>(
        valueListenable: AppThemeController.isDark,
        builder: (context, isDark, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            navigatorKey: _navigatorKey,
            scaffoldMessengerKey: _scaffoldMessengerKey,
            title: 'Edu Ethiopia',
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: _recoveryIsVerifying
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : _recoveryAccessToken != null
                ? PasswordRecoveryScreen(
                    recoveryAccessToken: _recoveryAccessToken!,
                    isAmharic: _isAmharic,
                    onPasswordUpdated: _onPasswordUpdated,
                    onContinue: _finishRecovery,
                  )
                : _recoveryError != null
                ? _RecoveryLinkErrorScreen(
                    message: _recoveryError!,
                    onContinue: _finishRecovery,
                  )
                : _confirmationSucceeded
                ? EmailConfirmationSuccessScreen(
                    onSignIn: () =>
                        setState(() => _confirmationSucceeded = false),
                  )
                : (_pendingVerificationEmail != null ||
                          _confirmationError != null) &&
                      !_loadingSession
                ? PendingVerificationScreen(
                    email: _pendingVerificationEmail ?? '',
                    emailRequestConfirmed: _pendingVerificationEmailRequested,
                    initialMessage: _confirmationError,
                    onBackToSignIn: () => setState(() {
                      _signInPrefillEmail = _pendingVerificationEmail;
                      _pendingVerificationEmail = null;
                      _confirmationError = null;
                    }),
                    onSignedIn: (profile) => setState(() {
                      _session = profile;
                      _pendingVerificationEmail = null;
                    }),
                  )
                : _loadingSession
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : _session != null
                ? DashboardScreen(
                    isAmharic: _isAmharic,
                    userName: _session!.name,
                    university: _session!.university,
                    userEmail: _session!.email,
                    onLanguageChanged: (value) =>
                        setState(() => _isAmharic = value),
                    onSignedOut: _onSignedOut,
                  )
                : WelcomeScreen(
                    isAmharic: _isAmharic,
                    initialEmail: _signInPrefillEmail,
                    onLanguageChanged: (value) =>
                        setState(() => _isAmharic = value),
                    onSignedOut: _onSignedOut,
                  ),
          );
        },
      ),
    );
  }
}
