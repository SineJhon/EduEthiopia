import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/localization/app_strings.dart';
import '../../core/services/local_user_session_store.dart';
import '../../core/services/backend_api.dart';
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

  Future<String?> _showUniversityPicker() async {
    var query = '';
    var searchReset = 0;
    final selectedUniversity = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final colorScheme = Theme.of(context).colorScheme;
          final filteredUniversities = _universities
              .where(
                (university) => university.toLowerCase().contains(
                  query.trim().toLowerCase(),
                ),
              )
              .toList();

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: DraggableScrollableSheet(
              initialChildSize: 0.88,
              minChildSize: 0.55,
              maxChildSize: 0.96,
              expand: false,
              builder: (context, scrollController) => Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.35,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isAmharic
                                  ? 'ዩኒቨርሲቲ ይምረጡ'
                                  : 'Choose a university',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .closeButtonTooltip,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: TextField(
                        key: ValueKey(searchReset),
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        onChanged: (value) =>
                            setSheetState(() => query = value),
                        decoration: InputDecoration(
                          hintText: _isAmharic
                              ? 'ዩኒቨርሲቲ ፈልግ'
                              : 'Search universities',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: _isAmharic ? 'አጽዳ' : 'Clear search',
                                  onPressed: () {
                                    setSheetState(() {
                                      query = '';
                                      searchReset++;
                                    });
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.55),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${filteredUniversities.length} ${_isAmharic ? 'ዩኒቨርሲቲዎች' : 'universities'}',
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: filteredUniversities.isEmpty
                          ? Center(
                              child: Text(
                                _isAmharic
                                    ? 'ምንም ዩኒቨርሲቲ አልተገኘም'
                                    : 'No universities found',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                              itemCount: filteredUniversities.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 4),
                              itemBuilder: (context, index) {
                                final university = filteredUniversities[index];
                                final isSelected =
                                    university == _selectedUniversity;
                                return Material(
                                  color: isSelected
                                      ? colorScheme.primaryContainer.withValues(
                                          alpha: 0.55,
                                        )
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () =>
                                        Navigator.of(sheetContext)
                                            .pop(university),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 15,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              university,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: isSelected
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                                color: colorScheme.onSurface,
                                              ),
                                            ),
                                          ),
                                          if (isSelected)
                                            Icon(
                                              Icons.check_circle_rounded,
                                              color: colorScheme.primary,
                                              size: 21,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    return selectedUniversity;
  }

  Future<void> _save() async {
    if (!mounted) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final profile = <String, String?>{
      'name': _nameController.text.trim().isEmpty
          ? null
          : _nameController.text.trim(),
      'university': _selectedUniversity,
      'email': _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
    };
    try {
      final updated = await BackendApi.instance.updateProfile(
        name: profile['name'] ?? '',
        university: profile['university'] ?? '',
      );
      await LocalUserSessionStore.instance.write(updated);
    } on Exception {
      if (!mounted) return;
      setState(() => _saving = false);
      AppNotification.show(
        context,
        message: _isAmharic
            ? 'መገለጫዎን ማስቀመጥ አልተቻለም።'
            : 'Could not save your profile on this device.',
        type: AppNotificationType.error,
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _editMode = false;
    });
    Navigator.of(context).pop(profile);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.pageBackground,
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
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF173B2C) : AppColors.primary,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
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
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/edu_ethiopia_logo.jpg',
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.school_rounded,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),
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

              const SizedBox(height: 24),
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
        padding: const EdgeInsets.symmetric(horizontal: 20),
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
      padding: const EdgeInsets.symmetric(horizontal: 20),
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
                FormField<String>(
                  initialValue: _selectedUniversity,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return strings.invalidUniversity;
                    }
                    return null;
                  },
                  builder: (field) => InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final university = await _showUniversityPicker();
                      if (university == null || !mounted) return;
                      _selectedUniversity = university;
                      field.didChange(university);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          Icons.account_balance_outlined,
                          color: colorScheme.primary.withValues(alpha: 0.8),
                          size: 20,
                        ),
                        suffixIcon: const Icon(Icons.expand_more_rounded),
                        errorText: field.errorText,
                      ),
                      child: Text(
                        _selectedUniversity ?? strings.universityHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _selectedUniversity == null
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: _selectedUniversity == null
                              ? FontWeight.w400
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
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
              enabled: false,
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
              enabled: false,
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
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: colorScheme.primary, size: 23),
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
    this.enabled = true,
    this.validator,
    this.animateDelay = 0,
  });

  final String label;
  final String original;
  final TextEditingController controller;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool enabled;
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
          enabled: enabled,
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
