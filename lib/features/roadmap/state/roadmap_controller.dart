import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/course_catalog.dart';
import '../game/chapters.dart';
import '../game/constants.dart';
import '../game/game_rules.dart';
import 'roadmap_state.dart';

final roadmapClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final roadmapDepartmentSelectionProvider =
    NotifierProvider<RoadmapDepartmentSelection, String>(
      RoadmapDepartmentSelection.new,
    );

class RoadmapDepartmentSelection extends Notifier<String> {
  @override
  String build() => 'Freshman';

  void select(String department) {
    if (!courseSubjectsByDepartment.containsKey(department) ||
        state == department) {
      return;
    }
    state = department;
  }
}

final roadmapControllerProvider =
    AsyncNotifierProvider<RoadmapController, RoadmapState>(
      RoadmapController.new,
    );

class RoadmapActionResult {
  const RoadmapActionResult({
    required this.success,
    this.xpGained = 0,
    this.gemsGained = 0,
    this.previousLevel = 1,
    this.currentLevel = 1,
    this.newlyUnlockedBadgeIds = const {},
  });

  final bool success;
  final int xpGained;
  final int gemsGained;
  final int previousLevel;
  final int currentLevel;
  final Set<String> newlyUnlockedBadgeIds;

  bool get leveledUp => currentLevel > previousLevel;
}

class RoadmapController extends AsyncNotifier<RoadmapState> {
  String _activeDepartment = 'Freshman';

  @override
  Future<RoadmapState> build() async {
    final department = ref.watch(roadmapDepartmentSelectionProvider);
    _activeDepartment = department;
    final now = ref.read(roadmapClockProvider)();
    RoadmapState loaded;
    var shouldPersist = false;
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(
        roadmapStateStorageKeyForDepartment(department),
      );
      if (raw == null) {
        final legacyTheme = preferences.getString('roadmap_theme_override_v1');
        loaded = RoadmapState.initial(now: now).copyWith(
          themePreference: switch (legacyTheme) {
            'light' => RoadmapThemePreference.light,
            'dark' => RoadmapThemePreference.dark,
            _ => RoadmapThemePreference.system,
          },
        );
        shouldPersist = legacyTheme != null;
      } else {
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Roadmap state must be a JSON object.');
        }
        loaded = RoadmapState.fromJson(decoded, now: now);
      }
    } catch (_) {
      loaded = RoadmapState.initial(now: now);
      shouldPersist = true;
    }

    final normalized = _forLocalDate(loaded, now);
    final badgeState = _withNewBadges(normalized).state;
    final badgesChanged =
        badgeState.unlockedBadgeIds.length !=
            normalized.unlockedBadgeIds.length ||
        !badgeState.unlockedBadgeIds.containsAll(normalized.unlockedBadgeIds);
    if (shouldPersist || !identical(normalized, loaded) || badgesChanged) {
      await _persist(badgeState, department: department);
    }
    return badgeState;
  }

  Future<RoadmapState> refreshForNewDay({DateTime? now}) {
    return _currentFor(now ?? ref.read(roadmapClockProvider)());
  }

  Future<RoadmapActionResult> claimStreak({DateTime? now}) async {
    final timestamp = now ?? ref.read(roadmapClockProvider)();
    final current = await _currentFor(timestamp);
    final claim = claimDailyStreak(
      currentStreak: current.streak,
      lastClaimDate: current.lastClaimDate,
      now: timestamp,
    );
    if (!claim.claimed) return _noAction(current);

    final previousLevel = current.level;
    final candidate = current.copyWith(
      xp: current.xp + claim.xpReward,
      gems: current.gems + claim.gemReward,
      streak: claim.streak,
      lastClaimDate: claim.lastClaimDate,
      todayXp: current.todayXp + claim.xpReward,
    );
    final badgeUpdate = _withNewBadges(candidate);
    await _commit(badgeUpdate.state);
    return RoadmapActionResult(
      success: true,
      xpGained: claim.xpReward,
      gemsGained: claim.gemReward,
      previousLevel: previousLevel,
      currentLevel: badgeUpdate.state.level,
      newlyUnlockedBadgeIds: badgeUpdate.newIds,
    );
  }

  Future<RoadmapActionResult> completeChapter({
    required String chapterId,
    required int stars,
    DateTime? now,
  }) async {
    final timestamp = now ?? ref.read(roadmapClockProvider)();
    final current = await _currentFor(timestamp);
    if (stars < 1 ||
        stars > 3 ||
        current.currentChapter >= roadmapChapters.length) {
      return _noAction(current);
    }
    final chapter = roadmapChapters[current.currentChapter];
    if (chapter.id != chapterId ||
        current.starsByChapter.containsKey(chapterId)) {
      return _noAction(current);
    }

    final xpReward = quizXpForStars(stars);
    final updatedStars = Map<String, int>.from(current.starsByChapter)
      ..[chapterId] = stars;
    final previousLevel = current.level;
    final candidate = current.copyWith(
      xp: current.xp + xpReward,
      gems: current.gems + RoadmapGameConstants.chapterGemReward,
      currentChapter: current.currentChapter + 1,
      starsByChapter: updatedStars,
      todayXp: current.todayXp + xpReward,
      todayChaptersDone: current.todayChaptersDone + 1,
    );
    final badgeUpdate = _withNewBadges(candidate);
    await _commit(badgeUpdate.state);
    return RoadmapActionResult(
      success: true,
      xpGained: xpReward,
      gemsGained: RoadmapGameConstants.chapterGemReward,
      previousLevel: previousLevel,
      currentLevel: badgeUpdate.state.level,
      newlyUnlockedBadgeIds: badgeUpdate.newIds,
    );
  }

  Future<RoadmapActionResult> claimQuest({
    required String questId,
    DateTime? now,
  }) async {
    final timestamp = now ?? ref.read(roadmapClockProvider)();
    final current = await _currentFor(timestamp);
    final claim = claimDailyQuest(
      questId: questId,
      todayXp: current.todayXp,
      todayChaptersDone: current.todayChaptersDone,
      claimedQuestIds: current.claimedQuestIds,
    );
    if (!claim.claimed) return _noAction(current);

    final candidate = current.copyWith(
      gems: current.gems + claim.gemReward,
      claimedQuestIds: claim.claimedQuestIds,
    );
    final badgeUpdate = _withNewBadges(candidate);
    await _commit(badgeUpdate.state);
    return RoadmapActionResult(
      success: true,
      gemsGained: claim.gemReward,
      previousLevel: current.level,
      currentLevel: badgeUpdate.state.level,
      newlyUnlockedBadgeIds: badgeUpdate.newIds,
    );
  }

  Future<void> setThemePreference(RoadmapThemePreference preference) async {
    final current = state.requireValue;
    await _commit(current.copyWith(themePreference: preference));
  }

  Future<RoadmapState> _currentFor(DateTime now) async {
    final current = state.requireValue;
    final normalized = _forLocalDate(current, now);
    if (!identical(current, normalized)) await _commit(normalized);
    return normalized;
  }

  RoadmapState _forLocalDate(RoadmapState current, DateTime now) {
    final today = localDateKey(now);
    if (current.todayDate == today) return current;
    return current.copyWith(
      todayDate: today,
      todayXp: 0,
      todayChaptersDone: 0,
      claimedQuestIds: const {},
    );
  }

  ({RoadmapState state, Set<String> newIds}) _withNewBadges(
    RoadmapState candidate,
  ) {
    final eligible = unlockedRoadmapBadges(
      chaptersDone: candidate.currentChapter,
      streak: candidate.streak,
      xp: candidate.xp,
      gems: candidate.gems,
      starsByChapter: candidate.starsByChapter,
    );
    final newIds = eligible.difference(candidate.unlockedBadgeIds);
    return (
      state: candidate.copyWith(
        unlockedBadgeIds: {...candidate.unlockedBadgeIds, ...eligible},
      ),
      newIds: Set.unmodifiable(newIds),
    );
  }

  RoadmapActionResult _noAction(RoadmapState current) {
    return RoadmapActionResult(
      success: false,
      previousLevel: current.level,
      currentLevel: current.level,
    );
  }

  Future<void> _commit(RoadmapState next) async {
    state = AsyncData(next);
    await _persist(next);
  }

  Future<void> _persist(RoadmapState value, {String? department}) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        roadmapStateStorageKeyForDepartment(department ?? _activeDepartment),
        jsonEncode(value.toJson()),
      );
    } catch (_) {
      // Keep progress in memory if local storage is unavailable.
    }
  }
}
