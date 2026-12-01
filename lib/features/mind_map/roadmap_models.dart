// Data models for the gamified Study Roadmap (Mind Map).
// The roadmap turns the app's existing subjects, notes, and quizzes into a
// linear, gated learning journey: department → week → subject → units →
// mid-terms → finals. Progress is persisted locally so students can resume.

import 'package:flutter/material.dart';

/// A single checkpoint node on the roadmap.
class RoadmapNode {
  const RoadmapNode({
    required this.id,
    required this.week,
    required this.subject,
    required this.type,
    required this.title,
    this.description,
    this.unitId,
    required this.orderIndex,
    this.nodeIcon,
    this.accentColor,
  });

  /// Stable node identifier, e.g. `week1_subject_notes`.
  final String id;
  /// 1-based week number this node belongs to.
  final int week;
  /// Subject this node belongs to.
  final String subject;
  /// What kind of checkpoint this is.
  final RoadmapNodeType type;
  /// Display title.
  final String title;
  /// Short subtitle / hint shown under the title.
  final String? description;
  /// Quiz unit id when [type] is practice or note-linked content.
  final String? unitId;
  /// Position within the week (used to order nodes).
  final int orderIndex;
  /// Icon for the node (defaults by type if null).
  final IconData? nodeIcon;
  /// Accent color for the node (defaults by type if null).
  final Color? accentColor;

  RoadmapNode copyWith({
    String? id,
    int? week,
    String? subject,
    RoadmapNodeType? type,
    String? title,
    String? description,
    String? unitId,
    int? orderIndex,
    IconData? nodeIcon,
    Color? accentColor,
  }) {
    return RoadmapNode(
      id: id ?? this.id,
      week: week ?? this.week,
      subject: subject ?? this.subject,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      unitId: unitId ?? this.unitId,
      orderIndex: orderIndex ?? this.orderIndex,
      nodeIcon: nodeIcon ?? this.nodeIcon,
      accentColor: accentColor ?? this.accentColor,
    );
  }
}

/// Kinds of checkpoints on the roadmap.
enum RoadmapNodeType {
  /// Read the subject's integrated study note / module PDF.
  integratedNote,
  /// Practice quiz for a unit (gated by passing score).
  practiceQuiz,
  /// Mid-term exam question collection (halfway gate).
  midExam,
  /// Final exams (end gate).
  finalExam,
}

/// Status of a roadmap node from the student's perspective.
enum RoadmapNodeStatus {
  /// Not yet unlocked.
  locked,
  /// Currently available to study / attempt.
  active,
  /// Completed successfully.
  completed,
  /// Attempted but did not meet the passing threshold (can retry).
  failed,
}

/// Persisted roadmap progress for a single student.
class StudyPlan {
  const StudyPlan({
    required this.department,
    required this.currentWeek,
    required this.completedNodeIds,
    required this.quizScoresByUnit,
    this.xp = 0,
    this.level = 1,
    this.streak = 0,
    this.lastStudyDate,
    this.studyDaysPerWeek = 7,
    this.isRoadmapStarted = false,
    this.midExamUnlocked = false,
    this.finalsUnlocked = false,
    this.earnedBadgeIds = const <String>{},
  });

  /// Department the student chose (Freshman / Pre-Engineering / Others).
  final String department;
  /// Current 1-based week index.
  final int currentWeek;
  /// IDs of nodes the student has completed.
  final Set<String> completedNodeIds;
  /// Best percentage score per unit id.
  final Map<String, double> quizScoresByUnit;
  /// Total experience points earned.
  final int xp;
  /// Current level derived from XP.
  final int level;
  /// Consecutive days studied.
  final int streak;
  /// Last date the student studied (ISO string).
  final String? lastStudyDate;
  /// Preferred number of study days within each roadmap week (1-7).
  final int studyDaysPerWeek;
  /// Whether the roadmap journey has been started.
  final bool isRoadmapStarted;
  /// Whether the mid-term collection has been unlocked.
  final bool midExamUnlocked;
  /// Whether finals have been unlocked.
  final bool finalsUnlocked;

  /// IDs of badges the student has earned.
  final Set<String> earnedBadgeIds;

  /// Percentage of all roadmap nodes completed (0-100).
  double completionPercent(int totalNodes) {
    if (totalNodes == 0) return 0;
    return (completedNodeIds.length / totalNodes) * 100;
  }

  StudyPlan copyWith({
    String? department,
    int? currentWeek,
    Set<String>? completedNodeIds,
    Map<String, double>? quizScoresByUnit,
    int? xp,
    int? level,
    int? streak,
    String? lastStudyDate,
    int? studyDaysPerWeek,
    bool? isRoadmapStarted,
    bool? midExamUnlocked,
    bool? finalsUnlocked,
    Set<String>? earnedBadgeIds,
  }) {
    return StudyPlan(
      department: department ?? this.department,
      currentWeek: currentWeek ?? this.currentWeek,
      completedNodeIds: completedNodeIds ?? Set<String>.from(this.completedNodeIds),
      quizScoresByUnit: quizScoresByUnit ?? Map<String, double>.from(this.quizScoresByUnit),
      xp: xp ?? this.xp,
      level: level ?? this.level,
      streak: streak ?? this.streak,
      lastStudyDate: lastStudyDate ?? this.lastStudyDate,
      studyDaysPerWeek: studyDaysPerWeek ?? this.studyDaysPerWeek,
      isRoadmapStarted: isRoadmapStarted ?? this.isRoadmapStarted,
      midExamUnlocked: midExamUnlocked ?? this.midExamUnlocked,
      finalsUnlocked: finalsUnlocked ?? this.finalsUnlocked,
      earnedBadgeIds: earnedBadgeIds ?? Set<String>.from(this.earnedBadgeIds),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'department': department,
      'currentWeek': currentWeek,
      'completedNodeIds': completedNodeIds.toList(),
      'quizScoresByUnit': quizScoresByUnit,
      'xp': xp,
      'level': level,
      'streak': streak,
      'lastStudyDate': lastStudyDate,
      'studyDaysPerWeek': studyDaysPerWeek,
      'isRoadmapStarted': isRoadmapStarted,
      'midExamUnlocked': midExamUnlocked,
      'finalsUnlocked': finalsUnlocked,
      'earnedBadgeIds': earnedBadgeIds.toList(),
    };
  }

  factory StudyPlan.fromJson(Map<String, dynamic> json) {
    return StudyPlan(
      department: json['department'] as String? ?? 'Freshman',
      currentWeek: (json['currentWeek'] as num?)?.toInt() ?? 1,
      completedNodeIds: (json['completedNodeIds'] as List<dynamic>?)
              ?.cast<String>()
              .toSet() ??
          <String>{},
      quizScoresByUnit: (json['quizScoresByUnit'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, (v as num).toDouble())) ??
          <String, double>{},
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      lastStudyDate: json['lastStudyDate'] as String?,
      studyDaysPerWeek: ((json['studyDaysPerWeek'] as num?)?.toInt() ?? 7)
          .clamp(1, 7)
          .toInt(),
      isRoadmapStarted: json['isRoadmapStarted'] as bool? ?? false,
      midExamUnlocked: json['midExamUnlocked'] as bool? ?? false,
      finalsUnlocked: json['finalsUnlocked'] as bool? ?? false,
      earnedBadgeIds: (json['earnedBadgeIds'] as List<dynamic>?)
              ?.cast<String>()
              .toSet() ??
          <String>{},
    );
  }
}

/// Result of attempting to unlock / pass a gate.
class GateResult {
  const GateResult({
    required this.passed,
    required this.message,
    this.unlockedNodeId,
    this.xpGained = 0,
  });

  final bool passed;
  final String message;
  final String? unlockedNodeId;
  final int xpGained;
}

/// Badge/achievement earned by the student.
class RoadmapBadge {
  const RoadmapBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.xpReward,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int xpReward;
}

/// Registry of all badges and their unlock conditions.
class RoadmapBadges {
  RoadmapBadges._();
  static final RoadmapBadges instance = RoadmapBadges._();

  static final firstNote = RoadmapBadge(
    id: 'first_note',
    title: 'First Steps',
    description: 'Read your first set of study notes.',
    icon: Icons.menu_book_rounded,
    color: const Color(0xFF356B9A),
    xpReward: 5,
  );

  static final firstQuiz = RoadmapBadge(
    id: 'first_quiz',
    title: 'Quiz Taker',
    description: 'Complete your first practice quiz.',
    icon: Icons.quiz_rounded,
    color: const Color(0xFF79508E),
    xpReward: 10,
  );

  static final firstPass = RoadmapBadge(
    id: 'first_pass',
    title: 'First Pass',
    description: 'Score 70% or higher on a practice quiz.',
    icon: Icons.check_circle_rounded,
    color: const Color(0xFF087B50),
    xpReward: 15,
  );

  static final weekWarrior = RoadmapBadge(
    id: 'week_warrior',
    title: 'Week Warrior',
    description: 'Complete all checkpoints in a single week.',
    icon: Icons.local_fire_department_rounded,
    color: const Color(0xFFA46B26),
    xpReward: 25,
  );

  static final midTermConqueror = RoadmapBadge(
    id: 'mid_term_conqueror',
    title: 'Mid-Term Conqueror',
    description: 'Unlock the mid-term exam collection.',
    icon: Icons.assignment_rounded,
    color: const Color(0xFF8E2437),
    xpReward: 40,
  );

  static final finalBoss = RoadmapBadge(
    id: 'final_boss',
    title: 'Final Boss',
    description: 'Complete the final exams checkpoint.',
    icon: Icons.fact_check_rounded,
    color: const Color(0xFF176246),
    xpReward: 100,
  );

  static final streak3 = RoadmapBadge(
    id: 'streak_3',
    title: 'On a Roll',
    description: 'Study for 3 consecutive days.',
    icon: Icons.trending_up_rounded,
    color: const Color(0xFF356B9A),
    xpReward: 20,
  );

  static final streak7 = RoadmapBadge(
    id: 'streak_7',
    title: 'Study Streak',
    description: 'Study for 7 consecutive days.',
    icon: Icons.local_fire_department_rounded,
    color: const Color(0xFF087B50),
    xpReward: 50,
  );

  /// All badges in order.
  static final List<RoadmapBadge> all = [
    firstNote,
    firstQuiz,
    firstPass,
    weekWarrior,
    midTermConqueror,
    finalBoss,
    streak3,
    streak7,
  ];

  /// Lookup a badge by id.
  static RoadmapBadge? byId(String id) {
    try {
      return all.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// Passing threshold (percentage) and XP rewards for roadmap gates.
class RoadmapThresholds {
  RoadmapThresholds._();

  /// Minimum percentage to pass a unit practice quiz and unlock the next node.
  static const double practicePassingScore = 70.0;

  /// XP awarded for completing a note read.
  static const int xpReadNote = 10;
  /// XP awarded for passing a practice quiz.
  static const int xpPassQuiz = 25;
  /// XP awarded for unlocking mid-term.
  static const int xpMidTerm = 50;
  /// XP awarded for completing finals.
  static const int xpFinals = 100;
}
