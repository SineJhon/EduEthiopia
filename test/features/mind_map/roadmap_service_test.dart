import 'dart:convert';

import 'package:eduethiopia/core/course_catalog.dart';
import 'package:eduethiopia/features/modules/practice/quiz_data.dart';
import 'package:eduethiopia/features/modules/study_knowledge_base.dart';
import 'package:eduethiopia/features/mind_map/roadmap_models.dart';
import 'package:eduethiopia/features/mind_map/roadmap_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('roadmap checkpoints are course-based, not week-based', () {
    final nodes = RoadmapService.instance.buildRoadmap('Freshman');

    expect(nodes, isNotEmpty);
    expect(
      nodes.every((node) => !node.id.startsWith(RegExp(r'w\d+_'))),
      isTrue,
    );
    expect(nodes.any((node) => node.subject == 'General Psychology'), isTrue);
  });

  test('subjects progress from integrated notes through each unit', () {
    final service = RoadmapService.instance;
    final nodes = service.buildRoadmap('Freshman');
    final englishNodes = nodes
        .where(
          (node) => node.subject == 'Communicative English Language Skills',
        )
        .toList();
    final englishUnits = quizUnitsForSubject(
      'Communicative English Language Skills',
    );

    expect(englishNodes.first.type, RoadmapNodeType.integratedNote);
    expect(englishNodes[1].type, RoadmapNodeType.integratedNote);
    expect(englishNodes[1].unitId, englishUnits[0].unitId);
    expect(englishNodes[2].type, RoadmapNodeType.practiceQuiz);
    expect(englishNodes[2].unitId, englishUnits[0].unitId);
    expect(englishNodes[3].type, RoadmapNodeType.integratedNote);
    expect(englishNodes[3].unitId, englishUnits[1].unitId);
    expect(englishNodes[4].type, RoadmapNodeType.practiceQuiz);

    final midIndex = englishNodes.indexWhere(
      (node) => node.type == RoadmapNodeType.midExam,
    );
    expect(englishNodes[midIndex - 1].type, RoadmapNodeType.practiceQuiz);
    expect(englishNodes[midIndex - 1].unitId, englishUnits[1].unitId);
    expect(englishNodes[midIndex + 1].type, RoadmapNodeType.integratedNote);
    expect(englishNodes[midIndex + 1].unitId, englishUnits[2].unitId);
    expect(nodes.last.type, RoadmapNodeType.finalExam);
  });

  test('even unit counts place mid exercises after half the units', () {
    final nodes = RoadmapService.instance
        .buildRoadmap('Freshman')
        .where((node) => node.subject == 'Logic and Critical Thinking')
        .toList();
    final midIndex = nodes.indexWhere(
      (node) => node.type == RoadmapNodeType.midExam,
    );
    final units = quizUnitsForSubject('Logic and Critical Thinking');
    final unitCount = units.length;

    expect(unitCount, 6);
    expect(nodes[midIndex - 1].type, RoadmapNodeType.practiceQuiz);
    expect(nodes[midIndex - 1].unitId, units[unitCount ~/ 2 - 1].unitId);
    expect(nodes[midIndex + 1].unitId, units[unitCount ~/ 2].unitId);
  });

  test(
    'unit note indices resolve to bundled notes for every subject',
    () async {
      final subjects = courseSubjectsByDepartment.values
          .expand((items) => items)
          .toSet();

      for (final subject in subjects) {
        final content = jsonDecode(
          await rootBundle.loadString(
            StudyKnowledgeBase.notesAssetForSubject(subject),
          ),
        ) as Map<String, dynamic>;
        final noteUnits = content['units'] as List<dynamic>;
        final quizUnits = quizUnitsForSubject(subject);

        for (var index = 0; index < quizUnits.length; index++) {
          final noteIndex = RoadmapService.notesIndexForUnit(subject, index);
          expect(
            noteIndex,
            inInclusiveRange(0, noteUnits.length - 1),
            reason: '$subject: ${quizUnits[index].title}',
          );
        }
      }

      final appliedMathUnits = quizUnitsForSubject('Applied Mathematics I');
      expect(RoadmapService.notesIndexForUnit('Applied Mathematics I', 10), 11);
      expect(RoadmapService.notesIndexForUnit('Applied Mathematics I', 11), 12);

      final appliedMathNodes = RoadmapService.instance
          .buildRoadmap('Pre-Engineering')
          .where((node) => node.subject == 'Applied Mathematics I');
      final arcLengthNotes = appliedMathNodes.firstWhere(
        (node) =>
            node.type == RoadmapNodeType.integratedNote &&
            node.unitId == appliedMathUnits[10].unitId,
      );
      expect(
        RoadmapService.notesIndexForUnit(
          'Applied Mathematics I',
          appliedMathUnits.indexWhere(
            (unit) => unit.unitId == arcLengthNotes.unitId,
          ),
        ),
        11,
      );
    },
  );

  test('unit notes gate the matching practice quiz', () {
    final service = RoadmapService.instance;
    final nodes = service.buildRoadmap('Freshman');
    final integratedNote = nodes.firstWhere(
      (node) =>
          node.subject == 'Communicative English Language Skills' &&
          node.type == RoadmapNodeType.integratedNote &&
          node.unitId == null,
    );
    final unitNote = nodes.firstWhere(
      (node) =>
          node.subject == 'Communicative English Language Skills' &&
          node.type == RoadmapNodeType.integratedNote &&
          node.unitId ==
              quizUnitsForSubject('Communicative English Language Skills')
                  .first
                  .unitId,
    );
    final quiz = nodes.firstWhere(
      (node) =>
          node.subject == 'Communicative English Language Skills' &&
          node.type == RoadmapNodeType.practiceQuiz &&
          node.unitId ==
              quizUnitsForSubject('Communicative English Language Skills')
                  .first
                  .unitId,
    );
    var plan = StudyPlan(
      department: 'Freshman',
      completedNodeIds: const {},
      quizScoresByUnit: const {},
    );

    expect(
      service.getNodeStatus(unitNote, nodes, plan),
      RoadmapNodeStatus.locked,
    );
    plan = plan.copyWith(completedNodeIds: {integratedNote.id});
    expect(
      service.getNodeStatus(unitNote, nodes, plan),
      RoadmapNodeStatus.active,
    );
    expect(service.getNodeStatus(quiz, nodes, plan), RoadmapNodeStatus.locked);
    plan = plan.copyWith(completedNodeIds: {integratedNote.id, unitNote.id});
    expect(service.getNodeStatus(quiz, nodes, plan), RoadmapNodeStatus.active);
  });

  test('legacy saved plans discard the obsolete current week field', () {
    final plan = StudyPlan.fromJson({
      'department': 'Freshman',
      'currentWeek': 4,
      'studyDates': <String>['2026-12-01'],
      'completedNodeIds': <String>[],
      'quizScoresByUnit': <String, double>{},
    });

    final json = plan.toJson();
    expect(json.containsKey('currentWeek'), isFalse);
    expect(json.containsKey('studyDates'), isFalse);
  });
}
