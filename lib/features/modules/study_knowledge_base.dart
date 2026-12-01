import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'practice/quiz_data.dart';

enum StudyKnowledgeKind { notes, questionBank }

class StudyKnowledgeDocument {
  const StudyKnowledgeDocument({
    required this.id,
    required this.kind,
    required this.subject,
    required this.unitTitle,
    required this.topicTitle,
    required this.heading,
    required this.content,
    required this.sourcePath,
    this.unitId,
    this.sourcePage,
  });

  final String id;
  final StudyKnowledgeKind kind;
  final String subject;
  final String unitTitle;
  final String topicTitle;
  final String heading;
  final String content;
  final String sourcePath;
  final String? unitId;
  final int? sourcePage;

  String get searchableText =>
      '$subject $unitTitle $topicTitle $heading $content';

  String get citation {
    if (kind == StudyKnowledgeKind.questionBank) {
      final page = sourcePage == null ? '' : ' • p. $sourcePage';
      return '$subject • $unitTitle • Question bank$page';
    }
    return '$subject • $unitTitle • $topicTitle • $heading';
  }
}

class StudyKnowledgeMatch {
  const StudyKnowledgeMatch({required this.document, required this.score});

  final StudyKnowledgeDocument document;
  final double score;
}

/// Local, source-grounded study material. This is the data boundary the
/// assistant can later pass to a remote answer-generation service.
class StudyKnowledgeBase {
  StudyKnowledgeBase({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static final shared = StudyKnowledgeBase();

  static const Map<String, String> notesAssets = {
    'Communicative English Language Skills':
        'assets/content/communicative_english_1/notes.json',
    'General Psychology': 'assets/content/general_psychology/notes.json',
    'Geography': 'assets/content/geography/notes.json',
    'Logic and Critical Thinking':
        'assets/content/logic_critical_thinking/notes.json',
    'Mathematics for Natural Science':
        'assets/content/mathematics_natural_science/notes.json',
    'Physics': 'assets/content/physics/notes.json',
    'Physical Fitness': 'assets/content/physical_fitness/notes.json',
    'Anthropology': 'assets/content/anthropology_preengineering/notes.json',
    'Applied Mathematics I': 'assets/content/applied_mathematics_i/notes.json',
    'C++ Programming': 'assets/content/cpp_programming/notes.json',
    'Communicative English II':
        'assets/content/communicative_english_ii/notes.json',
    'Entrepreneurship':
        'assets/content/entrepreneurship_preengineering/notes.json',
    'History of Ethiopia':
        'assets/content/history_ethiopia_preengineering/notes.json',
    'Introduction to Emerging Technologies':
        'assets/content/emerging_technologies/notes.json',
    'Moral and Civics': 'assets/content/moral_civics_preengineering/notes.json',
    'General Biology': 'assets/content/general_biology_others/notes.json',
    'General Chemistry': 'assets/content/general_chemistry_others/notes.json',
  };

  final AssetBundle _bundle;
  List<StudyKnowledgeDocument>? _documents;
  List<_IndexedDocument>? _index;
  Map<String, int>? _documentFrequency;
  double? _averageDocumentLength;

  static String notesAssetForSubject(String subject) =>
      notesAssets[subject] ??
      (throw StateError('No lesson notes are registered for "$subject".'));

  Future<List<StudyKnowledgeMatch>> search(
    String question, {
    String? preferredSubject,
    String? preferredUnitId,
    int limit = 3,
  }) async {
    final terms = _tokens(question)
        .where((term) => !_stopWords.contains(term))
        .toSet();
    if (terms.isEmpty || limit <= 0) return const [];

    final index = await _loadIndex();
    final frequencies = _documentFrequency!;
    final averageLength = _averageDocumentLength!;
    final normalizedQuestion = _normalize(question);
    final matches = <StudyKnowledgeMatch>[];

    for (final entry in index) {
      var score = 0.0;
      var matchedTerms = 0;
      for (final term in terms) {
        final frequency = entry.termFrequencies[term] ?? 0;
        if (frequency == 0) continue;
        matchedTerms++;
        final documentFrequency = frequencies[term] ?? 0;
        final inverseFrequency = math.log(
          1 +
              (index.length - documentFrequency + 0.5) /
                  (documentFrequency + 0.5),
        );
        const k1 = 1.2;
        const b = 0.75;
        final lengthNormalization =
            1 - b + b * entry.tokens.length / averageLength;
        score +=
            inverseFrequency *
            frequency *
            (k1 + 1) /
            (frequency + k1 * lengthNormalization);
      }
      if (matchedTerms == 0) continue;

      score += matchedTerms / terms.length;
      if (preferredSubject != null &&
          entry.document.subject == preferredSubject) {
        score *= 1.35;
      }
      if (preferredUnitId != null && entry.document.unitId == preferredUnitId) {
        score *= 1.25;
      }
      if (normalizedQuestion.length > 3 &&
          entry.normalizedText.contains(normalizedQuestion)) {
        score += 2;
      }
      matches.add(StudyKnowledgeMatch(document: entry.document, score: score));
    }

    matches.sort((a, b) => b.score.compareTo(a.score));
    return List.unmodifiable(matches.take(limit));
  }

  Future<List<_IndexedDocument>> _loadIndex() async {
    final cached = _index;
    if (cached != null) return cached;

    final documents = await _loadDocuments();
    final index = documents.map(_IndexedDocument.new).toList(growable: false);
    final frequencies = <String, int>{};
    var totalLength = 0;
    for (final entry in index) {
      totalLength += entry.tokens.length;
      for (final term in entry.termFrequencies.keys) {
        frequencies.update(term, (count) => count + 1, ifAbsent: () => 1);
      }
    }

    _documents = List.unmodifiable(documents);
    _index = List.unmodifiable(index);
    _documentFrequency = frequencies;
    _averageDocumentLength = index.isEmpty ? 1 : totalLength / index.length;
    return _index!;
  }

  Future<List<StudyKnowledgeDocument>> _loadDocuments() async {
    final cached = _documents;
    if (cached != null) return cached;

    final noteEntries = await Future.wait(
      notesAssets.entries.map((entry) => _loadNotes(entry.key, entry.value)),
    );
    final documents = <StudyKnowledgeDocument>[
      for (final entry in noteEntries) ...entry,
      ..._questionDocuments(),
    ];
    if (documents.isEmpty) {
      throw const FormatException('The local study library is empty.');
    }
    return documents;
  }

  Future<List<StudyKnowledgeDocument>> _loadNotes(
    String subject,
    String assetPath,
  ) async {
    final decoded = jsonDecode(await _bundle.loadString(assetPath));
    final root = _asMap(decoded, assetPath);
    final units = _asList(root['units'], '$assetPath.units');
    final documents = <StudyKnowledgeDocument>[];

    for (var unitIndex = 0; unitIndex < units.length; unitIndex++) {
      final unit = _asMap(units[unitIndex], '$assetPath.units[$unitIndex]');
      final unitTitle = _asText(
        unit['title'],
        '$assetPath.units[$unitIndex].title',
      );
      final unitId = unit['id']?.toString();
      final topics = _asList(
        unit['topics'],
        '$assetPath.units[$unitIndex].topics',
      );

      for (var topicIndex = 0; topicIndex < topics.length; topicIndex++) {
        final topic = _asMap(
          topics[topicIndex],
          '$assetPath.units[$unitIndex].topics[$topicIndex]',
        );
        final topicTitle = _asText(
          topic['title'],
          '$assetPath.units[$unitIndex].topics[$topicIndex].title',
        );
        final sections = _asList(
          topic['sections'],
          '$assetPath.units[$unitIndex].topics[$topicIndex].sections',
        );

        for (
          var sectionIndex = 0;
          sectionIndex < sections.length;
          sectionIndex++
        ) {
          final section = _asMap(
            sections[sectionIndex],
            '$assetPath.units[$unitIndex].topics[$topicIndex].sections[$sectionIndex]',
          );
          final heading = section['heading'] is String
              ? section['heading'] as String
              : topicTitle;
          final content = _sectionContent(section, assetPath);
          if (content.isEmpty) continue;
          documents.add(
            StudyKnowledgeDocument(
              id: '$assetPath:$unitIndex:$topicIndex:$sectionIndex',
              kind: StudyKnowledgeKind.notes,
              subject: subject,
              unitTitle: unitTitle,
              unitId: unitId,
              topicTitle: topicTitle,
              heading: heading,
              content: content,
              sourcePath: assetPath,
            ),
          );
        }
      }
    }
    return documents;
  }

  List<StudyKnowledgeDocument> _questionDocuments() {
    final documents = <StudyKnowledgeDocument>[];
    for (final subjectEntry in quizUnitsBySubject.entries) {
      for (final unit in subjectEntry.value) {
        for (final question in unit.questions) {
          final passage = unit.readingPassage;
          final passageText =
              question.passageId != null && passage?.id == question.passageId
              ? '\nReading passage (${passage!.title}):\n${passage.text}'
              : '';
          final options = question.options
              .map((option) => '- ${option.text}')
              .join('\n');
          final content = [
            if (passageText.isNotEmpty) passageText.trim(),
            'Question: ${question.question}',
            if (options.isNotEmpty) 'Options:\n$options',
            'Correct answer: ${question.correctOption.text}',
            if (question.explanation.trim().isNotEmpty)
              'Explanation: ${question.explanation}',
          ].join('\n\n');
          documents.add(
            StudyKnowledgeDocument(
              id: 'quiz:${question.id}',
              kind: StudyKnowledgeKind.questionBank,
              subject: subjectEntry.key,
              unitTitle: unit.title,
              unitId: unit.unitId,
              topicTitle: question.topicId,
              heading: question.question,
              content: content,
              sourcePath: 'Practice question bank',
              sourcePage: question.sourcePage,
            ),
          );
        }
      }
    }
    return documents;
  }

  String _sectionContent(Map<String, dynamic> section, String context) {
    final parts = <String>[
      ..._optionalTextList(section['paragraphs'], '$context.paragraphs'),
      ..._optionalTextList(section['bullets'], '$context.bullets'),
    ];
    final table = section['table'];
    if (table != null) {
      final tableMap = _asMap(table, '$context.table');
      final headers = _optionalTextList(
        tableMap['headers'],
        '$context.table.headers',
      );
      final rows = _asList(tableMap['rows'], '$context.table.rows');
      for (final rowValue in rows) {
        if (rowValue is! List) {
          throw FormatException('$context.table.rows must contain lists.');
        }
        final cells = rowValue.map((cell) => cell.toString()).toList();
        for (var index = 0; index < cells.length; index++) {
          final label = index < headers.length ? headers[index] : 'Column';
          parts.add('$label: ${cells[index]}');
        }
      }
    }
    return parts.join('\n\n').trim();
  }

  static Map<String, dynamic> _asMap(Object? value, String context) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    throw FormatException('$context must be an object.');
  }

  static List<dynamic> _asList(Object? value, String context) {
    if (value is List) return value;
    throw FormatException('$context must be a list.');
  }

  static String _asText(Object? value, String context) {
    if (value is String) return value;
    throw FormatException('$context must be text.');
  }

  static List<String> _optionalTextList(Object? value, String context) {
    if (value == null) return const [];
    final list = _asList(value, context);
    return [
      for (var index = 0; index < list.length; index++)
        _asText(list[index], '$context[$index]'),
    ];
  }

  static List<String> _tokens(String text) =>
      RegExp(r'[a-z0-9]{2,}|[\u1200-\u137F]{2,}')
          .allMatches(text.toLowerCase())
          .map((match) => match.group(0)!)
          .toList();

  static String _normalize(String text) =>
      _tokens(text).where((token) => !_stopWords.contains(token)).join(' ');

  static const _stopWords = {
    'a',
    'about',
    'an',
    'and',
    'are',
    'as',
    'at',
    'be',
    'can',
    'could',
    'do',
    'does',
    'for',
    'from',
    'give',
    'how',
    'i',
    'in',
    'is',
    'it',
    'me',
    'of',
    'on',
    'or',
    'please',
    'tell',
    'that',
    'the',
    'this',
    'to',
    'what',
    'when',
    'where',
    'which',
    'who',
    'why',
    'with',
    'you',
    'your',
  };
}

class _IndexedDocument {
  _IndexedDocument(this.document) {
    final searchableText = document.searchableText;
    tokens = StudyKnowledgeBase._tokens(searchableText);
    termFrequencies = _frequencies(tokens);
    normalizedText = StudyKnowledgeBase._normalize(searchableText);
  }

  final StudyKnowledgeDocument document;
  late final List<String> tokens;
  late final Map<String, int> termFrequencies;
  late final String normalizedText;

  static Map<String, int> _frequencies(List<String> tokens) {
    final frequencies = <String, int>{};
    for (final token in tokens) {
      frequencies.update(token, (count) => count + 1, ifAbsent: () => 1);
    }
    return frequencies;
  }
}
