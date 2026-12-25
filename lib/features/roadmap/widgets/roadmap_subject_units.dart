import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/course_catalog.dart';
import '../../../core/services/backend_api.dart';
import '../../access/access_lock_ui.dart';
import '../../mind_map/roadmap_models.dart';
import '../../mind_map/roadmap_service.dart';
import '../../modules/communicative_english_notes_screen.dart';
import '../../modules/learning_module_screen.dart';
import '../../modules/practice/quiz_data.dart';
import '../../modules/practice/quiz_screen.dart';
import '../../modules/study_knowledge_base.dart';
import '../../../core/widgets/animated/page_transition.dart';
import '../game/roadmap_localization.dart';
import '../theme/roadmap_colors.dart';
import 'roadmap_icon.dart';

/// Subject picker and gated checkpoint sequence built from the course catalog.
class RoadmapSubjectUnits extends StatefulWidget {
  const RoadmapSubjectUnits({
    required this.department,
    required this.isAmharic,
    this.initialSubject,
    this.resumeNodeId,
    super.key,
  });

  final String department;
  final bool isAmharic;
  final String? initialSubject;
  final String? resumeNodeId;

  @override
  State<RoadmapSubjectUnits> createState() => _RoadmapSubjectUnitsState();
}

class _RoadmapSubjectUnitsState extends State<RoadmapSubjectUnits> {
  late List<String> _subjects;
  List<RoadmapNode> _nodes = const [];
  StudyPlan? _plan;
  String? _loadError;
  String? _selectedSubject;
  int _loadGeneration = 0;
  String? _handledResumeNodeId;
  bool _hasPaidAccess = false;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
    _loadPlan();
  }

  @override
  void didUpdateWidget(covariant RoadmapSubjectUnits oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.department != widget.department) {
      _handledResumeNodeId = null;
      _loadSubjects();
      _loadPlan();
      return;
    }
    if (widget.initialSubject != null &&
        widget.initialSubject != oldWidget.initialSubject &&
        _subjects.contains(widget.initialSubject)) {
      setState(() => _selectedSubject = widget.initialSubject);
    }
    if (widget.resumeNodeId != null &&
        widget.resumeNodeId != _handledResumeNodeId &&
        _plan != null) {
      _maybeOpenResumeNode();
    }
  }

  void _loadSubjects() {
    _subjects = courseSubjectsForDepartment(widget.department);
    if (widget.initialSubject != null &&
        _subjects.contains(widget.initialSubject)) {
      _selectedSubject = widget.initialSubject;
      return;
    }
    if (_subjects.contains(_selectedSubject)) return;
    _selectedSubject =
        _subjects.contains('Communicative English Language Skills')
        ? 'Communicative English Language Skills'
        : _subjects.contains('General Psychology')
        ? 'General Psychology'
        : _subjects.firstOrNull;
  }

  Future<void> _loadPlan() async {
    final generation = ++_loadGeneration;
    final nodes = RoadmapService.instance.buildRoadmap(widget.department);
    final initialPlan = _emptyPlan();
    setState(() {
      _nodes = nodes;
      _plan = initialPlan;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        RoadmapService.instance
            .loadPlan(widget.department)
            .timeout(const Duration(seconds: 12)),
        if (widget.initialSubject == null)
          RoadmapService.instance.loadLastSubject(widget.department)
        else
          Future<String?>.value(widget.initialSubject),
        BackendApi.instance
            .entitlements()
            .then(
              (entitlements) => entitlements.any(
                (entitlement) =>
                    entitlement['department'] == '*' &&
                    entitlement['subject'] == '*' &&
                    entitlement['content_type'] == '*',
              ),
            )
            .catchError((_) => false),
      ]);
      final plan = results[0] as StudyPlan;
      final savedSubject = results[1] as String?;
      final hasPaidAccess = results[2] as bool;
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _nodes = nodes;
        _plan = plan;
        _hasPaidAccess = hasPaidAccess;
        if (savedSubject != null && _subjects.contains(savedSubject)) {
          _selectedSubject = savedSubject;
        }
      });
      _maybeOpenResumeNode();
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _plan ??= initialPlan;
        _loadError = error.toString();
      });
    }
  }

  void _maybeOpenResumeNode() {
    final resumeId = widget.resumeNodeId;
    if (resumeId == null || resumeId == _handledResumeNodeId) return;
    final matching = _nodes.where((n) => n.id == resumeId);
    if (matching.isEmpty) return;
    _handledResumeNodeId = resumeId;
    final node = matching.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_onCheckpointTap(node));
      }
    });
  }

  StudyPlan _emptyPlan() => StudyPlan(
    department: widget.department,
    completedNodeIds: const {},
    quizScoresByUnit: const {},
  );

  Future<void> _openCoursePicker() async {
    final colors = RoadmapColors.of(context);
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _CoursePickerSheet(
        subjects: _subjects,
        checkpointCounts: {
          for (final name in _subjects)
            name: _nodes.where((node) => node.subject == name).length,
        },
        selectedSubject: _selectedSubject,
        isAmharic: widget.isAmharic,
      ),
    );
    if (selected != null && mounted) {
      setState(() => _selectedSubject = selected);
      unawaited(RoadmapService.instance.saveLastSubject(widget.department, selected));
    }
  }

  bool _isPaywallLocked(RoadmapNode node) {
    if (_hasPaidAccess) return false;
    final subjectNodes = _nodes
        .where((candidate) => candidate.subject == node.subject)
        .toList(growable: false);
    if (subjectNodes.isEmpty) return false;
    return node.id != subjectNodes.first.id;
  }

  Future<void> _onCheckpointTap(RoadmapNode node) async {
    unawaited(
      RoadmapService.instance.saveLastSubject(widget.department, node.subject),
    );
    if (_isPaywallLocked(node)) {
      showAccessRequestSheet(
        context,
        title: 'Unlock everything',
        isAmharic: widget.isAmharic,
      );
      return;
    }
    final nodes = _nodes;
    final plan = _plan;
    if (plan == null) return;
    final status = RoadmapService.instance.getNodeStatus(node, nodes, plan);
    if (status == RoadmapNodeStatus.locked) {
      _showLockedDialog(node, _requiredPrerequisite(node));
      return;
    }
    if (status == RoadmapNodeStatus.completed) return;

    switch (node.type) {
      case RoadmapNodeType.integratedNote:
        await _openNotes(node);
        break;
      case RoadmapNodeType.practiceQuiz:
        await _openQuiz(node);
        break;
      case RoadmapNodeType.midExam:
        await _openExam(node, LearningModule.midExams);
        break;
      case RoadmapNodeType.finalExam:
        await _openExam(node, LearningModule.finalExams);
        break;
    }
  }

  Future<void> _openNotes(RoadmapNode node) async {
    await slideFadePush<void>(
      context,
      (_) => node.unitId == null
          ? CommunicativeEnglishNotesScreen(
              assetPath: StudyKnowledgeBase.notesAssetForSubject(node.subject),
              appBarTitle: node.subject,
              courseCode: 'Integrated Study Notes',
            )
          : LearningModuleScreen(
              module: LearningModule.notes,
              isAmharic: widget.isAmharic,
              category: widget.department,
              resumeSubject: node.subject,
              resumeUnitId: node.unitId,
            ),
    );
    if (mounted) await _completeNode(node);
  }

  Future<void> _openQuiz(RoadmapNode node) async {
    final unitId = node.unitId;
    if (unitId == null) return;
    final units = quizUnitsForSubject(node.subject);
    final matchingUnits = units.where((unit) => unit.unitId == unitId);
    if (matchingUnits.isEmpty) {
      _showMessage(
        widget.isAmharic
            ? 'ለዚህ ክፍል ጥያቄዎች አልተገኙም።'
            : 'No quiz questions are available for this unit yet.',
      );
      return;
    }
    final result = await slideFadePush<QuizAttemptResult>(
      context,
      (_) => QuizScreen(
        subject: node.subject,
        unit: matchingUnits.first,
        onCompleted: (attempt) {
          if (mounted) Navigator.of(context).pop(attempt);
        },
      ),
    );
    if (!mounted || result == null) return;
    final passed = result.percentage >= RoadmapThresholds.practicePassingScore;
    if (!passed) {
      _showMessage(
        widget.isAmharic
            ? 'ለመቀጠል 70% ወይም ከዚያ በላይ ያስፈልጋል። እንደገና ይሞክሩ።'
            : 'You need at least 70% to continue. Review and try again.',
      );
      return;
    }
    await _completeNode(node, quizPercentage: result.percentage);
    if (mounted) {
      _showMessage(
        widget.isAmharic
            ? 'አልፈዋል! ቀጣዩ ደረጃ ተከፍቷል።'
            : 'You passed! The next checkpoint is now unlocked.',
      );
    }
  }

  Future<void> _openExam(RoadmapNode node, LearningModule module) async {
    await slideFadePush<void>(
      context,
      (_) => LearningModuleScreen(
        module: module,
        isAmharic: widget.isAmharic,
        category: widget.department,
        resumeSubject: node.subject,
      ),
    );
    if (mounted) await _completeNode(node);
  }

  Future<void> _completeNode(RoadmapNode node, {double? quizPercentage}) async {
    final current = _plan;
    if (current == null || current.completedNodeIds.contains(node.id)) return;
    final result = await RoadmapService.instance.completeNode(
      nodeId: node.id,
      nodes: _nodes,
      plan: current,
      quizPercentage: quizPercentage,
    );
    if (!mounted) return;
    setState(() => _plan = result.plan);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  RoadmapNode? _requiredPrerequisite(RoadmapNode node) {
    final plan = _plan;
    if (plan == null) return null;
    final nodeIndex = _nodes.indexWhere((candidate) => candidate.id == node.id);
    if (nodeIndex <= 0) return null;
    for (final candidate in _nodes.take(nodeIndex)) {
      if (candidate.subject == node.subject &&
          !plan.completedNodeIds.contains(candidate.id)) {
        return candidate;
      }
    }
    return null;
  }

  Future<void> _showLockedDialog(
    RoadmapNode node,
    RoadmapNode? prerequisite,
  ) async {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(widget.isAmharic);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: colors.card,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      colors.orange.withValues(alpha: 0.2),
                      colors.gold.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: colors.orange.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(Icons.lock_rounded, color: colors.orange, size: 32),
              ),
              const SizedBox(height: 18),
              Text(
                widget.isAmharic ? 'ይዘቱ ተቆልፏል' : 'Checkpoint locked',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                widget.isAmharic
                    ? 'ይህን ይዘት ለመክፈት ከዚህ በፊት ያለውን ይዘት ያጠናቅቁ።'
                    : 'Complete the required checkpoint below first to unlock ${node.title}.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.muted,
                  fontSize: 14,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (prerequisite != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: colors.orange.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: colors.orange.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isAmharic ? 'መጀመሪያ ይማሩ' : 'COMPLETE THIS FIRST',
                        style: TextStyle(
                          color: colors.orange,
                          fontSize: 10,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        prerequisite.title,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.g1,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(strings.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? Color.lerp(colors.g1, Colors.white, 0.34)!
        : colors.g1;
    final strings = RoadmapLocalization(widget.isAmharic);
    final subject = _selectedSubject;
    final subjectNodes = _nodes
        .where((node) => node.subject == subject)
        .toList(growable: false);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.line),
        boxShadow: [
          BoxShadow(
            color: colors.g2.withValues(alpha: 0.035),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.g1.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: RoadmapIcon(name: RoadmapIconName.book, color: accent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.courseSelector,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _subjects.isEmpty ? null : _openCoursePicker,
              borderRadius: BorderRadius.circular(18),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: colors.g1.withValues(alpha: isDark ? 0.26 : 0.06),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: colors.g1.withValues(alpha: isDark ? 0.82 : 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: colors.g1.withValues(
                          alpha: isDark ? 0.36 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: RoadmapIcon(
                        name: RoadmapIconName.book,
                        size: 18,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subject ?? strings.noSubjects,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.expand_more_rounded, color: accent),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_loadError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Text(
                    strings.pathLoadError,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.muted),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _loadPlan,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(strings.retry),
                  ),
                ],
              ),
            ),
          if (subjectNodes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Text(
                strings.noCheckpoints,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.muted),
              ),
            )
          else
            for (var index = 0; index < subjectNodes.length; index++) ...[
              if (index > 0) const SizedBox(height: 9),
              _RoadmapCheckpointTile(
                node: subjectNodes[index],
                position: index + 1,
                isAmharic: widget.isAmharic,
                status: _isPaywallLocked(subjectNodes[index])
                    ? RoadmapNodeStatus.locked
                    : RoadmapService.instance.getNodeStatus(
                        subjectNodes[index],
                        _nodes,
                        _plan!,
                      ),
                onTap: () => _onCheckpointTap(subjectNodes[index]),
              ),
            ],
        ],
      ),
    );
  }
}

class _CoursePickerSheet extends StatefulWidget {
  const _CoursePickerSheet({
    required this.subjects,
    required this.checkpointCounts,
    required this.selectedSubject,
    required this.isAmharic,
  });

  final List<String> subjects;
  final Map<String, int> checkpointCounts;
  final String? selectedSubject;
  final bool isAmharic;

  @override
  State<_CoursePickerSheet> createState() => _CoursePickerSheetState();
}

class _CoursePickerSheetState extends State<_CoursePickerSheet> {
  late final TextEditingController _searchController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(widget.isAmharic);
    final query = _query.trim().toLowerCase();
    final results = widget.subjects
        .where((subject) => subject.toLowerCase().contains(query))
        .toList(growable: false);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.muted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.selectSubject,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: strings.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: strings.searchSubjects,
                prefixIcon: Icon(Icons.search_rounded, color: colors.muted),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: strings.clearSearch,
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: Icon(Icons.close_rounded, color: colors.muted),
                      ),
                filled: true,
                fillColor: colors.g1.withValues(alpha: 0.055),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: colors.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: colors.line),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: results.isEmpty
                  ? Center(
                      child: Text(
                        strings.noSubjectsFound,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.muted),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 7),
                      itemBuilder: (context, index) {
                        final name = results[index];
                        return _SubjectChoice(
                          name: name,
                          unitCount: widget.checkpointCounts[name] ?? 0,
                          selected: name == widget.selectedSubject,
                          isAmharic: widget.isAmharic,
                          onTap: () => Navigator.of(context).pop(name),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectChoice extends StatelessWidget {
  const _SubjectChoice({
    required this.name,
    required this.unitCount,
    required this.selected,
    required this.isAmharic,
    required this.onTap,
  });

  final String name;
  final int unitCount;
  final bool selected;
  final bool isAmharic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedAccent = isDark
        ? Color.lerp(colors.g1, Colors.white, 0.34)!
        : colors.g1;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $unitCount ${strings.checkpointsAvailable}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? selectedAccent.withValues(alpha: isDark ? 0.3 : 0.13)
                  : isDark
                  ? colors.bg
                  : colors.card,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: selected ? selectedAccent : colors.line,
                width: selected ? 1.8 : 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: (selected ? selectedAccent : colors.muted)
                        .withValues(alpha: isDark ? 0.32 : 0.11),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: RoadmapIcon(
                    name: RoadmapIconName.book,
                    size: 17,
                    color: selected ? selectedAccent : colors.muted,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$unitCount ${strings.checkpointsAvailable}',
                        style: TextStyle(color: colors.muted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RoadmapIcon(
                  name: selected ? RoadmapIconName.check : RoadmapIconName.play,
                  size: 17,
                  color: selected ? selectedAccent : colors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoadmapCheckpointTile extends StatelessWidget {
  const _RoadmapCheckpointTile({
    required this.node,
    required this.position,
    required this.isAmharic,
    required this.status,
    required this.onTap,
  });

  final RoadmapNode node;
  final int position;
  final bool isAmharic;
  final RoadmapNodeStatus status;
  final VoidCallback onTap;

  String _typeLabel(RoadmapLocalization strings) => switch (node.type) {
    RoadmapNodeType.integratedNote =>
      node.unitId == null ? strings.integratedNotes : strings.unitNote,
    RoadmapNodeType.practiceQuiz => strings.practiceQuiz,
    RoadmapNodeType.midExam => strings.midExam,
    RoadmapNodeType.finalExam => strings.finalExam,
  };

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = node.accentColor ?? colors.g1;
    final readableAccent = isDark
        ? Color.lerp(accent, Colors.white, 0.38)!
        : accent;
    final isCompleted = status == RoadmapNodeStatus.completed;
    final isActive = status == RoadmapNodeStatus.active;
    final isFailed = status == RoadmapNodeStatus.failed;
    final statusLabel = isCompleted
        ? strings.completed
        : isActive
        ? strings.ready.toUpperCase()
        : isFailed
        ? strings.retryQuiz
        : strings.locked.toUpperCase();
    final statusColor = isCompleted
        ? (isDark ? Color.lerp(colors.g1, Colors.white, 0.38)! : colors.g1)
        : isActive
        ? readableAccent
        : isFailed
        ? colors.red
        : colors.muted;
    final canOpen = isActive || isFailed;

    return Semantics(
      button: true,
      enabled: status != RoadmapNodeStatus.completed,
      selected: isCompleted,
      label: '${node.title}, $statusLabel',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: status == RoadmapNodeStatus.completed ? null : onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: isDark
                  ? isActive
                        ? statusColor.withValues(alpha: 0.26)
                        : isFailed
                        ? colors.red.withValues(alpha: 0.23)
                        : isCompleted
                        ? colors.g1.withValues(alpha: 0.25)
                        : colors.lock
                  : statusColor.withValues(alpha: isActive ? 0.12 : 0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: statusColor.withValues(
                  alpha: isDark
                      ? isActive
                            ? 1.0
                            : 0.72
                      : isActive
                      ? 0.58
                      : 0.3,
                ),
                width: isActive ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: isDark ? 0.34 : 0.13),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: isCompleted || !canOpen
                        ? RoadmapIcon(
                            name: isCompleted
                                ? RoadmapIconName.check
                                : RoadmapIconName.lock,
                            size: 18,
                            color: statusColor,
                          )
                        : Text(
                            '$position',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _typeLabel(strings),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          letterSpacing: 0.35,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        node.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(
                              alpha: isDark ? 0.24 : 0.1,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: statusColor.withValues(
                                alpha: isDark ? 0.6 : 0.28,
                              ),
                            ),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RoadmapIcon(
                  name: isCompleted
                      ? RoadmapIconName.check
                      : canOpen
                      ? RoadmapIconName.play
                      : RoadmapIconName.lock,
                  size: 18,
                  color: statusColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
