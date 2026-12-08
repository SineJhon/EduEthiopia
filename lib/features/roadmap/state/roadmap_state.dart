import '../game/chapters.dart';
import '../game/game_rules.dart';

const roadmapStateVersion = 1;
const roadmapStateStorageKey = 'roadmap_game_state_v1';

String roadmapStateStorageKeyForDepartment(String department) {
  if (department == 'Freshman') return roadmapStateStorageKey;
  final slug = department
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  return '${roadmapStateStorageKey}_$slug';
}

enum RoadmapThemePreference { system, light, dark }

/// Immutable snapshot of all persisted roadmap progress.
class RoadmapState {
  RoadmapState({
    required this.xp,
    required this.gems,
    required this.streak,
    required this.lastClaimDate,
    required this.currentChapter,
    required Map<String, int> starsByChapter,
    required this.todayDate,
    required this.todayXp,
    required this.todayChaptersDone,
    required Set<String> claimedQuestIds,
    required Set<String> unlockedBadgeIds,
    required this.themePreference,
  }) : starsByChapter = Map.unmodifiable(starsByChapter),
       claimedQuestIds = Set.unmodifiable(claimedQuestIds),
       unlockedBadgeIds = Set.unmodifiable(unlockedBadgeIds);

  factory RoadmapState.initial({DateTime? now}) {
    return RoadmapState(
      xp: 0,
      gems: 0,
      streak: 0,
      lastClaimDate: null,
      currentChapter: 0,
      starsByChapter: const {},
      todayDate: localDateKey(now ?? DateTime.now()),
      todayXp: 0,
      todayChaptersDone: 0,
      claimedQuestIds: const {},
      unlockedBadgeIds: const {},
      themePreference: RoadmapThemePreference.system,
    );
  }

  factory RoadmapState.fromJson(
    Map<String, dynamic> json, {
    required DateTime now,
  }) {
    if (json['version'] != roadmapStateVersion) {
      throw FormatException('Unsupported roadmap state version.');
    }
    final defaults = RoadmapState.initial(now: now);
    final rawStars = json['starsByChapter'];
    final stars = <String, int>{};
    if (rawStars is Map) {
      for (final entry in rawStars.entries) {
        if (entry.key is String &&
            entry.value is int &&
            (entry.value as int) >= 1 &&
            (entry.value as int) <= 3) {
          stars[entry.key as String] = entry.value as int;
        }
      }
    }

    final maxChapter = roadmapChapters.length;
    final currentChapter = _nonNegativeInt(
      json['currentChapter'],
      0,
    ).clamp(0, maxChapter).toInt();
    final themePreference = switch (json['themePreference']) {
      'light' => RoadmapThemePreference.light,
      'dark' => RoadmapThemePreference.dark,
      _ => RoadmapThemePreference.system,
    };

    return RoadmapState(
      xp: _nonNegativeInt(json['xp'], defaults.xp),
      gems: _nonNegativeInt(json['gems'], defaults.gems),
      streak: _nonNegativeInt(json['streak'], defaults.streak),
      lastClaimDate: json['lastClaimDate'] is String
          ? json['lastClaimDate'] as String
          : null,
      currentChapter: currentChapter,
      starsByChapter: stars,
      todayDate: json['todayDate'] is String
          ? json['todayDate'] as String
          : defaults.todayDate,
      todayXp: _nonNegativeInt(json['todayXp'], defaults.todayXp),
      todayChaptersDone: _nonNegativeInt(
        json['todayChaptersDone'],
        defaults.todayChaptersDone,
      ),
      claimedQuestIds: _stringSet(json['claimedQuestIds']),
      unlockedBadgeIds: _stringSet(json['unlockedBadgeIds']),
      themePreference: themePreference,
    );
  }

  final int xp;
  final int gems;
  final int streak;
  final String? lastClaimDate;
  final int currentChapter;
  final Map<String, int> starsByChapter;
  final String todayDate;
  final int todayXp;
  final int todayChaptersDone;
  final Set<String> claimedQuestIds;
  final Set<String> unlockedBadgeIds;
  final RoadmapThemePreference themePreference;

  int get level => levelForXp(xp);
  int get xpInLevel => roadmapXpInLevel(xp);

  Map<String, Object?> toJson() => {
    'version': roadmapStateVersion,
    'xp': xp,
    'gems': gems,
    'streak': streak,
    'lastClaimDate': lastClaimDate,
    'currentChapter': currentChapter,
    'starsByChapter': starsByChapter,
    'todayDate': todayDate,
    'todayXp': todayXp,
    'todayChaptersDone': todayChaptersDone,
    'claimedQuestIds': claimedQuestIds.toList()..sort(),
    'unlockedBadgeIds': unlockedBadgeIds.toList()..sort(),
    'themePreference': themePreference.name,
  };

  RoadmapState copyWith({
    int? xp,
    int? gems,
    int? streak,
    String? lastClaimDate,
    int? currentChapter,
    Map<String, int>? starsByChapter,
    String? todayDate,
    int? todayXp,
    int? todayChaptersDone,
    Set<String>? claimedQuestIds,
    Set<String>? unlockedBadgeIds,
    RoadmapThemePreference? themePreference,
  }) {
    return RoadmapState(
      xp: xp ?? this.xp,
      gems: gems ?? this.gems,
      streak: streak ?? this.streak,
      lastClaimDate: lastClaimDate ?? this.lastClaimDate,
      currentChapter: currentChapter ?? this.currentChapter,
      starsByChapter: starsByChapter ?? this.starsByChapter,
      todayDate: todayDate ?? this.todayDate,
      todayXp: todayXp ?? this.todayXp,
      todayChaptersDone: todayChaptersDone ?? this.todayChaptersDone,
      claimedQuestIds: claimedQuestIds ?? this.claimedQuestIds,
      unlockedBadgeIds: unlockedBadgeIds ?? this.unlockedBadgeIds,
      themePreference: themePreference ?? this.themePreference,
    );
  }
}

int _nonNegativeInt(Object? value, int fallback) {
  return value is int && value >= 0 ? value : fallback;
}

Set<String> _stringSet(Object? value) {
  if (value is! Iterable) return const {};
  return value.whereType<String>().toSet();
}

// Avoid a field/getter name collision with the pure game function.
int roadmapXpInLevel(int xp) => xpInLevel(xp);
