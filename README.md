# eduethiopia

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
# EduEthiopia

## AI study assistant content

The assistant uses `StudyKnowledgeBase` to search the structured course-note
assets and the compiled practice question bank. It returns ranked, cited source
passages so the same course data can later be supplied to an answer-generation
service. Notes are registered by subject in `StudyKnowledgeBase.notesAssets`;
quiz content is read from `quizUnitsBySubject`, the practice section's existing
source of truth. This is local retrieval, not a connected generative AI service.
PDF-only module files are not text-indexed.

## Roadmap learning game

The mobile-first learning roadmap is available from the dashboard's Mind Map
shortcut. It includes chapter quizzes, XP and ranks, daily streak rewards,
today-only quests, badges, and a roadmap-scoped light/dark preference.

### Run and verify

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```

### Roadmap files

- `lib/features/roadmap/game/`: pure Dart scoring, levels, streaks, quests,
  badges, and chapter definitions.
- `lib/features/roadmap/state/`: immutable persisted state and Riverpod actions.
- `lib/features/roadmap/screens/`: the main roadmap and theme-token preview.
- `lib/features/roadmap/theme/`: roadmap-only colors and theme adaptation.
- `lib/features/roadmap/widgets/`: chapter, quiz, quest, badge, icon, and shell
  components.
- `test/features/roadmap/`: game rules, persistence, and widget tests.

To edit the learning material, update `roadmapChapters` in
`lib/features/roadmap/game/chapters.dart`. Each chapter owns one question,
three answer choices, and the zero-based index of its correct answer. Game
rewards and shared layout values live in `game/constants.dart`.
