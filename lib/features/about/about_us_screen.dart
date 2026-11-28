import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/design/app_typography.dart';
import '../../core/widgets/theme_toggle.dart';

class AboutUsScreen extends StatefulWidget {
  const AboutUsScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;

  @override
  State<AboutUsScreen> createState() => _AboutUsScreenState();
}

class _AboutUsScreenState extends State<AboutUsScreen> {
  late bool _isAmharic;

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: strings.aboutUs,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          strings.aboutUs,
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
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF173B2C) : const Color(0xFF176246),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 44,
                      ),
                    ).animate().scale(delay: 100.ms),
                    const SizedBox(height: 20),
                    Text(
                      strings.brand,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isAmharic
                          ? 'የየትምህርት መረጃ ለወደበር ሁኔታ'
                          : 'Empowering Ethiopian Students',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      strings.versionOne,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isAmharic ? 'ስለ ድረስ ድረስ' : 'About Edu Ethiopia',
                      style: AppTypography.headlineMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ).animate().fadeIn(delay: 150.ms),
                    const SizedBox(height: 12),
                    Text(
                      _isAmharic
                          ? 'Edu Ethiopia የየትምህርት ስራ ነው የሚያደረግበት የኢትዮጵያ ተማሪዎች ለተማሪዎች። የሞጁሎች፣ ማስታወሻዎች፣ ቪዲዮዎችና ፈተናዎች አንድ መስመር ውስጥ ይገኛሉ።'
                          : 'Edu Ethiopia is a learning platform built for Ethiopian students. '
                              'It brings modules, course notes, videos, and exams into one place '
                              'to support your academic journey — from freshman through pre-engineering.',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 15,
                        height: 1.6,
                      ),
                    ).animate().fadeIn(delay: 250.ms),
                    const SizedBox(height: 36),
                    _FeatureItem(
                      icon: Icons.library_books_rounded,
                      title: _isAmharic ? 'የትምህርቶች ሞጁሎች' : 'Study Modules',
                      subtitle: _isAmharic
                          ? 'ለፍሬሽማን እና ፕሪ-ኢንጂነሪንግ ትምህርቶች'
                          : 'Freshman and pre-engineering courses',
                    ).animate().fadeIn(delay: 350.ms),
                    _FeatureItem(
                      icon: Icons.note_rounded,
                      title: _isAmharic ? 'መረጃ እና ማስታወሻዎች' : 'Notes & Chapters',
                      subtitle: _isAmharic
                          ? 'የኮርስ ማስታወሻዎች እና ምዕራፎች'
                          : 'Course notes and chapter materials',
                    ).animate().fadeIn(delay: 450.ms),
                    _FeatureItem(
                      icon: Icons.play_circle_rounded,
                      title: _isAmharic ? 'ቪዲዮ ጥቅሶች' : 'Video Lessons',
                      subtitle: _isAmharic ? 'የትምህርት ቪዲዮ ይዘቢያዎች' : 'Video lesson playlists',
                    ).animate().fadeIn(delay: 550.ms),
                    _FeatureItem(
                      icon: Icons.quiz_rounded,
                      title: _isAmharic ? 'ፈተናዎችና ጥያቄዎች' : 'Exams & Quizzes',
                      subtitle: _isAmharic
                          ? 'ሚድ፣ ፍጻሜ እና COC ፈተናዎች'
                          : 'Mid, Final, and COC exams',
                    ).animate().fadeIn(delay: 650.ms),
                    const SizedBox(height: 40),
                    _ContactItem(
                      icon: Icons.email_rounded,
                      title: 'support@eduethiopia.app',
                      onTap: () {},
                    ).animate().fadeIn(delay: 750.ms),
                    _ContactItem(
                      icon: Icons.language_rounded,
                      title: 'Visit our website',
                      onTap: () {},
                    ).animate().fadeIn(delay: 850.ms),
                    const SizedBox(height: 40),
                    _Footer(
                      isAmharic: _isAmharic,
                    ).animate().fadeIn(delay: 950.ms),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactItem extends StatelessWidget {
  const _ContactItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.isAmharic});

  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Divider(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        const SizedBox(height: 16),
        Text(
          '© 2026 Edu Ethiopia. All rights reserved.',
          style: TextStyle(
            fontSize: 12,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isAmharic ? 'በፍጥነት በኢትዮጵያ ውስጥ ተፈጥሯል' : 'Built with care in Ethiopia',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

