import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/services/local_user_session_store.dart';
import 'core/theme/app_theme.dart';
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

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final session = await LocalUserSessionStore.instance.read();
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
            title: 'Edu Ethiopia',
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: _loadingSession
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
