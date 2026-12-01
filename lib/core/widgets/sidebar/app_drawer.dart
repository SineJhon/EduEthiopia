import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/about/about_us_screen.dart';
import '../../../features/profile/edit_profile_screen.dart';
import '../../../features/settings/settings_screen.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({
    required this.isAmharic,
    required this.strings,
    required this.userName,
    required this.university,
    required this.userEmail,
    required this.onLanguageChanged,
    required this.onThemeChanged,
    required this.onSignOut,
    required this.onProfileUpdated,
    required this.onClose,
    super.key,
  });

  final bool isAmharic;
  final AppStrings strings;
  final String? userName;
  final String? university;
  final String? userEmail;
  final ValueChanged<bool> onLanguageChanged;
  final VoidCallback onThemeChanged;
  final VoidCallback onSignOut;
  final ValueChanged<Map<String, String?>> onProfileUpdated;
  final VoidCallback onClose;

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  int _selectedIndex = 0;

  Future<void> _navigateTo(BuildContext context, int index) async {
    setState(() => _selectedIndex = index);
    final navigator = Navigator.of(context);
    final onProfileUpdated = widget.onProfileUpdated;
    navigator.pop();

    switch (index) {
      case 0:
        break;
      case 1:
        final updatedProfile = await navigator.push<Map<String, String?>>(
          MaterialPageRoute(
            builder: (_) => EditProfileScreen(
              isAmharic: widget.isAmharic,
              onLanguageChanged: widget.onLanguageChanged,
              userName: widget.userName,
              university: widget.university,
              userEmail: widget.userEmail,
            ),
          ),
        );
        if (updatedProfile != null) onProfileUpdated(updatedProfile);
      case 2:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AboutUsScreen(
              isAmharic: widget.isAmharic,
              onLanguageChanged: widget.onLanguageChanged,
            ),
          ),
        );
      case 3:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SettingsScreen(
              isAmharic: widget.isAmharic,
              onLanguageChanged: widget.onLanguageChanged,
              onSignOut: widget.onSignOut,
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    final displayName = (widget.userName?.trim().isNotEmpty ?? false)
        ? widget.userName!.trim()
        : (widget.isAmharic ? 'ተማሪ' : 'Student');
    final displayUniversity = (widget.university?.trim().isNotEmpty ?? false)
        ? widget.university!.trim()
        : (widget.isAmharic ? 'ዩኒቨርሲቲ' : 'University');

    return Drawer(
      width: width < 360 ? width * 0.9 : 280,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              color: colorScheme.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/edu_ethiopia_logo.jpg',
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.strings.brand,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${widget.strings.appVersion} ${widget.strings.versionOne}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: widget.onClose,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        color: Colors.white,
                        splashRadius: 16,
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints.tightFor(
                          width: 32,
                          height: 32,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          shape: const CircleBorder(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                displayUniversity,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 10.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ── Navigation ──────────────────────────────────────────
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _DrawerTile(
                    index: 0,
                    selected: _selectedIndex == 0,
                    icon: Icons.school_rounded,
                    title: widget.strings.studyHub,
                    subtitle: widget.isAmharic
                        ? 'ሞጁሎች፣ ማስታወሻዎችና ፈተናዎች'
                        : 'Modules, notes, and exams',
                    onTap: () => _navigateTo(context, 0),
                  ),
                  _DrawerTile(
                    index: 1,
                    selected: _selectedIndex == 1,
                    icon: Icons.person_rounded,
                    title: widget.strings.editProfile,
                    subtitle: widget.isAmharic
                        ? 'የተማሪ መረጃዎችን ይለወጥ'
                        : 'Edit your profile information',
                    onTap: () => _navigateTo(context, 1),
                  ),
                  _DrawerTile(
                    index: 2,
                    selected: _selectedIndex == 2,
                    icon: Icons.info_rounded,
                    title: widget.strings.aboutUs,
                    subtitle: widget.isAmharic
                        ? 'ስለ Edu Ethiopia'
                        : 'About this app',
                    onTap: () => _navigateTo(context, 2),
                  ),
                  _DrawerTile(
                    index: 3,
                    selected: _selectedIndex == 3,
                    icon: Icons.settings_rounded,
                    title: widget.strings.settings,
                    subtitle: widget.isAmharic ? 'ቅንብሮች' : 'App settings',
                    onTap: () => _navigateTo(context, 3),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ── Sign out ────────────────────────────────────────────
            _DrawerTile(
              index: 6,
              selected: false,
              icon: Icons.logout_rounded,
              title: widget.strings.signOut,
              subtitle: 'Sign out of your account',
              iconColor: AppColors.burgundy,
              titleColor: AppColors.burgundy,
              onTap: widget.onSignOut,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.index,
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor,
    this.titleColor,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? iconColor;
  final Color? titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveIconColor =
        iconColor ??
        (selected ? colorScheme.primary : colorScheme.onSurfaceVariant);
    final effectiveTitleColor =
        titleColor ?? (selected ? colorScheme.primary : colorScheme.onSurface);
    final tileColor = selected
        ? colorScheme.primaryContainer.withValues(alpha: 0.35)
        : Colors.transparent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: tileColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 3,
          ),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selected
                  ? colorScheme.primary
                  : effectiveIconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: selected ? colorScheme.onPrimary : effectiveIconColor,
              size: 20,
            ),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: effectiveTitleColor,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
            ),
          ),
          selected: selected,
          selectedTileColor: Colors.transparent,
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          dense: false,
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: (index * 50).ms);
  }
}
