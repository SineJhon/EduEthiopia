import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/widgets/app_notification.dart';

import '../../core/course_catalog.dart';
import '../../core/design/app_dimensions.dart';
import '../../core/design/app_typography.dart';
import '../../core/design/category_config.dart';
import '../../core/design/reusable_widgets.dart';
import '../../core/final_exam_catalog.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/backend_api.dart';
import '../../core/mid_exam_catalog.dart';
import '../../core/security/screen_capture_protection.dart';
import '../../core/study_notes_catalog.dart';
import '../access/access_lock_ui.dart';
import '../../core/widgets/animated/page_transition.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import 'communicative_english_notes_screen.dart';
import 'pdf_reader_screen.dart';
import 'practice/quiz_data.dart';
import 'practice/unit_selection_screen.dart';
import 'study_knowledge_base.dart';

enum LearningModule {
  modules,
  notes,
  videos,
  practice,
  midExams,
  finalExams,
  coc,
}

class LearningModuleScreen extends StatefulWidget {
  const LearningModuleScreen({
    required this.module,
    this.isAmharic = false,
    this.category = 'Freshman',
    this.resumeSubject,
    this.resumeUnitId,
    this.onLocationChanged,
    this.onLanguageChanged,
    super.key,
  });

  final LearningModule module;
  final bool isAmharic;
  final String category;
  final String? resumeSubject;
  final String? resumeUnitId;
  final ValueChanged<Map<String, String?>>? onLocationChanged;
  final ValueChanged<bool>? onLanguageChanged;

  @override
  State<LearningModuleScreen> createState() => _LearningModuleScreenState();
}

class _LearningModuleScreenState extends State<LearningModuleScreen> {
  late bool _isAmharic = widget.isAmharic;
  late String _categoryName = widget.category;
  String? _selectedNoteSubject;
  String? _selectedResourceSubject;
  final TextEditingController _subjectSearchController =
      TextEditingController();
  String _subjectQuery = '';
  List<String> _finalExamFiles = const [];
  bool _isLoadingFinalExams = false;
  String? _finalExamLoadError;
  bool _hasPaidAccess = false;

  static const _categories = ['Freshman', 'Pre-Engineering', 'Others'];

  @override
  void dispose() {
    _subjectSearchController.dispose();
    super.dispose();
  }

  Future<void> _openRoadmapUnitNote() async {
    if (!mounted) return;
    final subject = widget.resumeSubject!;
    final noteUnits = StudyNotesCatalog.unitsFor(
      _categoryName,
      subject,
    ).where((unit) => unit.id == widget.resumeUnitId).toList(growable: false);
    final noteUnit = noteUnits.isEmpty ? null : noteUnits.first;
    final note = noteUnit != null && noteUnit.resourceTitles.isNotEmpty
        ? noteUnit.resourceTitles.first
        : null;
    final additionalNotes = StudyNotesCatalog.filesFor(_categoryName, subject)
        .where((file) => file != StudyNotesCatalog.integratedNotesTitle)
        .toList(growable: false);
    final firstExampleNote = additionalNotes.length > 1
        ? additionalNotes.first
        : null;
    final isFreeRoadmapNote =
        note == StudyNotesCatalog.integratedNotesTitle ||
        (note != null && note == firstExampleNote);
    var allowed = isFreeRoadmapNote;
    if (!allowed) {
      try {
        allowed = await BackendApi.instance.canAccess(
          department: _categoryName,
          subject: subject,
          contentType: 'notes',
        );
      } on Exception {
        // Fail closed if the server cannot confirm access.
      }
    }
    if (!mounted) return;
    if (!allowed) {
      showAccessRequestSheet(
        context,
        title: 'Unlock everything',
        isAmharic: _isAmharic,
        onLanguageChanged: (value) {
          setState(() => _isAmharic = value);
          widget.onLanguageChanged?.call(value);
        },
      );
      return;
    }
    if (noteUnit != null && noteUnit.resourceTitles.isNotEmpty) {
      final note = noteUnit.resourceTitles.first;
      final assetPath = _noteAsset(note);
      if (assetPath == null) return;
      slideFadePushReplacement<void>(
        context,
        (_) => PdfReaderScreen(
          title: note,
          assetPath: assetPath,
          showDownload: false,
        ),
      );
      return;
    }

    const structuredPrefix = 'structured_';
    final unitId = widget.resumeUnitId!;
    if (!unitId.startsWith(structuredPrefix)) return;
    final structuredUnitId = unitId.substring(structuredPrefix.length);
    final unitIndex = quizUnitsForSubject(subject)
        .indexWhere((unit) => unit.unitId == structuredUnitId);
    if (unitIndex < 0) return;
    slideFadePushReplacement<void>(
      context,
      (_) => FocusedStudyNoteScreen(
        assetPath: StudyKnowledgeBase.notesAssetForSubject(subject),
        appBarTitle: subject,
        unitIndex: unitIndex,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.module != LearningModule.modules) {
      unawaited(_refreshPaidAccess());
    }
    if (widget.module == LearningModule.notes) {
      _selectedNoteSubject = widget.resumeSubject;
      if (widget.resumeSubject != null && widget.resumeUnitId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_openRoadmapUnitNote());
        });
      }
    } else if (widget.module == LearningModule.modules ||
        widget.module == LearningModule.videos ||
        widget.module == LearningModule.midExams ||
        widget.module == LearningModule.finalExams) {
      _selectedResourceSubject = widget.resumeSubject;
      if (widget.module == LearningModule.finalExams &&
          widget.resumeSubject != null) {
        _isLoadingFinalExams = true;
        unawaited(_loadFinalExamFiles(widget.category, widget.resumeSubject!));
      }
    }
    if (widget.module == LearningModule.practice &&
        widget.resumeSubject != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _openPracticeResume(),
      );
    }
  }

  Future<void> _refreshPaidAccess() async {
    try {
      final entitlements = await BackendApi.instance.entitlements();
      if (!mounted) return;
      setState(
        () => _hasPaidAccess = entitlements.any(
          (entitlement) =>
              entitlement['department'] == '*' &&
              entitlement['subject'] == '*' &&
              entitlement['content_type'] == '*',
        ),
      );
    } on Exception {
      if (!mounted) return;
      setState(() => _hasPaidAccess = false);
    }
  }

  Future<void> _openPracticeResume() async {
    if (!mounted) return;
    await _refreshPaidAccess();
    if (!mounted) return;
    final units = quizUnitsForSubject(widget.resumeSubject!);
    final isFirstUnit =
        units.isNotEmpty && widget.resumeUnitId == units.first.unitId;
    var allowed = _hasPaidAccess || isFirstUnit;
    if (!allowed) {
      try {
        allowed = await BackendApi.instance.canAccess(
          department: _categoryName,
          subject: widget.resumeSubject!,
          contentType: 'practice',
        );
      } on Exception {
        // Fail closed if the server cannot confirm a paid entitlement.
      }
    }
    if (!mounted) return;
    if (!allowed) {
      showAccessRequestSheet(
        context,
        title: widget.resumeSubject!,
        isAmharic: _isAmharic,
        onLanguageChanged: (value) {
          setState(() => _isAmharic = value);
          widget.onLanguageChanged?.call(value);
        },
      );
      return;
    }
    slideFadePush<void>(
      context,
      (_) => UnitSelectionScreen(
        subject: widget.resumeSubject!,
        isAmharic: _isAmharic,
        hasPaidAccess: _hasPaidAccess,
        initialUnitId: widget.resumeUnitId,
        onUnitSelected: (unitId) => widget.onLocationChanged?.call({
          'category': _categoryName,
          'subject': widget.resumeSubject,
          'unitId': unitId,
        }),
      ),
    );
  }

  Future<void> _loadFinalExamFiles(String department, String subject) async {
    try {
      final files = await FinalExamCatalog.filesFor(department, subject);
      if (!mounted ||
          _categoryName != department ||
          _selectedResourceSubject != subject) {
        return;
      }
      setState(() {
        _finalExamFiles = files;
        _isLoadingFinalExams = false;
      });
    } on Exception catch (error, stackTrace) {
      _reportFinalExamLoadError(department, subject, error, stackTrace);
    } on FlutterError catch (error, stackTrace) {
      _reportFinalExamLoadError(department, subject, error, stackTrace);
    }
  }

  void _reportFinalExamLoadError(
    String department,
    String subject,
    Object error,
    StackTrace stackTrace,
  ) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'final exam catalog',
        context: ErrorDescription(
          'while loading final exam assets for $department / $subject',
        ),
      ),
    );
    if (!mounted ||
        _categoryName != department ||
        _selectedResourceSubject != subject) {
      return;
    }
    setState(() {
      _finalExamLoadError = error.toString();
      _isLoadingFinalExams = false;
    });
  }

  LearningCategory get _category {
    switch (widget.module) {
      case LearningModule.modules:
        return LearningCategories.modules;
      case LearningModule.notes:
        return LearningCategories.notes;
      case LearningModule.videos:
        return LearningCategories.videos;
      case LearningModule.practice:
      case LearningModule.midExams:
      case LearningModule.finalExams:
      case LearningModule.coc:
        return LearningCategories.exams;
    }
  }

  String _title(AppStrings strings) {
    switch (widget.module) {
      case LearningModule.modules:
        return strings.modules;
      case LearningModule.notes:
        return strings.notes;
      case LearningModule.videos:
        return strings.videos;
      case LearningModule.practice:
        return _isAmharic ? 'ልምምድ ጥያቄዎች' : 'Practice Questions';
      case LearningModule.midExams:
        return _isAmharic ? 'ሚድ ፈተናዎች' : 'Mid Exams';
      case LearningModule.finalExams:
        return _isAmharic ? 'ፍጻሜ ፈተናዎች' : 'Final Exams';
      case LearningModule.coc:
        return strings.cocExams;
    }
  }

  void _openCocPractice(String subject, String displayTitle) {
    widget.onLocationChanged?.call({
      'category': _categoryName,
      'subject': subject,
      'unitId': null,
    });
    if (subject == 'Physical Fitness' || subject == 'Moral and Civics') {
      slideFadePush<void>(
        context,
        (_) => _CocEmptyAreaScreen(title: displayTitle, isAmharic: _isAmharic),
      );
      return;
    }
    slideFadePush<void>(
      context,
      (_) => UnitSelectionScreen(
        subject: subject,
        displayTitle: displayTitle,
        isAmharic: _isAmharic,
        onUnitSelected: (unitId) => widget.onLocationChanged?.call({
          'category': _categoryName,
          'subject': subject,
          'unitId': unitId,
        }),
      ),
    );
  }

  List<String> _items() {
    if (widget.module == LearningModule.coc) return const [];
    return courseSubjectsForDepartment(_categoryName);
  }

  List<String> _noteFiles() {
    final subject = _selectedNoteSubject;
    if (subject == null) return const [];
    return StudyNotesCatalog.filesFor(_categoryName, subject);
  }

  bool _isNoteItemFree(String item) {
    if (_selectedNoteSubject == null) return true;
    if (item == StudyNotesCatalog.integratedNotesTitle) return true;
    final additionalNotes = _noteFiles()
        .where((file) => file != StudyNotesCatalog.integratedNotesTitle)
        .toList(growable: false);
    return additionalNotes.length > 1 && item == additionalNotes.first;
  }

  bool _isMidExamItemFree(String item) {
    if (_selectedResourceSubject == null) return true;
    final examTitles = MidExamCatalog.filesFor(
      _categoryName,
      _selectedResourceSubject!,
    ).map(MidExamCatalog.titleFor).toList(growable: false);
    return examTitles.isNotEmpty && item == examTitles.first;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_isAmharic);
    final selectedSubject = _selectedNoteSubject ?? _selectedResourceSubject;
    final title = selectedSubject ?? _title(strings);
    final moduleItems = widget.module == LearningModule.notes
        ? (_selectedNoteSubject == null ? _items() : _noteFiles())
        : widget.module == LearningModule.midExams &&
              _selectedResourceSubject != null
        ? MidExamCatalog.filesFor(
            _categoryName,
            _selectedResourceSubject!,
          ).map(MidExamCatalog.titleFor).toList(growable: false)
        : widget.module == LearningModule.finalExams &&
              _selectedResourceSubject != null
        ? _finalExamFiles.map(FinalExamCatalog.titleFor).toList(growable: false)
        : widget.module == LearningModule.modules &&
              _selectedResourceSubject != null
        ? (_modulePdfAsset(_selectedResourceSubject!) == null
              ? const <String>[]
              : [_selectedResourceSubject!])
        : widget.module == LearningModule.videos &&
              _selectedResourceSubject != null
        ? const <String>[]
        : _items();
    final items =
        widget.module == LearningModule.notes && widget.resumeUnitId != null
        ? moduleItems
              .where((item) => item != 'Integrated Study Notes')
              .toList(growable: false)
        : moduleItems;
    final isBrowsingSubjects =
        selectedSubject == null && widget.module != LearningModule.coc;
    final visibleItems = isBrowsingSubjects && _subjectQuery.trim().isNotEmpty
        ? items
              .where(
                (item) => item.toLowerCase().contains(
                  _subjectQuery.trim().toLowerCase(),
                ),
              )
              .toList(growable: false)
        : items;
    final category = _category;
    final protectScreen = {
      LearningModule.practice,
      LearningModule.midExams,
      LearningModule.finalExams,
      LearningModule.coc,
    }.contains(widget.module);

    return ScreenCaptureProtection(
      enabled: protectScreen,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          leading:
              (widget.module == LearningModule.notes &&
                      _selectedNoteSubject != null) ||
                  (widget.module == LearningModule.midExams &&
                      _selectedResourceSubject != null) ||
                  (widget.module == LearningModule.finalExams &&
                      _selectedResourceSubject != null)
              ? IconButton(
                  tooltip: 'Back',
                  onPressed: widget.resumeSubject != null
                      ? () => Navigator.of(context).pop()
                      : () => setState(() {
                          _selectedNoteSubject = null;
                          _selectedResourceSubject = null;
                          _finalExamFiles = const [];
                          _isLoadingFinalExams = false;
                          _finalExamLoadError = null;
                        }),
                  icon: const Icon(Icons.arrow_back_rounded),
                )
              : null,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headlineSmall.copyWith(
                    fontSize: selectedSubject == null ? 18 : 15,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            const ThemeToggle(),
            LanguageToggle(
              compact: true,
              isAmharic: _isAmharic,
              onChanged: (value) {
                setState(() => _isAmharic = value);
                widget.onLanguageChanged?.call(value);
              },
            ),
            const SizedBox(width: 4),
            if (widget.module != LearningModule.coc)
              PopupMenuButton<String>(
                tooltip: _categoryName,
                position: PopupMenuPosition.under,
                constraints: const BoxConstraints(minWidth: 210, maxWidth: 210),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                onSelected: (category) => setState(() {
                  _categoryName = category;
                  _subjectQuery = '';
                  _subjectSearchController.clear();
                  _selectedNoteSubject = null;
                  _selectedResourceSubject = null;
                  _finalExamFiles = const [];
                  _isLoadingFinalExams = false;
                  _finalExamLoadError = null;
                  widget.onLocationChanged?.call({
                    'category': category,
                    'subject': null,
                    'unitId': null,
                  });
                }),
                itemBuilder: (context) => _categories.map((category) {
                  final label = _isAmharic
                      ? (category == 'Freshman'
                            ? 'ፍሬሽማን'
                            : category == 'Pre-Engineering'
                            ? 'ፕሪ-ኢንጂነሪንግ'
                            : 'ሌሎች')
                      : category;
                  final selected = _categoryName == category;
                  return PopupMenuItem<String>(
                    value: category,
                    height: 54,
                    child: Row(
                      children: [
                        Icon(
                          category == 'Freshman'
                              ? Icons.school_rounded
                              : category == 'Pre-Engineering'
                              ? Icons.construction_rounded
                              : Icons.account_balance_rounded,
                          size: 19,
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontWeight: selected
                                  ? FontWeight.w900
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                      ],
                    ),
                  );
                }).toList(),
                child: Container(
                  height: 40,
                  constraints: const BoxConstraints(
                    minWidth: 104,
                    maxWidth: 104,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _categoryName == 'Pre-Engineering'
                            ? Icons.construction_rounded
                            : _categoryName == 'Others'
                            ? Icons.account_balance_rounded
                            : Icons.school_rounded,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _categoryName == 'Freshman'
                              ? (_isAmharic ? 'ፍሬሽማን' : 'Freshman')
                              : _categoryName == 'Pre-Engineering'
                              ? (_isAmharic ? 'ፕሪ-ኢንጂነሪንግ' : 'Pre-Eng.')
                              : (_isAmharic ? 'ሌሎች' : 'Others'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            SizedBox(
              width:
                  widget.module == LearningModule.notes &&
                      _selectedNoteSubject != null
                  ? 4
                  : AppDimensions.sm,
            ),
          ],
        ),

        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isBrowsingSubjects)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    controller: _subjectSearchController,
                    onChanged: (value) => setState(() => _subjectQuery = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: _isAmharic ? 'ትምህርት ፈልግ' : 'Search subjects',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _subjectQuery.isEmpty
                          ? null
                          : IconButton(
                              tooltip: _isAmharic ? 'አጽዳ' : 'Clear search',
                              onPressed: () {
                                _subjectSearchController.clear();
                                setState(() => _subjectQuery = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              // Content list
              Expanded(
                child: widget.module == LearningModule.coc
                    ? _CocChoiceList(
                        isAmharic: _isAmharic,
                        onHealthTap: () =>
                            _openCocPractice('Physical Fitness', 'Health'),
                        onLawTap: () =>
                            _openCocPractice('Moral and Civics', 'Law'),
                        onArchitectureTap: () =>
                            _openCocPractice('Architecture', 'Architecture'),
                      )
                    : widget.module == LearningModule.finalExams &&
                          _selectedResourceSubject != null &&
                          _isLoadingFinalExams
                    ? const Center(child: CircularProgressIndicator())
                    : visibleItems.isEmpty
                    ? EmptyState(
                        icon: category.icon,
                        title: isBrowsingSubjects && _subjectQuery.isNotEmpty
                            ? (_isAmharic
                                  ? 'ምንም ውጤት አልተገኘም'
                                  : 'No subjects found')
                            : widget.module == LearningModule.videos &&
                                  _selectedResourceSubject != null
                            ? '${_selectedResourceSubject!} videos'
                            : widget.module == LearningModule.modules &&
                                  _selectedResourceSubject != null
                            ? 'No module for ${_selectedResourceSubject!} yet'
                            : widget.module == LearningModule.notes &&
                                  _selectedNoteSubject != null
                            ? 'No notes for ${_selectedNoteSubject!} yet'
                            : widget.module == LearningModule.finalExams &&
                                  _selectedResourceSubject != null
                            ? _finalExamLoadError == null
                                  ? 'No final exams for ${_selectedResourceSubject!} yet'
                                  : 'Unable to load final exams'
                            : 'No content available',
                        message: isBrowsingSubjects && _subjectQuery.isNotEmpty
                            ? (_isAmharic
                                  ? 'ሌላ ስም ይሞክሩ።'
                                  : 'Try another subject name.')
                            : widget.module == LearningModule.videos &&
                                  _selectedResourceSubject != null
                            ? 'Video lessons for this subject are being added.'
                            : widget.module == LearningModule.modules &&
                                  _selectedResourceSubject != null
                            ? 'The ${_selectedResourceSubject!} module is not available yet.'
                            : widget.module == LearningModule.notes &&
                                  _selectedNoteSubject != null
                            ? 'Notes for this subject are not available yet.'
                            : widget.module == LearningModule.finalExams &&
                                  _selectedResourceSubject != null
                            ? _finalExamLoadError ?? 'Final exam papers for this subject are being added.'
                            : 'Content for this section will be available soon.',
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppDimensions.md,
                          AppDimensions.sm,
                          AppDimensions.md,
                          AppDimensions.lg,
                        ),
                        itemCount: visibleItems.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: AppDimensions.md),
                        itemBuilder: (context, index) {
                          final item = visibleItems[index];

                          final isPracticeModule =
                              widget.module == LearningModule.practice;
                          final isNotesModule =
                              widget.module == LearningModule.notes;
                          final isExamModule =
                              widget.module == LearningModule.midExams ||
                              widget.module == LearningModule.finalExams;
                          final selectedExamSubject = _selectedResourceSubject;
                          // The backend's only free example is practice content.
                          // Exam items are not classified as previews; notes
                          // allow Integrated Study Notes + the first example.
                          final isLockedExam =
                              !_hasPaidAccess &&
                              ((widget.module == LearningModule.midExams &&
                                      !_isMidExamItemFree(item)) ||
                                  widget.module == LearningModule.finalExams);
                          final isLockedNote =
                              !_hasPaidAccess &&
                              isNotesModule &&
                              !_isNoteItemFree(item);
                          final isLockedAccess = isLockedExam || isLockedNote;

                          return Stack(
                            children: [
                              CourseCard(
                                title: item,
                                icon: _subjectIcon(item, category.icon),
                                accentColor: category.accentFor(context),
                                showIcon: true,
                                onTap: () async {
                                  final bypassAccessCheck =
                                      widget.module == LearningModule.modules ||
                                      isPracticeModule ||
                                      (isNotesModule && _isNoteItemFree(item)) ||
                                      (widget.module ==
                                              LearningModule.midExams &&
                                          _isMidExamItemFree(item));
                                  if (!bypassAccessCheck) {
                                    final accessSubject = isNotesModule
                                        ? (_selectedNoteSubject ?? item)
                                        : isExamModule
                                        ? (selectedExamSubject ?? item)
                                        : item;
                                    final contentType = isPracticeModule
                                        ? 'practice'
                                        : isNotesModule
                                        ? 'notes'
                                        : isExamModule
                                        ? 'exams'
                                        : widget.module.name;
                                    var allowed = false;
                                    try {
                                      allowed = await BackendApi.instance
                                          .canAccess(
                                            department: _categoryName,
                                            subject: accessSubject,
                                            contentType: contentType,
                                          );
                                    } on Exception {
                                      if (!context.mounted) return;
                                      AppNotification.show(
                                        context,
                                        message: _isAmharic
                                            ? 'የመለያ ፈቃድን ለማረጋገጥ ኢንተርኔት ያስፈልጋል።'
                                            : 'Connect to the internet to check your access.',
                                      );
                                      return;
                                    }
                                    if (!context.mounted) return;
                                    if (!allowed) {
                                      showAccessRequestSheet(
                                        context,
                                        title: 'Unlock everything',
                                        isAmharic: _isAmharic,
                                        onLanguageChanged: (value) {
                                          setState(() => _isAmharic = value);
                                          widget.onLanguageChanged?.call(value);
                                        },
                                      );
                                      return;
                                    }
                                  }
                                  if (widget.module == LearningModule.notes &&
                                      _selectedNoteSubject == null) {
                                    setState(() => _selectedNoteSubject = item);
                                    widget.onLocationChanged?.call({
                                      'category': _categoryName,
                                      'subject': item,
                                      'unitId': null,
                                    });
                                    return;
                                  }
                                  if (widget.module ==
                                          LearningModule.midExams &&
                                      _selectedResourceSubject == null) {
                                    setState(
                                      () => _selectedResourceSubject = item,
                                    );
                                    widget.onLocationChanged?.call({
                                      'category': _categoryName,
                                      'subject': item,
                                      'unitId': null,
                                    });
                                    return;
                                  }
                                  if (widget.module ==
                                          LearningModule.midExams &&
                                      _selectedResourceSubject != null) {
                                    final file =
                                        MidExamCatalog.filesFor(
                                          _categoryName,
                                          _selectedResourceSubject!,
                                        ).firstWhere(
                                          (candidate) =>
                                              MidExamCatalog.titleFor(
                                                candidate,
                                              ) ==
                                              item,
                                        );
                                    slideFadePush<void>(
                                      context,
                                      (_) => PdfReaderScreen(
                                        title: item,
                                        assetPath: MidExamCatalog.assetPath(
                                          _categoryName,
                                          _selectedResourceSubject!,
                                          file,
                                        ),
                                        showDownload: false,
                                      ),
                                    );
                                    return;
                                  }
                                  if (widget.module ==
                                          LearningModule.finalExams &&
                                      _selectedResourceSubject == null) {
                                    setState(() {
                                      _selectedResourceSubject = item;
                                      _finalExamFiles = const [];
                                      _isLoadingFinalExams = true;
                                      _finalExamLoadError = null;
                                    });
                                    widget.onLocationChanged?.call({
                                      'category': _categoryName,
                                      'subject': item,
                                      'unitId': null,
                                    });
                                    unawaited(
                                      _loadFinalExamFiles(_categoryName, item),
                                    );
                                    return;
                                  }
                                  if (widget.module ==
                                          LearningModule.finalExams &&
                                      _selectedResourceSubject != null) {
                                    final assetPath = _finalExamFiles
                                        .firstWhere(
                                          (path) =>
                                              FinalExamCatalog.titleFor(path) ==
                                              item,
                                        );
                                    slideFadePush<void>(
                                      context,
                                      (_) => PdfReaderScreen(
                                        title: item,
                                        assetPath: assetPath,
                                        showDownload: false,
                                      ),
                                    );
                                    return;
                                  }
                                  if (widget.module == LearningModule.notes &&
                                      _selectedNoteSubject != null) {
                                    if (item == 'Integrated Study Notes' &&
                                        (_selectedNoteSubject ==
                                                'Communicative English Language Skills' ||
                                            _selectedNoteSubject ==
                                                'General Psychology' ||
                                            _selectedNoteSubject ==
                                                'Geography' ||
                                            _selectedNoteSubject ==
                                                'Logic and Critical Thinking' ||
                                            _selectedNoteSubject ==
                                                'Mathematics for Natural Science' ||
                                            _selectedNoteSubject == 'Physics' ||
                                            _selectedNoteSubject ==
                                                'Physical Fitness' ||
                                            (_categoryName ==
                                                    'Pre-Engineering' &&
                                                (_selectedNoteSubject ==
                                                        'Anthropology' ||
                                                    _selectedNoteSubject ==
                                                        'Applied Mathematics I' ||
                                                    _selectedNoteSubject ==
                                                        'C++ Programming' ||
                                                    _selectedNoteSubject ==
                                                        'Communicative English II' ||
                                                    _selectedNoteSubject ==
                                                        'Entrepreneurship' ||
                                                    _selectedNoteSubject ==
                                                        'History of Ethiopia' ||
                                                    _selectedNoteSubject ==
                                                        'Introduction to Emerging Technologies' ||
                                                    _selectedNoteSubject ==
                                                        'Moral and Civics')) ||
                                            (_categoryName == 'Others' &&
                                                (_selectedNoteSubject ==
                                                        'Anthropology' ||
                                                    _selectedNoteSubject ==
                                                        'Communicative English II' ||
                                                    _selectedNoteSubject ==
                                                        'Entrepreneurship' ||
                                                    _selectedNoteSubject ==
                                                        'General Biology' ||
                                                    _selectedNoteSubject ==
                                                        'General Chemistry' ||
                                                    _selectedNoteSubject ==
                                                        'History of Ethiopia' ||
                                                    _selectedNoteSubject ==
                                                        'Introduction to Emerging Technologies' ||
                                                    _selectedNoteSubject ==
                                                        'Moral and Civics')))) {
                                      slideFadePush<void>(
                                        context,
                                        (_) => CommunicativeEnglishNotesScreen(
                                          assetPath:
                                              StudyKnowledgeBase.notesAssetForSubject(
                                                _selectedNoteSubject!,
                                              ),
                                          appBarTitle: _selectedNoteSubject!,
                                          courseCode:
                                              _selectedNoteSubject ==
                                                  'General Psychology'
                                              ? 'PsyL 1011'
                                              : _selectedNoteSubject ==
                                                    'Geography'
                                              ? 'GeES 1011'
                                              : _selectedNoteSubject == 'Logic and Critical Thinking'
                                              ? 'PHIL 1011'
                                              : _selectedNoteSubject == 'Mathematics for Natural Science'
                                              ? 'Mathematics'
                                              : _selectedNoteSubject ==
                                                    'Physics'
                                              ? 'Physics'
                                              : _selectedNoteSubject ==
                                                    'Physical Fitness'
                                              ? 'SpSc 1011'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject ==
                                                        'Anthropology'
                                              ? 'Anth 1012'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject ==
                                                        'Applied Mathematics I'
                                              ? 'Math-1051'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject ==
                                                        'C++ Programming'
                                              ? 'Introduction to Programming'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject == 'Communicative English II'
                                              ? 'Communicative English II'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject ==
                                                        'Entrepreneurship'
                                              ? 'Entrepreneurship'
                                              : _categoryName == 'Others' &&
                                                    _selectedNoteSubject ==
                                                        'General Biology'
                                              ? 'Biol. 1012'
                                              : _categoryName == 'Others' &&
                                                    _selectedNoteSubject ==
                                                        'General Chemistry'
                                              ? 'CHEM.1012'
                                              : _categoryName == 'Others' &&
                                                    _selectedNoteSubject ==
                                                        'History of Ethiopia'
                                              ? 'History of Ethiopia and the Horn'
                                              : _categoryName == 'Others' &&
                                                    _selectedNoteSubject == 'Introduction to Emerging Technologies'
                                              ? 'EMTE1011/1012'
                                              : _categoryName == 'Others' &&
                                                    _selectedNoteSubject ==
                                                        'Moral and Civics'
                                              ? 'MCED 1011'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject ==
                                                        'History of Ethiopia'
                                              ? 'History of Ethiopia and the Horn'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject == 'Introduction to Emerging Technologies'
                                              ? 'EMTE1011/1012'
                                              : _categoryName ==
                                                        'Pre-Engineering' &&
                                                    _selectedNoteSubject ==
                                                        'Moral and Civics'
                                              ? 'MCED 1011'
                                              : 'FLEn 1011',
                                        ),
                                      );
                                      return;
                                    }
                                    final noteAsset = _noteAsset(item);
                                    if (noteAsset != null) {
                                      Widget buildPdfReader(
                                        BuildContext context,
                                      ) => PdfReaderScreen(
                                        title: item,
                                        assetPath: noteAsset,
                                        showDownload: false,
                                      );
                                      if (widget.resumeUnitId != null) {
                                        slideFadePushReplacement<void>(
                                          context,
                                          buildPdfReader,
                                        );
                                      } else {
                                        slideFadePush<void>(
                                          context,
                                          buildPdfReader,
                                        );
                                      }
                                    }
                                    return;
                                  }
                                  final pdfAsset = _modulePdfAsset(item);
                                  if (widget.module == LearningModule.modules &&
                                      pdfAsset != null) {
                                    slideFadePush<void>(
                                      context,
                                      (_) => PdfReaderScreen(
                                        title: item,
                                        assetPath: pdfAsset,
                                        allowTextSelection: true,
                                      ),
                                    );
                                    return;
                                  }
                                  if (widget.module ==
                                      LearningModule.practice) {
                                    widget.onLocationChanged?.call({
                                      'category': _categoryName,
                                      'subject': item,
                                      'unitId': null,
                                    });
                                    slideFadePush<void>(
                                      context,
                                      (_) => UnitSelectionScreen(
                                        subject: item,
                                        isAmharic: _isAmharic,
                                        hasPaidAccess: _hasPaidAccess,
                                        onUnitSelected: (unitId) =>
                                            widget.onLocationChanged?.call({
                                              'category': _categoryName,
                                              'subject': item,
                                              'unitId': unitId,
                                            }),
                                      ),
                                    );
                                    return;
                                  }
                                  AppNotification.show(
                                    context,
                                    message:
                                        '$item is ready for content integration.',
                                  );
                                },
                              ),
                              if (isLockedAccess)
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: IgnorePointer(
                                    child: Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.lock_rounded,
                                        size: 16,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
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

  IconData _subjectIcon(String subject, IconData fallback) {
    final name = subject.toLowerCase();
    if (name.contains('logic')) return Icons.fact_check_rounded;
    if (name.contains('mathematics') || name.contains('math')) {
      return Icons.functions_rounded;
    }
    if (name.contains('physics')) return Icons.bolt_rounded;
    if (name.contains('chemistry')) return Icons.science_rounded;
    if (name.contains('biology')) return Icons.biotech_rounded;
    if (name.contains('english') || name.contains('language')) {
      return Icons.translate_rounded;
    }
    if (name.contains('geography')) return Icons.public_rounded;
    if (name.contains('history')) return Icons.museum_rounded;
    if (name.contains('entrepreneur')) return Icons.add_business_rounded;
    if (name.contains('emerging') || name.contains('technology')) {
      return Icons.view_in_ar_rounded;
    }
    if (name.contains('psychology')) return Icons.psychology_rounded;
    if (name.contains('anthropology') || name.contains('civic')) {
      return Icons.groups_rounded;
    }
    if (name.contains('fitness') || name.contains('physical')) {
      return Icons.directions_run_rounded;
    }
    if (name.contains('programming') || name.contains('computer')) {
      return Icons.memory_rounded;
    }
    if (name.contains('chapter') || name.contains('unit')) {
      return Icons.menu_book_rounded;
    }
    return fallback;
  }

  String? _noteAsset(String note) {
    if (_categoryName == 'Pre-Engineering' || _categoryName == 'Others') {
      final files = StudyNotesCatalog.additionalNoteFiles[_selectedNoteSubject];
      if (files == null || !files.contains(note)) return null;
      final folder = _categoryName == 'Pre-Engineering'
          ? 'PreEngineering'
          : 'Others';
      return 'assets/notes/$folder/$_selectedNoteSubject/$note.pdf';
    }
    if (_categoryName != 'Freshman') return null;
    const assetsBySubject = {
      'Communicative English Language Skills': {
        'Active and Passive Voice': 'assets/notes/Freshman/Communicative English Language Skills/Active and Passive Voice.pdf',
        'Brief Notes for First Year Students': 'assets/notes/Freshman/Communicative English Language Skills/Brief Notes for First Year Students.pdf',
        'English Tenses In Context': 'assets/notes/Freshman/Communicative English Language Skills/English Tenses In Context.pdf',
        'Fundamentals of English Grammar': 'assets/notes/Freshman/Communicative English Language Skills/Fundamentals-of-English-Grammar.pdf',
        'Passive Voice Excercise and Grammar Drills': 'assets/notes/Freshman/Communicative English Language Skills/Passive Voice Excercise and Grammar Drills.pdf',
      },
      'General Psychology': {
        'Chapter 1': 'assets/notes/Freshman/General Psychology/Chapter_1.pdf',
        'Chapter 2': 'assets/notes/Freshman/General Psychology/Chapter_2.pdf',
        'Chapter 3': 'assets/notes/Freshman/General Psychology/Chapter_3.pdf',
        'Chapter 4': 'assets/notes/Freshman/General Psychology/Chapter_4.pdf',
        'Chapter 5': 'assets/notes/Freshman/General Psychology/Chapter_5.pdf',
        'Chapter 6': 'assets/notes/Freshman/General Psychology/Chapter_6.pdf',
        'Chapter 7': 'assets/notes/Freshman/General Psychology/Chapter_7.pdf',
        'Chapter 8': 'assets/notes/Freshman/General Psychology/Chapter_8.pdf',
        'Chapter 9': 'assets/notes/Freshman/General Psychology/Chapter_9.pdf',
        'Chapter 10': 'assets/notes/Freshman/General Psychology/Chapter_10.pdf',
        'Chapter 11': 'assets/notes/Freshman/General Psychology/chapter_11.pdf',
      },
      'Geography': {
        'Chapter 1': 'assets/notes/Freshman/Geography/Chapter 1.pdf',
        'Chapter 2': 'assets/notes/Freshman/Geography/Chapter 2.pdf',
        'Chapter 3': 'assets/notes/Freshman/Geography/Chapter 3.pdf',
        'Chapter 4': 'assets/notes/Freshman/Geography/Chapter 4.pdf',
        'Chapter 5': 'assets/notes/Freshman/Geography/Chapter 5.pdf',
        'Chapter 6': 'assets/notes/Freshman/Geography/Chapter 6.pdf',
        'Chapter 7': 'assets/notes/Freshman/Geography/Chapter 7.pdf',
        'Chapter 8': 'assets/notes/Freshman/Geography/Chapter 8.pdf',
      },
      'Logic and Critical Thinking': {
        'Chapter 1 - Part 1': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 1 - Part 1.pdf',
        'Chapter 1 - Part 2': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 1 - Part 2.pdf',
        'Chapter 2 - Part 1': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 2 - Part 1.pdf',
        'Chapter 2 - Part 2': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 2 - Part 2.pdf',
        'Chapter 2 - Part 3': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 2 - Part 3.pdf',
        'Chapter 3':
            'assets/notes/Freshman/Logic and Critical Thinking/Chapter 3.pdf',
        'Chapter 4':
            'assets/notes/Freshman/Logic and Critical Thinking/Chapter 4 .pdf',
        'Chapter 5 - Part 1': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 5 - Part 1.pdf',
        'Chapter 5 - Part 2': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 5 - Part 2.pdf',
        'Chapter 5 - Part 3': 'assets/notes/Freshman/Logic and Critical Thinking/Chapter 5 - Part 3.pdf',
      },
      'Mathematics for Natural Science': {
        'Mathematical Induction': 'assets/notes/Freshman/Mathematics for Natural Science/Mathematical Induction.pdf',
        'Propositional Logic and Set Theory': 'assets/notes/Freshman/Mathematics for Natural Science/Propositional Logic and Set Theory.pdf',
        'Quantifiers and Quantified Arguments': 'assets/notes/Freshman/Mathematics for Natural Science/Quantifiers and Quantified Arguments.pdf',
        'Set Theory': 'assets/notes/Freshman/Mathematics for Natural Science/Set Theory.pdf',
      },
      'Physics': {
        'Chapter 1': 'assets/notes/Freshman/Physics/Chapter_1.pdf',
        'Fluid Mechanics Freshman Study Material': 'assets/notes/Freshman/Physics/Fluid_Mechanics_Freshman_Study_Material.pdf',
        'Freshman Physics Study Material':
            'assets/notes/Freshman/Physics/Freshman_Physics_Study_Material.pdf',
        'Heat and Thermodynamics Study Guide': 'assets/notes/Freshman/Physics/Heat_and_Thermodynamics_Study_Guide.pdf',
        'Kinematics and Dynamics Study Guide': 'assets/notes/Freshman/Physics/Kinematics_and_Dynamics_Study_Guide.pdf',
        'Physics Freshman Module Study Guide': 'assets/notes/Freshman/Physics/Physics_Freshman_Module_Study_Guide.pdf',
      },
    };
    return assetsBySubject[_selectedNoteSubject]?[note];
  }

  String? _modulePdfAsset(String course) {
    if (_categoryName == 'Others') {
      const othersAssets = {
        'Anthropology': 'assets/modules/others/Anthropology.pdf',
        'Communicative English II':
            'assets/modules/others/Communicative English II.pdf',
        'Entrepreneurship': 'assets/modules/others/Entrepreneurship.pdf',
        'General Biology': 'assets/modules/others/General Biology.pdf',
        'General Chemistry': 'assets/modules/others/General Chemistry.pdf',
        'History of Ethiopia': 'assets/modules/others/History of Ethiopia.pdf',
        'Introduction to Emerging Technologies':
            'assets/modules/others/Introduction to Emerging Technologies.pdf',
        'Moral and Civics': 'assets/modules/others/Moral and Civics.pdf',
      };
      return othersAssets[course];
    }

    const assets = {
      'Communicative English Language Skills':
          'assets/modules/freshman/Communicative English Language Skills.pdf',
      'General Psychology': 'assets/modules/freshman/General Psychology.pdf',
      'Geography': 'assets/modules/freshman/Geography.pdf',
      'Logic and Critical Thinking':
          'assets/modules/freshman/Logic and Critical Thinking.pdf',
      'Mathematics for Natural Science':
          'assets/modules/freshman/Mathematics for Natural Science.pdf',
      'Physics': 'assets/modules/freshman/Physics.pdf',
      'Physical Fitness': 'assets/modules/freshman/Physical Fitness.pdf',
      'Anthropology': 'assets/modules/preengineering/Anthropology.pdf',
      'Applied Mathematics I':
          'assets/modules/preengineering/Applied Mathematics I.pdf',
      'C++ Programming': 'assets/modules/preengineering/C++ Programming.pdf',
      'Communicative English II':
          'assets/modules/preengineering/Communicative English II.pdf',
      'Entrepreneurship': 'assets/modules/preengineering/Entrepreneurship.pdf',
      'History of Ethiopia':
          'assets/modules/preengineering/History of Ethiopia.pdf',
      'Introduction to Emerging Technologies': 'assets/modules/preengineering/Introduction to Emerging Technologies.pdf',
      'Moral and Civics': 'assets/modules/preengineering/Moral and Civics.pdf',
    };
    return assets[course];
  }
}

class _CocChoiceList extends StatelessWidget {
  const _CocChoiceList({
    required this.isAmharic,
    required this.onHealthTap,
    required this.onLawTap,
    required this.onArchitectureTap,
  });

  final bool isAmharic;
  final VoidCallback onHealthTap;
  final VoidCallback onLawTap;
  final VoidCallback onArchitectureTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 18),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: colors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isAmharic ? 'የCOC ዘርፍ ይምረጡ' : 'Choose your COC area',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.25,
                ),
              ),
            ],
          ),
        ),
        _CocChoiceCard(
          title: isAmharic ? 'ጤና' : 'Health',
          icon: Icons.health_and_safety_rounded,
          accent: const Color(0xFF2A8A64),
          onTap: onHealthTap,
        ),
        const SizedBox(height: 12),
        _CocChoiceCard(
          title: isAmharic ? 'ሕግ' : 'Law',
          icon: Icons.gavel_rounded,
          accent: const Color(0xFF7156A5),
          onTap: onLawTap,
        ),
        const SizedBox(height: 12),
        _CocChoiceCard(
          title: isAmharic ? 'አርክቴክቸር' : 'Architecture',
          icon: Icons.architecture_rounded,
          accent: const Color(0xFF4D7485),
          onTap: onArchitectureTap,
        ),
      ],
    );
  }
}

class _CocEmptyAreaScreen extends StatelessWidget {
  const _CocEmptyAreaScreen({required this.title, required this.isAmharic});

  final String title;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyState(
              icon: Icons.menu_book_rounded,
              title: isAmharic ? 'ምንም ይዘት የለም' : 'No content available',
              message: isAmharic
                  ? 'በዚህ የCOC ዘርፍ ውስጥ ይዘት አልተጨመረም።'
                  : 'There are no quizzes in this COC area.',
            ),
          ),
        ),
      ),
    );
  }
}

class _CocChoiceCard extends StatelessWidget {
  const _CocChoiceCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconAccent = isDark
        ? Color.lerp(accent, Colors.white, 0.35)!
        : accent;

    return Material(
      color: Color.lerp(colors.surface, accent, isDark ? 0.12 : 0.055),
      elevation: 3,
      shadowColor: accent.withValues(alpha: isDark ? 0.16 : 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: accent.withValues(alpha: isDark ? 0.42 : 0.24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: accent.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Icon(icon, color: iconAccent, size: 29),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: iconAccent, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
