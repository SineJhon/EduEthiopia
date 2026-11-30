import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/design/app_typography.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    this.userName,
    this.university,
    this.userEmail,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final String? userName;
  final String? university;
  final String? userEmail;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _universityController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  late bool _isAmharic;
  bool _saving = false;
  bool _editMode = false;
  String? _selectedUniversity;

  // Store original values to show comparison
  String? _originalName;
  String? _originalUniversity;
  String? _originalEmail;

  static const _universities = [
    'Addis Ababa Science and Technology University',
    'Addis Ababa University',
    'Adama Science and Technology University',
    'Adigrat University',
    'Aksum University',
    'Ambo University',
    'Arba Minch University',
    'Arsi University',
    'Assosa University',
    'Bahir Dar University',
    'Bonga University',
    'Borena University',
    'Bule Hora University',
    'Debark University',
    'Debre Berhan University',
    'Debre Markos University',
    'Debre Tabor University',
    'Dembi Dolo University',
    'Dilla University',
    'Dire Dawa University',
    'Gambella University',
    'Haramaya University',
    'Hawassa University',
    'Injibara University',
    'Jigjiga University',
    'Jinka University',
    'Jimma University',
    'Kebri Dehar University',
    'Madda Walabu University',
    'Mekdela Amba University',
    'Mekelle University',
    'Mettu University',
    'Mizan-Tepi University',
    'Oda Bultum University',
    'Raya University',
    'Samara University',
    'Selale University',
    'University of Gondar',
    'Wachamo University',
    'Woldia University',
    'Wolaita Sodo University',
    'Wolkite University',
    'Wollega University',
    'Wollo University',
    'Werabe University',
  ];

  @override
  void initState() {
    super.initState();
    _isAmharic = widget.isAmharic;
    _originalName = widget.userName;
    _originalUniversity = widget.university;
    _originalEmail = widget.userEmail;

    _nameController = TextEditingController(text: widget.userName ?? '');
    _universityController = TextEditingController(
      text: widget.university ?? '',
    );
    _selectedUniversity = _universities.contains(widget.university)
        ? widget.university
        : null;
    _emailController = TextEditingController(text: widget.userEmail ?? '');
    _passwordController = TextEditingController();
  }

  @override
  void didUpdateWidget(covariant EditProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editMode) {
      if (oldWidget.userName != widget.userName) {
        _nameController.text = widget.userName ?? '';
        _originalName = widget.userName;
      }
      if (oldWidget.university != widget.university) {
        _universityController.text = widget.university ?? '';
        _originalUniversity = widget.university;
      }
      if (oldWidget.userEmail != widget.userEmail) {
        _emailController.text = widget.userEmail ?? '';
        _originalEmail = widget.userEmail;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _universityController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toggleEditMode() {
    if (!mounted) return;
    setState(() => _editMode = !_editMode);
    if (_editMode) {
      _nameController.text = widget.userName ?? '';
      _universityController.text = widget.university ?? '';
      _selectedUniversity = _universities.contains(widget.university)
          ? widget.university
          : null;
      _emailController.text = widget.userEmail ?? '';
      _passwordController.clear();
    } else {
      _nameController.text = widget.userName ?? '';
      _universityController.text = widget.university ?? '';
      _selectedUniversity = _universities.contains(widget.university)
          ? widget.university
          : null;
      _emailController.text = widget.userEmail ?? '';
      _passwordController.clear();
    }
  }

  void _save() {
    if (!mounted) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _editMode = false;
      });
      if (mounted) {
        Navigator.of(context).pop({
          'name': _nameController.text.trim().isEmpty
              ? null
              : _nameController.text.trim(),
          'university':
              _selectedUniversity ??
              (_universityController.text.trim().isEmpty
                  ? null
                  : _universityController.text.trim()),
          'email': _emailController.text.trim().isEmpty
              ? null
              : _emailController.text.trim(),
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: strings.profile,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          strings.editProfile,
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
                  color: isDark
                      ? const Color(0xFF173B2C)
                      : const Color(0xFF176246),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: Colors.white,
                        size: 44,
                      ),
                    ).animate().scale(delay: 100.ms),
                    const SizedBox(height: 16),
                    Text(
                      strings.brand,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      strings.editProfile,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              _buildContent(strings, colorScheme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(AppStrings strings, ColorScheme colorScheme) {
    if (!_editMode) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.currentValue,
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.primary,
                letterSpacing: 1.2,
                fontSize: 11,
              ),
            ).animate().fadeIn(delay: 150.ms),
            const SizedBox(height: 20),
            _InfoCard(
              icon: Icons.person_outline_rounded,
              label: strings.fullName,
              value: _originalName ?? 'Not set',
              animateDelay: 200,
            ),
            const SizedBox(height: 14),
            _InfoCard(
              icon: Icons.account_balance_outlined,
              label: strings.university,
              value: _originalUniversity ?? 'Not set',
              animateDelay: 300,
            ),
            const SizedBox(height: 14),
            _InfoCard(
              icon: Icons.email_outlined,
              label: strings.email,
              value: _originalEmail ?? 'Not set',
              animateDelay: 400,
            ),
            const SizedBox(height: 14),
            _InfoCard(
              icon: Icons.lock_outline_rounded,
              label: strings.password,
              value: '••••••••',
              animateDelay: 500,
            ),
            const SizedBox(height: 30),
            SizedBox(
              height: 52,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _toggleEditMode,
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: Text(
                  strings.editProfile,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 600.ms),
            const SizedBox(height: 24),
          ],
        ),
      );
    } else {
      return _buildEditMode(strings, colorScheme);
    }
  }

  Widget _buildEditMode(AppStrings strings, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  strings.newValue,
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                    letterSpacing: 1.2,
                    fontSize: 11,
                  ),
                ),
                TextButton(
                  onPressed: _toggleEditMode,
                  child: Text(strings.cancel),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _EditFieldRow(
              label: strings.fullName,
              original: _originalName ?? '',
              controller: _nameController,
              icon: Icons.person_outline_rounded,
              validator: (value) {
                if (value == null || value.trim().length < 2) {
                  return strings.invalidName;
                }
                return null;
              },
              animateDelay: 200,
            ),
            const SizedBox(height: 18),
            // University dropdown
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      strings.university,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        (_originalUniversity ?? '').isNotEmpty
                            ? _originalUniversity!
                            : '—',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedUniversity,
                  isExpanded: true,
                  menuMaxHeight: 260,
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.account_balance_outlined,
                      color: colorScheme.primary.withValues(alpha: 0.8),
                      size: 20,
                    ),
                  ),
                  hint: Text(strings.universityHint),
                  items: _universities
                      .map(
                        (university) => DropdownMenuItem(
                          value: university,
                          child: Text(
                            university,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _selectedUniversity = value),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return strings.invalidUniversity;
                    }
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            _EditFieldRow(
              label: strings.email,
              original: _originalEmail ?? '',
              controller: _emailController,
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || !value.contains('@')) {
                  return strings.invalidEmail;
                }
                return null;
              },
              animateDelay: 400,
            ),
            const SizedBox(height: 18),
            _EditFieldRow(
              label: strings.password,
              original: '••••••••',
              controller: _passwordController,
              icon: Icons.lock_outline_rounded,
              obscureText: true,
              validator: (value) {
                if (value != null && value.isNotEmpty && value.length < 8) {
                  return strings.invalidPassword;
                }
                return null;
              },
              animateDelay: 500,
            ),
            const SizedBox(height: 30),
            SizedBox(
              height: 56,
              width: double.infinity,
              child: _SaveButton(
                onPressed: _saving ? null : _save,
                label: _saving ? 'Saving...' : strings.saveChanges,
              ),
            ).animate().fadeIn(delay: 600.ms),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    this.animateDelay = 0,
  });

  final IconData icon;
  final String label;
  final String value;
  final int animateDelay;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: animateDelay.ms);
  }
}

class _EditFieldRow extends StatelessWidget {
  const _EditFieldRow({
    required this.label,
    required this.original,
    required this.controller,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.validator,
    this.animateDelay = 0,
  });

  final String label;
  final String original;
  final TextEditingController controller;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;
  final int animateDelay;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                original.isEmpty ? '—' : original,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          validator: validator,
          style: TextStyle(color: colorScheme.onSurface),
          decoration: InputDecoration(
            prefixIcon: Icon(
              icon,
              color: colorScheme.primary.withValues(alpha: 0.8),
              size: 20,
            ),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms, delay: animateDelay.ms);
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.onPressed, required this.label});

  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_rounded, size: 20),
          const SizedBox(width: 10),
          Text(label),
        ],
      ),
    );
  }
}
