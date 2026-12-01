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
