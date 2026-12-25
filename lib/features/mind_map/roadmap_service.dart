// Service that builds the gamified roadmap and enforces gating rules.
// It converts the app's existing subjects (courseSubjectsByDepartment) and
// quiz units (quizUnitsBySubject) into a linear learning journey with
// checkpoints: integrated notes → unit notes → practice → mid exercises → finals.
// Progress is persisted locally so students can resume where they left off.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/course_catalog.dart';
import '../../core/mid_exam_catalog.dart';
import '../../core/study_notes_catalog.dart';
import '../modules/practice/quiz_data.dart';
import 'roadmap_models.dart';

const String _roadmapFilePrefix = 'eduethiopia_roadmap_';
const String _legacyRoadmapFileName = 'eduethiopia_roadmap_progress.json';

/// Builds a roadmap for a [department] as a list of [RoadmapNode].
///
/// Structure per subject:
///   - Integrated study note
///   - For each unit: unit notes, then a practice quiz
///   - Mid exercises after half the units when past papers are available
///
/// Each subject ends with its Finals checkpoint.
/// Result of completing a node.
class CompleteNodeResult {
  const CompleteNodeResult({
    required this.plan,
    required this.newBadges,
    required this.leveledUp,
  });

  final StudyPlan plan;
  final List<RoadmapBadge> newBadges;
  final bool leveledUp;
}

class RoadmapService {
  RoadmapService._();
  static final RoadmapService instance = RoadmapService._();

  Directory? _docDir;
  Future<Directory> get _documents async {
    if (_docDir != null) return _docDir!;
    _docDir = await getApplicationDocumentsDirectory();
    return _docDir!;
  }

  Future<File> _fileFor(String department) async {
    final key = department.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return File('${(await _documents).path}/$_roadmapFilePrefix$key.json');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Roadmap generation
  // ════════════════════════════════════════════════════════════════════════════

  /// Generates the full ordered node list for [department].
  List<RoadmapNode> buildRoadmap(String department) {
    final subjects = courseSubjectsForDepartment(department);
    if (subjects.isEmpty) return const <RoadmapNode>[];

    final nodes = <RoadmapNode>[];
    int order = 0;
    for (final subject in subjects) {
      final subjectSlug = _slug(subject);
      final quizUnits = quizUnitsForSubject(subject);
      final noteUnits = StudyNotesCatalog.unitsFor(department, subject);
      final learningUnits = noteUnits.isEmpty
          ? [
              for (final unit in quizUnits)
                StudyNoteUnit(
                  id: 'structured_${unit.unitId}',
                  title: unit.title,
                  resourceTitles: const [],
                  isStructured: true,
                ),
            ]
          : noteUnits;
      final quizByNoteUnit = _matchQuizUnits(learningUnits, quizUnits);

      // Start each subject with its integrated notes.
      nodes.add(
        _node(
          id: '${subjectSlug}_note',
          subject: subject,
          type: RoadmapNodeType.integratedNote,
          title: 'Integrated Study Notes',
          description: 'Read the integrated $subject notes',
          unitId: null,
          orderIndex: order++,
          icon: Icons.menu_book_rounded,
          color: const Color(0xFF356B9A),
        ),
      );

      final noteByQuizId = <String, StudyNoteUnit>{
        for (final entry in quizByNoteUnit.entries)
          entry.value.unitId: learningUnits.firstWhere(
            (unit) => unit.id == entry.key,
          ),
      };
      final unmatchedNotes = learningUnits
          .where((unit) => !quizByNoteUnit.containsKey(unit.id))
          .toList(growable: false);
      final learningUnitCount = quizUnits.length > learningUnits.length
          ? quizUnits.length
          : learningUnits.length;
      final hasMidExam =
          learningUnitCount > 1 &&
          MidExamCatalog.filesFor(department, subject).isNotEmpty;
      final halfwayUnitCount = (learningUnitCount + 1) ~/ 2;

      void addUnitNote(StudyNoteUnit noteUnit, {QuizUnit? quizUnit}) {
        final checkpointId = quizUnit?.unitId ?? noteUnit.id;
        nodes.add(
          _node(
            id: '${subjectSlug}_${checkpointId}_note',
            subject: subject,
            type: RoadmapNodeType.integratedNote,
            title: '${noteUnit.title} Notes',
            description: 'Read notes for ${noteUnit.title}',
            unitId: noteUnit.id,
            orderIndex: order++,
            icon: Icons.menu_book_rounded,
            color: const Color(0xFF356B9A),
          ),
        );
      }

      void addPracticeQuiz(QuizUnit quizUnit, {String? unitTitle}) {
        final title = unitTitle ?? quizUnit.title;
        nodes.add(
          _node(
            id: '${subjectSlug}_${quizUnit.unitId}',
            subject: subject,
            type: RoadmapNodeType.practiceQuiz,
            title: '$title Practice',
            description: 'Practice questions for $title',
            unitId: quizUnit.unitId,
            orderIndex: order++,
            icon: Icons.quiz_rounded,
            color: const Color(0xFF79508E),
          ),
        );
      }

      void addMidExam() {
        nodes.add(
          _node(
            id: '${subjectSlug}_mid_exercises',
            subject: subject,
            type: RoadmapNodeType.midExam,
            title: 'Mid Exam',
            description: 'Try past papers for $subject',
            unitId: null,
            orderIndex: order++,
            icon: Icons.assignment_rounded,
            color: const Color(0xFF8E2437),
          ),
        );
      }

      for (var unitIndex = 0; unitIndex < learningUnitCount; unitIndex++) {
        if (unitIndex < quizUnits.length) {
          final quizUnit = quizUnits[unitIndex];
          final noteUnit = noteByQuizId[quizUnit.unitId];
          if (noteUnit != null) addUnitNote(noteUnit, quizUnit: quizUnit);
          addPracticeQuiz(quizUnit, unitTitle: noteUnit?.title);
        } else {
          final noteIndex = unitIndex - quizUnits.length;
          if (noteIndex < unmatchedNotes.length) {
            addUnitNote(unmatchedNotes[noteIndex]);
          }
        }

        if (hasMidExam && unitIndex + 1 == halfwayUnitCount) {
          addMidExam();
        }
      }

      nodes.add(
        _node(
          id: '${subjectSlug}_finals_checkpoint',
          subject: subject,
          type: RoadmapNodeType.finalExam,
          title: 'Finals',
          description: 'Complete the $subject final exam',
          unitId: null,
          orderIndex: order++,
          icon: Icons.fact_check_rounded,
          color: const Color(0xFF176246),
        ),
      );
    }

    return nodes;
  }

  Map<String, QuizUnit> _matchQuizUnits(
    List<StudyNoteUnit> noteUnits,
    List<QuizUnit> quizUnits,
  ) {
    final assignments = <String, QuizUnit>{};
    final usedUnitIds = <String>{};

    for (final noteUnit in noteUnits) {
      if (noteUnit.isStructured) {
        final unitId = noteUnit.id.substring('structured_'.length);
        final match = quizUnits.where((unit) => unit.unitId == unitId);
        if (match.isNotEmpty) {
          assignments[noteUnit.id] = match.first;
          usedUnitIds.add(match.first.unitId);
        }
        continue;
      }

      final numberMatch = RegExp(r'^(?:unit|chapter)_(\d+)$')
          .firstMatch(noteUnit.id);
      if (numberMatch == null) continue;
      final unitIndex = int.parse(numberMatch.group(1)!) - 1;
      if (unitIndex < 0 || unitIndex >= quizUnits.length) continue;
      final quizUnit = quizUnits[unitIndex];
      assignments[noteUnit.id] = quizUnit;
      usedUnitIds.add(quizUnit.unitId);
    }

    for (final noteUnit in noteUnits) {
      if (assignments.containsKey(noteUnit.id)) continue;
      final noteTokens = _matchTokens(noteUnit.title);
      if (noteTokens.isEmpty) continue;

      QuizUnit? bestMatch;
      var bestScore = 0.0;
      for (final quizUnit in quizUnits) {
        if (usedUnitIds.contains(quizUnit.unitId)) continue;
        final quizTokens = _matchTokens(quizUnit.title);
        final sharedTokens = noteTokens.where(
          (noteToken) => quizTokens.any(
            (quizToken) =>
                quizToken.startsWith(noteToken) ||
                noteToken.startsWith(quizToken),
          ),
        );
        final score = sharedTokens.length / noteTokens.length;
        if (score > bestScore) {
          bestScore = score;
          bestMatch = quizUnit;
        }
      }
      if (bestMatch != null && bestScore >= 0.5) {
        assignments[noteUnit.id] = bestMatch;
        usedUnitIds.add(bestMatch.unitId);
      }
    }

    var nextQuizIndex = 0;
    for (final noteUnit in noteUnits) {
      if (assignments.containsKey(noteUnit.id)) continue;
      while (nextQuizIndex < quizUnits.length &&
          usedUnitIds.contains(quizUnits[nextQuizIndex].unitId)) {
        nextQuizIndex++;
      }
      if (nextQuizIndex >= quizUnits.length) break;
      final quizUnit = quizUnits[nextQuizIndex++];
      assignments[noteUnit.id] = quizUnit;
      usedUnitIds.add(quizUnit.unitId);
    }

    return assignments;
  }

  Set<String> _matchTokens(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .split(RegExp(r'\s+'))
      .where(
        (token) =>
            token.length > 2 &&
            token != 'the' &&
            token != 'and' &&
            token != 'its' &&
            token != 'for' &&
            token != 'with',
      )
      .toSet();

  RoadmapNode _node({
    required String id,
    required String subject,
    required RoadmapNodeType type,
    required String title,
    required String? description,
    required String? unitId,
    required int orderIndex,
    required IconData icon,
    required Color color,
  }) {
    return RoadmapNode(
      id: id,
      subject: subject,
      type: type,
      title: title,
      description: description,
      unitId: unitId,
      orderIndex: orderIndex,
      nodeIcon: icon,
      accentColor: color,
    );
  }

  String _slug(String s) => s.toLowerCase().replaceAll(' ', '_');

  // ═══════════════════════════════════════════════════════════════════════════
  // Progress persistence
  // ════════════════════════════════════════════════════════════════════════════

  /// Load the persisted study plan. Returns a fresh plan if none exists.
  Future<StudyPlan> loadPlan(String department) async {
    try {
      final file = await _fileFor(department);
      if (!await file.exists()) {
        final legacy = File(
          '${(await _documents).path}/$_legacyRoadmapFileName',
        );
        if (!await legacy.exists()) return _freshPlan(department);
        final legacyJson = jsonDecode(await legacy.readAsString());
        if (legacyJson is! Map<String, dynamic>) return _freshPlan(department);
        final legacyPlan = _migrateLegacyNodeIds(
          StudyPlan.fromJson(legacyJson),
        );
        if (legacyPlan.department != department) return _freshPlan(department);
        await savePlan(legacyPlan);
        return legacyPlan;
      }
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, dynamic>) return _freshPlan(department);
      final storedPlan = StudyPlan.fromJson(json);
      if (storedPlan.department != department) return _freshPlan(department);
      final plan = _migrateLegacyNodeIds(storedPlan);
      if (!identical(plan, storedPlan)) await savePlan(plan);
      return plan;
    } catch (_) {
      return _freshPlan(department);
    }
  }

  /// Persist the study plan to disk.
  Future<void> savePlan(StudyPlan plan) async {
    try {
      final file = await _fileFor(plan.department);
      await file.writeAsString(jsonEncode(plan.toJson()));
    } catch (_) {
      // Persistence failures must not block learning.
    }
  }

  StudyPlan _freshPlan(String department) => StudyPlan(
    department: department,
    completedNodeIds: <String>{},
    quizScoresByUnit: <String, double>{},
    xp: 0,
    level: 1,
    streak: 0,
    isRoadmapStarted: false,
    midExamUnlocked: false,
    finalsUnlocked: false,
    earnedBadgeIds: <String>{},
  );

  StudyPlan _migrateLegacyNodeIds(StudyPlan plan) {
    final legacyIds = <String, String>{};
    final subjects = courseSubjectsForDepartment(plan.department);
    for (var index = 0; index < subjects.length; index++) {
      final subject = subjects[index];
      final slug = _slug(subject);
      final oldPrefix = 'w${index + 1}_$slug';
      legacyIds['${oldPrefix}_note'] = '${slug}_note';
      for (final unit in quizUnitsForSubject(subject)) {
        legacyIds['${oldPrefix}_${unit.unitId}'] = '${slug}_${unit.unitId}';
      }
    }

    final completedNodeIds = plan.completedNodeIds
        .map((id) => legacyIds[id] ?? id)
        .toSet();
    for (final subject in subjects) {
      final slug = _slug(subject);
      for (final unit in quizUnitsForSubject(subject)) {
        if (completedNodeIds.contains('${slug}_${unit.unitId}')) {
          completedNodeIds.add('${slug}_${unit.unitId}_note');
        }
      }
    }
    final legacyMidExamCompleted = completedNodeIds.remove(
      'midterm_checkpoint',
    );
    final legacyFinalsCompleted = completedNodeIds.remove('finals_checkpoint');
    final roadmap = buildRoadmap(plan.department);
    if (legacyMidExamCompleted) {
      for (final node in roadmap) {
        if (node.type != RoadmapNodeType.midExam) continue;
        final precedingQuizzes = roadmap
            .takeWhile((candidate) => candidate.id != node.id)
            .where(
              (candidate) =>
                  candidate.subject == node.subject &&
                  candidate.type == RoadmapNodeType.practiceQuiz,
            );
        if (precedingQuizzes.isNotEmpty &&
            precedingQuizzes.every(
              (quiz) => completedNodeIds.contains(quiz.id),
            )) {
          completedNodeIds.add(node.id);
        }
      }
    }
    if (legacyFinalsCompleted) {
      for (final node in roadmap) {
        if (node.type == RoadmapNodeType.midExam ||
            node.type == RoadmapNodeType.finalExam) {
          completedNodeIds.add(node.id);
        }
      }
    }
    final validNodeIds = roadmap.map((node) => node.id).toSet();
    completedNodeIds.removeWhere((id) => !validNodeIds.contains(id));
    final earnedBadgeIds = Set<String>.from(plan.earnedBadgeIds);
    if (earnedBadgeIds.remove('week_warrior')) {
      earnedBadgeIds.add(RoadmapBadges.subjectFinisher.id);
    }
    final unchangedNodes =
        completedNodeIds.length == plan.completedNodeIds.length &&
        completedNodeIds.containsAll(plan.completedNodeIds);
    final unchangedBadges =
        earnedBadgeIds.length == plan.earnedBadgeIds.length &&
        earnedBadgeIds.containsAll(plan.earnedBadgeIds);
    if (unchangedNodes && unchangedBadges) return plan;
    return plan.copyWith(
      completedNodeIds: completedNodeIds,
      earnedBadgeIds: earnedBadgeIds,
    );
  }

  /// Persist the last studied subject for [department] so "Continue" can
  /// resume from the exact subject and checkpoint.
  Future<void> saveLastSubject(String department, String subject) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSubjectKey(department), subject);
    } catch (_) {
      // Persistence failures must not block learning.
    }
  }

  /// Load the last studied subject for [department], if any.
  Future<String?> loadLastSubject(String department) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_lastSubjectKey(department));
    } catch (_) {
      return null;
    }
  }

  String _lastSubjectKey(String department) {
    final key = department.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return 'roadmap_last_subject_$key';
  }

  /// Returns the next uncompleted active/failed [RoadmapNode] for [department],
  /// prioritizing the student's last studied subject, then any subject with
  /// saved progress, and finally the first available subject.
  Future<RoadmapNode?> nextResumeNode(String department) async {
    final nodes = buildRoadmap(department);
    if (nodes.isEmpty) return null;
    final plan = await loadPlan(department);
    final lastSubject = await loadLastSubject(department);

    bool isActionable(RoadmapNode node) {
      final status = getNodeStatus(node, nodes, plan);
      return status == RoadmapNodeStatus.active ||
          status == RoadmapNodeStatus.failed;
    }

    if (lastSubject != null) {
      for (final node in nodes) {
        if (node.subject == lastSubject && isActionable(node)) {
          return node;
        }
      }
    }

    final startedSubjects = nodes
        .where((node) => plan.completedNodeIds.contains(node.id))
        .map((node) => node.subject)
        .toSet();
    for (final node in nodes) {
      if (startedSubjects.contains(node.subject) && isActionable(node)) {
        return node;
      }
    }

    for (final node in nodes) {
      if (isActionable(node)) return node;
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Gate / status computation
  // ═══════════════════════════════════════════════════════════════════════════

  /// Returns the [RoadmapNodeStatus] for [node] given [nodes] and [plan].
  RoadmapNodeStatus getNodeStatus(
    RoadmapNode node,
    List<RoadmapNode> nodes,
    StudyPlan plan,
  ) {
    if (plan.completedNodeIds.contains(node.id)) {
      return RoadmapNodeStatus.completed;
    }

    final index = nodes.indexWhere((n) => n.id == node.id);
    if (index == -1) return RoadmapNodeStatus.locked;
    if (index == 0) return RoadmapNodeStatus.active;

    // Allow each course to start independently while keeping its own steps gated.
    final hasEarlierCheckpointInSubject = nodes
        .take(index)
        .any((candidate) => candidate.subject == node.subject);
    if (!hasEarlierCheckpointInSubject) return RoadmapNodeStatus.active;

    final prev = nodes[index - 1];

    // ── Same-subject chain must be sequential ─────────────────────────────
    final sameSubjectChain =
        prev.subject == node.subject ||
        (prev.type == RoadmapNodeType.integratedNote &&
            node.type == RoadmapNodeType.practiceQuiz &&
            prev.subject == node.subject);

    if (sameSubjectChain) {
      if (!plan.completedNodeIds.contains(prev.id)) {
        return RoadmapNodeStatus.locked;
      }

      // If this is a practice quiz, also require a passing score on the
      // previous quiz in the same subject (or the note for the first quiz).
      if (node.type == RoadmapNodeType.practiceQuiz) {
        final prevQuizIndex = nodes
            .sublist(0, index)
            .lastIndexWhere(
              (n) =>
                  n.type == RoadmapNodeType.practiceQuiz &&
                  n.subject == node.subject,
            );

        if (prevQuizIndex != -1) {
          final prevUnitId = nodes[prevQuizIndex].unitId;
          if (prevUnitId != null) {
            final prevScore = plan.quizScoresByUnit[prevUnitId] ?? 0;
            if (prevScore < RoadmapThresholds.practicePassingScore) {
              return RoadmapNodeStatus.failed;
            }
          }
        } else {
          // First quiz of subject: gate on the note node being completed.
          if (!plan.completedNodeIds.contains(nodes[index - 1].id)) {
            return RoadmapNodeStatus.locked;
          }
        }
      }

      return RoadmapNodeStatus.active;
    }

    // ── Cross-subject / checkpoint gates ─────────────────────────────────

    // Finals: unlocks only when everything before is completed.
    if (node.type == RoadmapNodeType.finalExam) {
      final allBefore = nodes
          .sublist(0, index)
          .where((candidate) => candidate.subject == node.subject)
          .every((n) => plan.completedNodeIds.contains(n.id));
      if (!allBefore) return RoadmapNodeStatus.locked;
      return RoadmapNodeStatus.active;
    }

    // Default: require previous node completed.
    if (!plan.completedNodeIds.contains(prev.id)) {
      return RoadmapNodeStatus.locked;
    }
    return RoadmapNodeStatus.active;
  }

  /// Returns true if [nodeId] can be started right now (gate enforcement).
  bool canStartNode(String nodeId, List<RoadmapNode> nodes, StudyPlan plan) {
    final node = nodes.firstWhere((n) => n.id == nodeId);
    if (plan.completedNodeIds.contains(nodeId)) return false;
    return getNodeStatus(node, nodes, plan) == RoadmapNodeStatus.active;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Completion / scoring
  // ═══════════════════════════════════════════════════════════════════════════

  /// Record that a node was completed.
  ///
  /// Returns a [CompleteNodeResult] with the updated plan, newly earned badges,
  /// and whether the student leveled up. The caller can compute the next
  /// unlocked node by calling [canStartNode] on the remaining nodes.
  Future<CompleteNodeResult> completeNode({
    required String nodeId,
    required List<RoadmapNode> nodes,
    required StudyPlan plan,
    double? quizPercentage,
  }) async {
    final node = nodes.firstWhere((n) => n.id == nodeId);
    final completed = Set<String>.from(plan.completedNodeIds)..add(nodeId);
    var xpGained = 0;
    final scores = Map<String, double>.from(plan.quizScoresByUnit);
    final earned = Set<String>.from(plan.earnedBadgeIds);
    final newBadges = <RoadmapBadge>[];

    switch (node.type) {
      case RoadmapNodeType.integratedNote:
        xpGained = RoadmapThresholds.xpReadNote;
        // Badge: First Steps
        if (!earned.contains('first_note')) {
          earned.add('first_note');
          newBadges.add(RoadmapBadges.firstNote);
        }
        break;
      case RoadmapNodeType.practiceQuiz:
        xpGained = RoadmapThresholds.xpPassQuiz;
        if (quizPercentage != null && node.unitId != null) {
          scores[node.unitId!] = quizPercentage;
        }
        // Badge: Quiz Taker
        if (!earned.contains('first_quiz')) {
          earned.add('first_quiz');
          newBadges.add(RoadmapBadges.firstQuiz);
        }
        // Badge: First Pass (70%+)
        if (quizPercentage != null &&
            quizPercentage >= RoadmapThresholds.practicePassingScore &&
            !earned.contains('first_pass')) {
          earned.add('first_pass');
          newBadges.add(RoadmapBadges.firstPass);
        }
        break;
      case RoadmapNodeType.midExam:
        xpGained = RoadmapThresholds.xpMidTerm;
        // Badge: Mid-Term Conqueror
        if (!earned.contains('mid_term_conqueror')) {
          earned.add('mid_term_conqueror');
          newBadges.add(RoadmapBadges.midTermConqueror);
        }
        break;
      case RoadmapNodeType.finalExam:
        xpGained = RoadmapThresholds.xpFinals;
        // Badge: Final Boss
        if (!earned.contains('final_boss')) {
          earned.add('final_boss');
          newBadges.add(RoadmapBadges.finalBoss);
        }
        break;
    }

    // Badge: finish every checkpoint belonging to one subject.
    final subjectNodes = nodes.where((n) => n.subject == node.subject).toList();
    final subjectCompleted = subjectNodes.every(
      (n) => completed.contains(n.id),
    );
    if (node.type != RoadmapNodeType.midExam &&
        subjectCompleted &&
        !earned.contains(RoadmapBadges.subjectFinisher.id)) {
      earned.add(RoadmapBadges.subjectFinisher.id);
      newBadges.add(RoadmapBadges.subjectFinisher);
    }

    // Badge: Streak milestones
    if (plan.streak >= 3 && !earned.contains('streak_3')) {
      earned.add('streak_3');
      newBadges.add(RoadmapBadges.streak3);
    }
    if (plan.streak >= 7 && !earned.contains('streak_7')) {
      earned.add('streak_7');
      newBadges.add(RoadmapBadges.streak7);
    }

    // Add badge XP rewards
    var badgeXp = 0;
    for (final badge in newBadges) {
      badgeXp += badge.xpReward;
    }
    xpGained += badgeXp;

    // Compute level from XP.
    final totalXp = plan.xp + xpGained;
    final newLevel = (totalXp ~/ 100) + 1;
    final leveledUp = newLevel > plan.level;

    final updatedPlan = plan.copyWith(
      completedNodeIds: completed,
      quizScoresByUnit: scores,
      xp: totalXp,
      level: newLevel,
      isRoadmapStarted: true,
      earnedBadgeIds: earned,
    );

    await savePlan(updatedPlan);

    return CompleteNodeResult(
      plan: updatedPlan,
      newBadges: newBadges,
      leveledUp: leveledUp,
    );
  }

  /// Record a failed quiz attempt (score below passing threshold).
  ///
  /// Returns a [GateResult] with the retry message.
  GateResult failQuiz({
    required double percentage,
    required double passingScore,
  }) {
    final needed = (passingScore - percentage).toStringAsFixed(0);
    return GateResult(
      passed: false,
      message:
          'You scored ${percentage.toStringAsFixed(0)}%. You need $needed% more to continue.',
      unlockedNodeId: null,
      xpGained: 0,
    );
  }

  /// Record a passed quiz attempt.
  ///
  /// Returns a [GateResult] with the next unlocked node id.
  GateResult passQuiz({
    required double percentage,
    required String? nextNodeId,
  }) {
    return GateResult(
      passed: true,
      message: 'Passed! You unlocked the next checkpoint.',
      unlockedNodeId: nextNodeId,
      xpGained: RoadmapThresholds.xpPassQuiz,
    );
  }

  /// Update streak based on today's date.
  StudyPlan updateStreak(StudyPlan plan) {
    final today = DateTime.now().toIso8601String().split('T').first;
    if (plan.lastStudyDate == today) return plan;
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .split('T')
        .first;
    final newStreak = plan.lastStudyDate == yesterday ? plan.streak + 1 : 1;
    return plan.copyWith(streak: newStreak, lastStudyDate: today);
  }

  /// Check in once per local calendar day and reward the study habit.
  Future<StudyPlan> checkIn(StudyPlan plan) async {
    final updatedStreak = updateStreak(plan);
    if (updatedStreak.lastStudyDate == plan.lastStudyDate) return plan;
    final earnedBadgeIds = Set<String>.from(plan.earnedBadgeIds);
    var bonusXp = 0;
    if (updatedStreak.streak >= 3 &&
        earnedBadgeIds.add(RoadmapBadges.streak3.id)) {
      bonusXp += RoadmapBadges.streak3.xpReward;
    }
    if (updatedStreak.streak >= 7 &&
        earnedBadgeIds.add(RoadmapBadges.streak7.id)) {
      bonusXp += RoadmapBadges.streak7.xpReward;
    }
    final xp = plan.xp + 5 + bonusXp;
    final updated = updatedStreak.copyWith(
      xp: xp,
      level: (xp ~/ 100) + 1,
      isRoadmapStarted: true,
      earnedBadgeIds: earnedBadgeIds,
    );
    await savePlan(updated);
    return updated;
  }

  /// Clear saved roadmap progress (reset).
  Future<void> reset(String department) async {
    try {
      final file = await _fileFor(department);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
