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
