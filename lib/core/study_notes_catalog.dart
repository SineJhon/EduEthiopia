/// Titles of downloadable note resources shown in the Notes section.
class StudyNoteUnit {
  const StudyNoteUnit({
    required this.id,
    required this.title,
    required this.resourceTitles,
    this.isStructured = false,
  });

  final String id;
  final String title;
  final List<String> resourceTitles;
  final bool isStructured;
}

abstract final class StudyNotesCatalog {
  static const integratedNotesTitle = 'Integrated Study Notes';

  static const Map<String, List<String>> additionalNoteFiles = {
    'Anthropology': [
      'Social Anthropology',
      'Unit 2',
      'Unit 3',
      'Unit 4',
      'Unit 5',
      'Unit 6',
      'Unit 7',
    ],
    'Communicative English II': ['English II Summary Note'],
    'Applied Mathematics I': [
      'Applied I - Begashaw Moltot',
      'Derivatives and Its Application',
      'Limit and Continuity',
      'Matrices',
      'Vector and Vector Space',
    ],
    'C++ Programming': [
      'Chapter 1 — Computer Systems Overview',
      'Chapter 2 — Fundamental of C++ Programming',
      'Chapter 3 — Control Statements',
      'Chapter 4 — Function',
      'Chapter 5 — Arrays and Strings',
      'Chapter 6 — Pointers',
    ],
    'General Chemistry': [
      'Chapter 1',
      'Chapter 2',
      'Chapter 3',
      'Chapter 4',
      'Chapter 5',
      'Chapter 6',
    ],
    'Introduction to Emerging Technologies': [
      'Chapter 1 - Emerging Technologies',
      'Chapter 2 - Data Science Study',
      'Chapter 3 - Artificial Intelligence',
      'Chapter 4 - Internet of Things',
      'Chapter 5 - Augmented Reality',
      'Chapter 6 - Ethics and Professionalism',
      'Chapter 7 - Other Emerging Technologies',
    ],
    'General Biology': [
      'Chapter 1',
      'Chapter 2',
      'Chapter 3',
      'Chapter 4',
      'Chapter 5',
    ],
    'Moral and Civics': [
      'Chapter 1',
      'Chapter 2',
      'Chapter 3',
      'Chapter 4 ( Part 1 )',
      'Chapter 4 ( Part 2 )',
      'Chapter 5 ( Part 1 )',
      'Chapter 5 ( Part 2 )',
    ],
    'Entrepreneurship': [
      'Chapter 1 - The Nature of Entrepreneurship Study Notes',
      'Chapter 1 ( Part 2 ) - Entrepreneurship Study Notes',
      'Chapter 2 - Business Planning Study Notes',
      'Chapter 2 ( Part 2 ) - Business Planning Study Notes',
      'Chapter 3 - Business Formation Study Notes',
      'Chapter 3 ( Part 2 ) - Business Formation Study Notes',
      'Chapter 4 - Product_Service Development Study Notes',
      'Chapter 5 - Marketing Study Notes',
      'Chapter 5 ( Part 2 ) - Marketing Study Notes',
      'Chapter 6 - Business Financing Study Notes',
      'Chapter 7 - Managing Growth and Transition',
    ],
    'History of Ethiopia': [
      'Unit 1',
      'Unit 2',
      'Unit 3',
      'Unit 4',
      'Unit 5 ( Part One )',
      'Unit 5 ( Part Two )',
      'Unit 6 ( Part One )',
      'Unit 6 ( Part Two )',
      'Unit 7 ( Part One )',
      'Unit 7 ( Part Two )',
    ],
  };

  static const Map<String, List<String>> _freshmanNoteFiles = {
    'Communicative English Language Skills': [
      'Active and Passive Voice',
      'Brief Notes for First Year Students',
      'English Tenses In Context',
      'Fundamentals of English Grammar',
      'Passive Voice Excercise and Grammar Drills',
    ],
    'General Psychology': [
      'Chapter 1',
      'Chapter 2',
      'Chapter 3',
      'Chapter 4',
      'Chapter 5',
      'Chapter 6',
      'Chapter 7',
      'Chapter 8',
      'Chapter 9',
      'Chapter 10',
      'Chapter 11',
    ],
    'Geography': [
      'Chapter 1',
      'Chapter 2',
      'Chapter 3',
      'Chapter 4',
      'Chapter 5',
      'Chapter 6',
      'Chapter 7',
      'Chapter 8',
    ],
    'Logic and Critical Thinking': [
      'Chapter 1 - Part 1',
      'Chapter 1 - Part 2',
      'Chapter 2 - Part 1',
      'Chapter 2 - Part 2',
      'Chapter 2 - Part 3',
      'Chapter 3',
      'Chapter 4',
      'Chapter 5 - Part 1',
      'Chapter 5 - Part 2',
      'Chapter 5 - Part 3',
    ],
    'Mathematics for Natural Science': [
      'Mathematical Induction',
      'Propositional Logic and Set Theory',
      'Quantifiers and Quantified Arguments',
      'Set Theory',
    ],
    'Physics': [
      'Chapter 1',
      'Fluid Mechanics Freshman Study Material',
      'Freshman Physics Study Material',
      'Heat and Thermodynamics Study Guide',
      'Kinematics and Dynamics Study Guide',
      'Physics Freshman Module Study Guide',
    ],
  };

  static List<String> filesFor(String department, String subject) {
    final additional = additionalNoteFiles[subject];
    if (department != 'Freshman' && additional != null) {
      return [integratedNotesTitle, ...additional];
    }

    if (department == 'Freshman') {
      final freshmanFiles = _freshmanNoteFiles[subject];
      if (freshmanFiles != null) {
        return [integratedNotesTitle, ...freshmanFiles];
      }
      if (subject == 'Physical Fitness') return [integratedNotesTitle];
    }

    if (department == 'Others' &&
        (subject == 'Entrepreneurship' ||
            subject == 'General Biology' ||
            subject == 'General Chemistry')) {
      return [integratedNotesTitle];
    }

    if ((department == 'Pre-Engineering' || department == 'Others') &&
        (subject == 'Anthropology' ||
            subject == 'Applied Mathematics I' ||
            subject == 'C++ Programming' ||
            subject == 'Communicative English II' ||
            subject == 'Entrepreneurship' ||
            subject == 'History of Ethiopia' ||
            subject == 'Introduction to Emerging Technologies' ||
            subject == 'Moral and Civics')) {
      return [integratedNotesTitle];
    }

    return const [];
  }

  static List<StudyNoteUnit> unitsFor(String department, String subject) {
    final files = filesFor(
      department,
      subject,
    ).where((title) => title != integratedNotesTitle).toList(growable: false);
    final units = <StudyNoteUnit>[];
    final numberedIndexes = <String, int>{};

    for (final title in files) {
      final match = RegExp(
        r'^(unit|chapter)\s*(\d+)\b',
        caseSensitive: false,
      ).firstMatch(title.trim());
      if (match == null) {
        units.add(
          StudyNoteUnit(
            id: 'note_${_slug(title)}',
            title: title,
            resourceTitles: [title],
          ),
        );
        continue;
      }

      final kind = match.group(1)!.toLowerCase();
      final number = match.group(2)!;
      final key = '${kind}_$number';
      final existingIndex = numberedIndexes[key];
      if (existingIndex != null) {
        final existing = units[existingIndex];
        units[existingIndex] = StudyNoteUnit(
          id: existing.id,
          title: existing.title,
          resourceTitles: [...existing.resourceTitles, title],
        );
      } else {
        numberedIndexes[key] = units.length;
        units.add(
          StudyNoteUnit(
            id: key,
            title: '${kind == 'unit' ? 'Unit' : 'Chapter'} $number',
            resourceTitles: [title],
          ),
        );
      }
    }

    return List.unmodifiable(units);
  }

  static String _slug(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
}
