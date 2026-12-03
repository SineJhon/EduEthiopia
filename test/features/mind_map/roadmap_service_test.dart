import 'package:eduethiopia/core/study_notes_catalog.dart';
import 'package:eduethiopia/core/course_catalog.dart';
import 'package:eduethiopia/features/modules/practice/quiz_data.dart';
import 'package:eduethiopia/features/mind_map/roadmap_models.dart';
import 'package:eduethiopia/features/mind_map/roadmap_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    final englishNoteUnits = StudyNotesCatalog.unitsFor(
      'Freshman',
      'Communicative English Language Skills',
    );

    expect(englishNodes.first.type, RoadmapNodeType.integratedNote);
    expect(englishNodes[1].type, RoadmapNodeType.integratedNote);
    expect(englishNodes[1].unitId, englishNoteUnits[0].id);
    expect(englishNodes[2].type, RoadmapNodeType.practiceQuiz);
    expect(englishNodes[2].unitId, englishUnits[0].unitId);
    expect(englishNodes[3].type, RoadmapNodeType.integratedNote);
    expect(englishNodes[3].unitId, englishNoteUnits[1].id);
    expect(englishNodes[4].type, RoadmapNodeType.practiceQuiz);

    final midIndex = englishNodes.indexWhere(
      (node) => node.type == RoadmapNodeType.midExam,
    );
    expect(englishNodes[midIndex - 1].type, RoadmapNodeType.practiceQuiz);
    expect(englishNodes[midIndex - 1].unitId, englishUnits[1].unitId);
    expect(englishNodes[midIndex + 1].type, RoadmapNodeType.integratedNote);
    expect(englishNodes[midIndex + 1].unitId, englishNoteUnits[2].id);
    expect(
      englishNodes[englishNodes.length - 2].unitId,
      englishUnits.last.unitId,
    );
    expect(englishNodes.last.type, RoadmapNodeType.finalExam);
    expect(
      nodes[nodes.indexOf(englishNodes.last) + 1].subject,
      'General Psychology',
    );
    expect(nodes.last.type, RoadmapNodeType.finalExam);
  });

  test('odd unit counts place mid exercises after half the units', () {
    final nodes = RoadmapService.instance
        .buildRoadmap('Freshman')
        .where((node) => node.subject == 'Logic and Critical Thinking')
        .toList();
    final midIndex = nodes.indexWhere(
      (node) => node.type == RoadmapNodeType.midExam,
    );
    final units = StudyNotesCatalog.unitsFor(
      'Freshman',
      'Logic and Critical Thinking',
    );
    final unitCount = units.length;

    expect(unitCount, 5);
    expect(nodes[midIndex - 1].type, RoadmapNodeType.practiceQuiz);
    expect(nodes[midIndex - 1].title, 'Chapter 2 Practice');
    expect(nodes[midIndex + 1].title, 'Chapter 3 Notes');
  });

  test('roadmap unit count and names come from Notes resources', () {
    final englishNotes = StudyNotesCatalog.unitsFor(
      'Freshman',
      'Communicative English Language Skills',
    );
    final englishNodes = RoadmapService.instance
        .buildRoadmap('Freshman')
        .where(
          (node) => node.subject == 'Communicative English Language Skills',
        )
        .toList();

    expect(englishNotes, hasLength(5));
    expect(englishNotes.first.title, 'Active and Passive Voice');
    expect(
      englishNodes
          .where(
            (node) =>
                node.type == RoadmapNodeType.integratedNote &&
                node.unitId != null,
          )
          .map((node) => node.title)
          .first,
      'Active and Passive Voice Notes',
    );
    expect(
      englishNodes
          .where((node) => node.type == RoadmapNodeType.practiceQuiz)
          .map((node) => node.title)
          .first,
      'Active and Passive Voice Practice',
    );
  });

  test('each Notes unit has a matching practice checkpoint', () {
    final service = RoadmapService.instance;
    for (final department in ['Freshman', 'Pre-Engineering', 'Others']) {
      final nodes = service.buildRoadmap(department);
      for (final subject in courseSubjectsForDepartment(department)) {
        final noteUnits = StudyNotesCatalog.unitsFor(department, subject);
        final expectedUnitCount = noteUnits.isEmpty
            ? quizUnitsForSubject(subject).length
            : noteUnits.length;
        final subjectNodes = nodes
            .where((node) => node.subject == subject)
            .toList();

        expect(
          subjectNodes
              .where(
                (node) =>
                    node.type == RoadmapNodeType.integratedNote &&
                    node.unitId != null,
              )
              .length,
          expectedUnitCount,
          reason: '$department / $subject note units',
        );
        expect(
          subjectNodes
              .where((node) => node.type == RoadmapNodeType.practiceQuiz)
              .length,
          expectedUnitCount,
          reason: '$department / $subject practice units',
        );
      }
    }
  });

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
              StudyNotesCatalog.unitsFor(
                'Freshman',
                'Communicative English Language Skills',
              ).first.id,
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
