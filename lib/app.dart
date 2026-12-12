import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/services/local_user_session_store.dart';
import 'core/services/backend_api.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/password_recovery_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/welcome/welcome_screen.dart';

class EduEthiopiaApp extends StatefulWidget {
  const EduEthiopiaApp({super.key});

  @override
  State<EduEthiopiaApp> createState() => _EduEthiopiaAppState();
}

class _EduEthiopiaAppState extends State<EduEthiopiaApp> {
  bool _isAmharic = false;
  bool _loadingSession = true;
  LocalUserSession? _session;
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _appLinkSubscription;
  String? _recoveryTokenHash;
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    _appLinkSubscription = _appLinks.uriLinkStream.listen(_handleAppLink);
    _restoreSession();
  }

  void _handleAppLink(Uri uri) {
    if (uri.scheme != 'com.example.eduethiopia' || uri.host != 'auth') return;
    final tokenHash = uri.queryParameters['token_hash'];
    if (tokenHash == null || tokenHash.length < 20 || tokenHash.length > 2048) return;
    if (uri.path == '/recovery' && uri.queryParameters['type'] == 'recovery') {
      setState(() => _recoveryTokenHash = tokenHash);
      return;
    }
    if (uri.path == '/confirm' && uri.queryParameters['type'] == 'email') {
      unawaited(_confirmStudentEmail(tokenHash));
    }
  }

  Future<void> _confirmStudentEmail(String tokenHash) async {
    try {
      final message = await BackendApi.instance.confirmEmail(tokenHash);
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(content: Text(message)));
      });
    } on Exception catch (error) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(content: Text(error.toString())));
      });
    }
  }

  Future<void> _onPasswordUpdated() async {
    await LocalUserSessionStore.instance.signOut();
    if (!mounted) return;
    setState(() => _session = null);
  }

  void _finishRecovery() {
    setState(() => _recoveryTokenHash = null);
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
    if (!mounted) return;
    setState(() {
      _session = session?.isSignedIn == true ? session : null;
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
            scaffoldMessengerKey: _scaffoldMessengerKey,
            title: 'Edu Ethiopia',
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: _recoveryTokenHash != null
                ? PasswordRecoveryScreen(
                    tokenHash: _recoveryTokenHash!,
                    isAmharic: _isAmharic,
                    onPasswordUpdated: _onPasswordUpdated,
                    onContinue: _finishRecovery,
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
