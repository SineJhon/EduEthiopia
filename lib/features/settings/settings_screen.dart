import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated/animated_widgets.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.onSignOut,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final VoidCallback? onSignOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _isAmharic = widget.isAmharic;
  bool _notifications = true;

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.settingsTitle,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          const ThemeToggle(),
          const SizedBox(width: 10),
          LanguageToggle(
            isAmharic: _isAmharic,
            onChanged: (value) {
              setState(() => _isAmharic = value);
              widget.onLanguageChanged?.call(value);
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          children: [
            Reveal(
              duration: 700,
              delay: 100,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.darkGreen,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.gold,
                        shape: BoxShape.circle,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/images/edu_ethiopia_logo.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.school_rounded,
                          color: AppColors.darkGreen,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.brand,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 26),
            ...[
              _SettingsTile(
                icon: Icons.language_rounded,
                iconColor: AppColors.green,
                title: strings.languageLabel,
                subtitle: strings.languageTooltip,
                trailing: LanguageToggle(
                  isAmharic: _isAmharic,
                  onChanged: (value) {
                    setState(() => _isAmharic = value);
                    widget.onLanguageChanged?.call(value);
                  },
                ),
                delay: 100,
              ),
              const SizedBox(height: 16),
              _SettingsTile(
                icon: Icons.dark_mode_rounded,
                iconColor: AppColors.burgundy,
                title: AppThemeController.isDark.value
                    ? 'Dark mode'
                    : 'Light mode',
                subtitle: 'Switch between themes',
                trailing: Switch.adaptive(
                  value: AppThemeController.isDark.value,
                  onChanged: (_) => AppThemeController.toggle(),
                  activeThumbColor: AppColors.green,
                ),
                delay: 200,
              ),
              const SizedBox(height: 16),
              _SettingsTile(
                icon: Icons.notifications_none_rounded,
                iconColor: AppColors.green,
                title: _isAmharic ? 'ማሳወቂያዎች' : 'Notifications',
                subtitle: 'Get study reminders',
                trailing: Switch.adaptive(
                  value: _notifications,
                  onChanged: (value) => setState(() => _notifications = value),
                  activeThumbColor: AppColors.green,
                ),
                delay: 300,
              ),
              const SizedBox(height: 30),
              _SettingsTile(
                icon: Icons.logout_rounded,
                iconColor: AppColors.burgundy,
                title: strings.signOut,
                subtitle: 'Sign out of your account',
                onTap:
                    widget.onSignOut ??
                    () =>
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                delay: 500,
              ),
              const SizedBox(height: 40),
            ].animate().fade(duration: 600.ms),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.delay = 0,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return AnimatedCard(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: 16,
      delay: delay,
      onTap: onTap,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant
                .withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        trailing: trailing,
      ),
    );
  }
}
