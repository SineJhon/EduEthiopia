import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import 'package:path_provider/path_provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/local_user_session_store.dart';
import '../../core/services/backend_api.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import '../../core/widgets/sidebar/app_drawer.dart';
import '../../core/widgets/animated/page_transition.dart';
import '../auth/ai/ai_assistant_screen.dart';
import '../modules/learning_module_screen.dart';
import '../roadmap/screens/roadmap_screen.dart';
import '../gpa_calculator/gpa_calculator_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.userName,
    this.university,
    this.userEmail,
    this.onSignedOut,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final String? userName;
  final String? university;
  final String? userEmail;
  final ValueChanged<BuildContext>? onSignedOut;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late bool _isAmharic = widget.isAmharic;
  String _selectedCategory = 'Freshman';
  late String? _userName = widget.userName;
  late String? _university = widget.university;
  late String? _userEmail = widget.userEmail;

  static const _categories = ['Freshman', 'Pre-Engineering', 'Others'];

  static const _lastModuleFileName = 'eduethiopia_last_module.json';

  Future<File> get _lastModuleFile async => File(
    '${(await getApplicationDocumentsDirectory()).path}/$_lastModuleFileName',
  );

  Future<void> _saveLastModule(
    LearningModule module, {
    String? category,
    String? subject,
    String? unitId,
  }) async {
    final savedCategory = category ?? _selectedCategory;
    try {
      final file = await _lastModuleFile;
      await file.writeAsString(
        jsonEncode({
          'hasActivity': true,
          'module': module.name,
          'category': savedCategory,
          'subject': subject,
          'unitId': unitId,
        }),
      );
    } on Exception {
      // Navigation should still work when local storage is unavailable.
    }
  }

  Future<void> _continueLastModule() async {
    try {
      final file = await _lastModuleFile;
      if (!await file.exists()) {
        _showNothingSavedMessage();
        return;
      }
      final saved =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      // Ignore entries written by the old empty-state fallback, which opened
      // Modules and persisted it as if the user had studied there.
      if (saved['hasActivity'] != true) {
        _showNothingSavedMessage();
        return;
      }
      final moduleName = saved['module'] as String?;
      final category = saved['category'] as String?;
      final matchingModules = LearningModule.values.where(
        (module) => module.name == moduleName,
      );
      if (matchingModules.isEmpty) {
        _showNothingSavedMessage();
        return;
      }
      if (category != null && _categories.contains(category)) {
        setState(() => _selectedCategory = category);
      }
      _openModule(
        matchingModules.first,
        subject: saved['subject'] as String?,
        unitId: saved['unitId'] as String?,
      );
    } on FormatException {
      _showNothingSavedMessage();
    } on Exception {
      _showNothingSavedMessage();
    } on TypeError {
      _showNothingSavedMessage();
    }
  }

  void _showNothingSavedMessage() {
    final message = _isAmharic
        ? 'የተቀመጠ ትምህርት አልተገኘም።'
        : 'Nothing was saved yet. Start learning to save your progress.';
    AppNotification.show(
      context,
      message: message,
      type: AppNotificationType.info,
    );
  }

  String get _categoryLabel {
    if (!_isAmharic) return _selectedCategory;
    switch (_selectedCategory) {
      case 'Pre-Engineering':
        return 'ፕሪ-ኢንጂነሪንግ';
      case 'Others':
        return 'ሌሎች';
      default:
        return 'ፍሬሽማን';
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).scaffoldBackgroundColor
          : const Color(0xFFEEF3EE),
      key: _scaffoldKey,
      drawer: AppDrawer(
        isAmharic: _isAmharic,
        strings: strings,
        userName: _userName,
        university: _university,
        userEmail: _userEmail,
        onLanguageChanged: (value) => widget.onLanguageChanged?.call(value),
        onThemeChanged: AppThemeController.toggle,
        onSignOut: _signOut,
        onProfileUpdated: (data) {
          setState(() {
            _userName = data['name'];
            _university = data['university'];
            _userEmail = data['email'];
          });
          LocalUserSessionStore.instance
              .updateProfile(
                name: data['name'],
                university: data['university'],
                email: data['email'],
              )
              .catchError((_) {});
        },
        onClose: () => _scaffoldKey.currentState?.closeDrawer(),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.26),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          tooltip: strings.aiAssistant,
          onPressed: _openAiAssistant,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 4,
          focusElevation: 5,
          hoverElevation: 5,
          icon: const Icon(Icons.auto_awesome_rounded, size: 22),
          label: Text(strings.aiAssistant),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 290,
                      color: const Color(0xFF0B8D5B).withValues(alpha: 0.68),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(height: 72, color: colorScheme.surface),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: ClipPath(
                      clipper: _DashboardWhiteArcClipper(),
                      child: Container(height: 290, color: colorScheme.surface),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: _ProfileBadge(
                          categoryLabel: _categoryLabel,
                          categories: _categories,
                          isAmharic: _isAmharic,
                          onMenuTap: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                          onCategoryChanged: (category) {
                            setState(() => _selectedCategory = category);
                          },
                          onLanguageChanged: (value) {
                            setState(() => _isAmharic = value);
                            widget.onLanguageChanged?.call(value);
                          },
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 106, 16, 0),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: _StudyPassCard(
                          isAmharic: _isAmharic,
                          category: _selectedCategory,
                          categoryLabel: _categoryLabel,
                          userName: _userName,
                          university: _university,
                          onContinue: _continueLastModule,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 34, 16, 100),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: _CategoryGrid(
                      isAmharic: _isAmharic,
                      category: _selectedCategory,
                      onModuleTap: _openModule,
                      onLanguageChanged: (value) {
                        setState(() => _isAmharic = value);
                        widget.onLanguageChanged?.call(value);
                      },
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

  Future<void> _signOut() async {
    try {
      await BackendApi.instance.signOut();
    } on Exception {
      // Still allow the user to leave the dashboard if local storage fails.
    }
    if (!mounted) return;
    final onSignedOut = widget.onSignedOut;
    if (onSignedOut != null) {
      onSignedOut(context);
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _openModule(LearningModule module, {String? subject, String? unitId}) {
    _saveLastModule(module, subject: subject, unitId: unitId);
    slideFadePush<void>(
      context,
      (_) => LearningModuleScreen(
        module: module,
        isAmharic: _isAmharic,
        category: _selectedCategory,
        resumeSubject: subject,
        resumeUnitId: unitId,
        onLocationChanged: (location) => _saveLastModule(
          module,
          category: location['category'],
          subject: location['subject'],
          unitId: location['unitId'],
        ),
        onLanguageChanged: (value) {
          setState(() => _isAmharic = value);
          widget.onLanguageChanged?.call(value);
        },
      ),
    );
  }

  void _openAiAssistant() {
    slideFadePush<void>(
      context,
      (_) => AiAssistantScreen(
        isAmharic: _isAmharic,
        onLanguageChanged: (value) {
          setState(() => _isAmharic = value);
          widget.onLanguageChanged?.call(value);
        },
      ),
    );
  }
}

String _localizedCategory(String category, bool isAmharic) {
  if (!isAmharic) return category;
  switch (category) {
    case 'Pre-Engineering':
      return 'ፕሪ-ኢንጂነሪንግ';
    case 'Others':
      return 'ሌሎች';
    default:
      return 'ፍሬሽማን';
  }
}

class _DashboardWhiteArcClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, size.height - 8)
    ..cubicTo(
      size.width * 0.09,
      size.height - 110,
      size.width * 0.91,
      size.height - 110,
      size.width,
      size.height - 8,
    )
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({
    required this.categoryLabel,
    required this.categories,
    required this.isAmharic,
    required this.onMenuTap,
    required this.onCategoryChanged,
    required this.onLanguageChanged,
  });

  final String categoryLabel;
  final List<String> categories;
  final bool isAmharic;
  final VoidCallback onMenuTap;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<bool> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final headerForeground = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : AppColors.primaryText;

    return Row(
      children: [
        IconButton(
          tooltip: isAmharic ? 'ምናሌ' : 'Menu',
          onPressed: onMenuTap,
          style: IconButton.styleFrom(foregroundColor: headerForeground),
          icon: const Icon(Icons.menu_rounded),
        ),
        CircleAvatar(
          radius: 22,
          backgroundColor: colorScheme.primaryContainer,
          child: ClipOval(
            child: Image.asset(
              'assets/images/edu_ethiopia_logo.jpg',
              width: 44,
              height: 44,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Edu Ethiopia',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: headerForeground,
            ),
          ),
        ),
        ThemeToggle(foregroundColor: headerForeground),
        LanguageToggle(
          compact: true,
          isAmharic: isAmharic,
          onChanged: onLanguageChanged,
        ),
        const SizedBox(width: 4),
        PopupMenuButton<String>(
          tooltip: categoryLabel,
          position: PopupMenuPosition.under,
          constraints: const BoxConstraints(minWidth: 220, maxWidth: 220),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 10,
          color: colorScheme.surface,
          onOpened: () {},
          onSelected: onCategoryChanged,
          itemBuilder: (context) => categories.map((category) {
            final selected =
                categoryLabel == _localizedCategory(category, isAmharic) ||
                (category == 'Freshman' && categoryLabel == 'Freshman');
            final label = _localizedCategory(category, isAmharic);
            final description = isAmharic
                ? (category == 'Freshman'
                      ? 'የመጀመሪያ ዓመት ኮርሶች'
                      : category == 'Pre-Engineering'
                      ? 'የኢንጂነሪንግ ዝግጅት'
                      : 'ተጨማሪ የጥናት አማራጮች')
                : (category == 'Freshman'
                      ? 'First-year courses'
                      : category == 'Pre-Engineering'
                      ? 'Engineering preparation'
                      : 'Additional study areas');

            return PopupMenuItem<String>(
              value: category,
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: selected
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      category == 'Freshman'
                          ? Icons.school_rounded
                          : category == 'Pre-Engineering'
                          ? Icons.construction_rounded
                          : Icons.account_balance_rounded,
                      size: 19,
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                ],
              ),
            );
          }).toList(),
          child: Container(
            constraints: const BoxConstraints(
              minWidth: 112,
              maxWidth: 112,
              minHeight: 44,
              maxHeight: 44,
            ),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.28),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    categoryLabel == 'Pre-Engineering' ||
                            categoryLabel == 'ፕሪ-ኢንጂነሪንግ'
                        ? Icons.construction_rounded
                        : categoryLabel == 'Others' || categoryLabel == 'ሌሎች'
                        ? Icons.account_balance_rounded
                        : Icons.school_rounded,
                    size: 16,
                    color: colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    categoryLabel == 'Freshman'
                        ? (isAmharic ? 'ፍሬሽማን' : 'Freshman')
                        : categoryLabel == 'Pre-Engineering'
                        ? (isAmharic ? 'ፕሪ-ኢንጂነሪንግ' : 'Pre-Eng.')
                        : (isAmharic ? 'ሌሎች' : 'Others'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 17,
                  color: colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StudyPassCard extends StatelessWidget {
  const _StudyPassCard({
    required this.isAmharic,
    required this.category,
    required this.categoryLabel,
    this.userName,
    this.university,
    required this.onContinue,
  });

  final bool isAmharic;
  final String category;
  final String categoryLabel;
  final String? userName;
  final String? university;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayName = (userName?.trim().isNotEmpty ?? false)
        ? userName!.trim()
        : (isAmharic ? 'ተማሪ' : 'Student');
    final displayUniversity = (university?.trim().isNotEmpty ?? false)
        ? university!.trim()
        : (isAmharic ? 'ዩኒቨርሲቲ' : 'University');

    return Semantics(
      container: true,
      label: isAmharic
          ? '$displayName፣ $displayUniversity፣ $categoryLabel'
          : '$displayName, $displayUniversity, $categoryLabel',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.18),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.10),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF46534A), Color(0xFF354139)]
                    : const [Color(0xFF16714C), Color(0xFF075638)],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: 0.46,
                      heightFactor: 1,
                      child: Opacity(
                        opacity: isDark ? 0.55 : 0.50,
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.transparent, Colors.black],
                            stops: [0.0, 0.42],
                          ).createShader(bounds),
                          blendMode: BlendMode.dstIn,
                          child: Image.asset(
                            'assets/images/profile_study_graduation.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.centerRight,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -64,
                  right: -36,
                  child: Container(
                    width: 168,
                    height: 168,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.07),
                        width: 22,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -95,
                  right: 58,
                  child: Container(
                    width: 174,
                    height: 174,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE3AF16)
                            .withValues(alpha: isDark ? 0.07 : 0.11),
                        width: 24,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAmharic ? 'እንኳን ደህና መጡ' : 'WELCOME BACK',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 10,
                                    letterSpacing: 1.15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  displayName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 25,
                                    height: 1.08,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _ProfileInfoChip(
                            icon: Icons.school_rounded,
                            label: displayUniversity,
                          ),
                          _ProfileInfoChip(
                            icon: Icons.layers_rounded,
                            label: categoryLabel,
                            highlighted: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            color: isDark
                                ? const Color(0xFFC6C5B9)
                                : const Color(0xFFFFD978),
                            size: 21,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              isAmharic
                                  ? 'የዛሬ ጥናትዎን ይጀምሩ'
                                  : 'Start today’s study streak',
                              maxLines: 2,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _ProfileContinueButton(
                            isAmharic: isAmharic,
                            isDark: isDark,
                            onTap: onContinue,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileInfoChip extends StatelessWidget {
  const _ProfileInfoChip({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = highlighted
        ? (isDark ? AppColors.darkPrimary : const Color(0xFFFFE08A))
        : isDark
        ? const Color(0xFFA9C9ED)
        : Colors.white;
    return Container(
      constraints: const BoxConstraints(maxWidth: 220, minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: highlighted
            ? (isDark
                  ? AppColors.darkPrimary.withValues(alpha: 0.15)
                  : const Color(0xFFE3AF16).withValues(alpha: 0.17))
            : isDark
            ? const Color(0xFFA9C9ED).withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: foreground.withValues(
            alpha: highlighted || isDark ? 0.34 : 0.2,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileContinueButton extends StatelessWidget {
  const _ProfileContinueButton({
    required this.isAmharic,
    required this.isDark,
    required this.onTap,
  });

  final bool isAmharic;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final buttonColor = isDark
        ? const Color(0xFF9AD6AE)
        : const Color(0xFFE3AF16);
    final contentColor = isDark
        ? const Color(0xFF173326)
        : const Color(0xFF183D2F);
    return Semantics(
      button: true,
      label: isAmharic ? 'ከቆመበት ይቀጥሉ' : 'Continue where you left off',
      child: Material(
        color: buttonColor,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAmharic ? 'ይቀጥሉ' : 'Continue',
                  style: TextStyle(
                    color: contentColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: contentColor,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.isAmharic,
    required this.category,
    required this.onModuleTap,
    required this.onLanguageChanged,
  });

  final bool isAmharic;
  final String category;
  final void Function(LearningModule module) onModuleTap;
  final ValueChanged<bool> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final studyCards = [
      _StudyCardData(
        title: isAmharic ? 'የአውታር ሕጂ' : 'Mind Map',
        subtitle: isAmharic ? 'የትምህርቶችን መዋቅርያ' : 'Visualize study topics',
        icon: Icons.route_rounded,
        color: const Color(0xFF356B9A),
        onTap: () => slideFadePush<void>(
          context,
          (_) => RoadmapScreen(
            isAmharic: isAmharic,
            category: category,
            onLanguageChanged: onLanguageChanged,
          ),
        ),
      ),
      _StudyCardData(
        title: isAmharic ? 'ሞጁሎች' : 'Modules',
        subtitle: isAmharic ? '$category ኮርሶች' : '$category courses',
        icon: Icons.view_module_rounded,
        color: const Color(0xFF176246),
        onTap: () => onModuleTap(LearningModule.modules),
      ),
      _StudyCardData(
        title: isAmharic ? 'ማስታወሻዎች' : 'Notes',
        subtitle: isAmharic ? 'ኮርስ ማስታወሻዎች' : 'Course notes',
        icon: Icons.sticky_note_2_rounded,
        color: const Color(0xFF8E2437),
        onTap: () => onModuleTap(LearningModule.notes),
      ),
      _StudyCardData(
        title: isAmharic ? 'ቪዲዮዎች' : 'Videos',
        subtitle: isAmharic ? 'የትምህርት ቪዲዮዎች' : 'Study videos',
        icon: Icons.video_library_rounded,
        color: const Color(0xFF176246),
        onTap: () => onModuleTap(LearningModule.videos),
      ),
    ];
    final mindMapCard = studyCards.removeAt(0);
    final examCards = [
      _StudyCardData(
        title: isAmharic ? 'ልምምድ ጥያቄዎች' : 'Practice Questions',
        subtitle: isAmharic ? 'የተለማመዱ ጥያቄዎች' : 'Practice and review',
        icon: Icons.quiz_rounded,
        color: const Color(0xFF79508E),
        onTap: () => onModuleTap(LearningModule.practice),
      ),
      _StudyCardData(
        title: isAmharic ? 'ሚድ ፈተናዎች' : 'Mid Exams',
        subtitle: isAmharic ? 'ጊዜያዊ ፈተናዎች' : 'Midterm exams',
        icon: Icons.edit_note_rounded,
        color: const Color(0xFF8E2437),
        onTap: () => onModuleTap(LearningModule.midExams),
      ),
      _StudyCardData(
        title: isAmharic ? 'ፍጻሜ ፈተናዎች' : 'Final Exams',
        subtitle: isAmharic ? 'የመጨረሻ ፈተናዎች' : 'Final exams',
        icon: Icons.fact_check_rounded,
        color: const Color(0xFF176246),
        onTap: () => onModuleTap(LearningModule.finalExams),
      ),
      _StudyCardData(
        title: isAmharic ? 'የCOC ፈተናዎች' : 'COC Exams',
        subtitle: isAmharic ? 'ጤና እና ሕግ' : 'Health and Law',
        icon: Icons.workspace_premium_rounded,
        color: const Color(0xFFA87800),
        onTap: () => onModuleTap(LearningModule.coc),
      ),
    ];
    final cocCard = examCards.removeLast();
    final studentToolCards = [
      _StudyCardData(
        title: isAmharic ? 'የጣፋጭ GPA' : 'GPA Calculator',
        subtitle: isAmharic ? 'የትምህርት ደረጃዎን ያስሉ' : 'Calculate your GPA',
        icon: Icons.calculate_rounded,
        color: const Color(0xFF79508E),
        onTap: () => slideFadePush<void>(
          context,
          (_) => GpaCalculatorScreen(
            isAmharic: isAmharic,
            onLanguageChanged: onLanguageChanged,
          ),
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final cardWidth = (constraints.maxWidth - spacing * 2) / 3;
        if (cardWidth <= 0) return const SizedBox.shrink();

        final allCards = [
          ...studyCards,
          ...examCards,
          mindMapCard,
          cocCard,
          ...studentToolCards,
        ];

        return _buildCardGrid(allCards, cardWidth, spacing);
      },
    );
  }

  Widget _buildCardGrid(
    List<_StudyCardData> cards,
    double cardWidth,
    double spacing, {
    bool horizontal = false,
  }) {
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: cards
          .map(
            (card) => SizedBox(
              width: cardWidth,
              height: horizontal ? 92 : 124,
              child: _StudyCard(
                data: card,
                horizontal: horizontal,
                compact: !horizontal,
              ),
            ),
          )
          .toList(),
    );
  }
}

class _StudyCardData {
  const _StudyCardData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _StudyCard extends StatefulWidget {
  const _StudyCard({
    required this.data,
    this.horizontal = false,
    this.compact = false,
  });

  final _StudyCardData data;
  final bool horizontal;
  final bool compact;

  @override
  State<_StudyCard> createState() => _StudyCardState();
}

class _StudyCardState extends State<_StudyCard> {
  bool _isPressed = false;

  _StudyCardData get data => widget.data;
  bool get horizontal => widget.horizontal;
  bool get compact => widget.compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(22);
    final shape = RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(
        color: isDark
            ? colorScheme.outlineVariant
            : colorScheme.outlineVariant.withValues(alpha: 0.75),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 3,
          right: 3,
          top: 5,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
          ),
        ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          left: 0,
          right: 0,
          top: _isPressed ? 5 : 0,
          bottom: _isPressed ? 1 : 12,
          child: Material(
            color: colorScheme.surface,
            elevation: _isPressed ? 0 : 2,
            shadowColor: Colors.black.withValues(alpha: 0.12),
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: data.onTap,
              onHighlightChanged: (pressed) {
                if (_isPressed != pressed) {
                  setState(() => _isPressed = pressed);
                }
              },
              borderRadius: radius,
              splashColor: data.color.withValues(alpha: 0.10),
              highlightColor: data.color.withValues(alpha: 0.05),
              child: Ink(
                decoration: BoxDecoration(
                  color: isDark
                      ? Color.lerp(colorScheme.surface, data.color, 0.075)!
                      : Colors.white,
                  borderRadius: radius,
                ),
                child: Padding(
                  padding: EdgeInsets.all(compact ? 10 : 14),
                  child: compact
                      ? Stack(
                          children: [
                            Align(
                              alignment: Alignment.topRight,
                              child: _buildArrow(context, isDark),
                            ),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildIcon(context, isDark),
                                  const SizedBox(height: 8),
                                  _buildLabels(colorScheme),
                                ],
                              ),
                            ),
                          ],
                        )
                      : horizontal
                      ? Row(
                          children: [
                            _buildIcon(context, isDark),
                            const SizedBox(width: 14),
                            Expanded(child: _buildLabels(colorScheme)),
                            const SizedBox(width: 10),
                            _buildArrow(context, isDark),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildIcon(context, isDark),
                                _buildArrow(context, isDark),
                              ],
                            ),
                            const Spacer(),
                            _buildLabels(colorScheme),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIcon(BuildContext context, bool isDark) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: compact ? 44 : 56,
      height: compact ? 44 : 56,
      decoration: BoxDecoration(
        color: isDark
            ? Color.lerp(colorScheme.surfaceContainer, data.color, 0.28)!
            : data.color.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(compact ? 15 : 19),
        border: Border.all(
          color: isDark
              ? data.color.withValues(alpha: 0.42)
              : data.color.withValues(alpha: 0.38),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.08),
            blurRadius: compact ? 6 : 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        data.icon,
        color: isDark
            ? Color.lerp(data.color, Colors.white, 0.42)!
            : data.color,
        size: compact ? 30 : 36,
      ),
    );
  }

  Widget _buildArrow(BuildContext context, bool isDark) {
    final colorScheme = Theme.of(context).colorScheme;
    final accentColor = isDark
        ? Color.lerp(data.color, Colors.white, 0.42)!
        : data.color;
    return Container(
      width: compact ? 20 : 34,
      height: compact ? 20 : 34,
      decoration: BoxDecoration(
        color: isDark
            ? Color.lerp(colorScheme.surfaceContainer, data.color, 0.16)!
            : data.color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.arrow_outward_rounded,
        color: accentColor,
        size: compact ? 13 : 19,
      ),
    );
  }

  Widget _buildLabels(ColorScheme colorScheme) => Column(
    crossAxisAlignment: compact
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        data.title,
        maxLines: compact ? 2 : 1,
        textAlign: compact ? TextAlign.center : TextAlign.start,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w900,
          fontSize: compact ? 14 : 17,
          height: 1.15,
          letterSpacing: -0.2,
        ),
      ),
      if (!compact) ...[
        const SizedBox(height: 5),
        Text(
          data.subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
      ],
    ],
  );
}

class _DashboardDrawer extends StatelessWidget {
  const _DashboardDrawer({required this.strings, required this.onSignOut});

  final AppStrings strings;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              color: AppColors.primary,
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 25,
                    backgroundImage: AssetImage(
                      'assets/images/edu_ethiopia_logo.jpg',
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    strings.brand,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_rounded),
              title: Text(strings.dashboardTitle),
              onTap: () => Navigator.of(context).pop(),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: Text(strings.profile),
              onTap: () => Navigator.of(context).pop(),
            ),
            const Spacer(),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                Icons.logout_rounded,
                color: Theme.of(context).colorScheme.tertiary,
              ),
              title: Text(strings.signOut),
              onTap: onSignOut,
            ),
          ],
        ),
      ),
    );
  }
}
