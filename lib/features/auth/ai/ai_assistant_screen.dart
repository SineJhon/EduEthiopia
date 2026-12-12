import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../access/access_lock_ui.dart';

import '../../../core/course_catalog.dart';
import '../../../core/services/backend_api.dart';
import '../../../core/widgets/app_notification.dart';
import '../../../core/widgets/animated/page_transition.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../core/widgets/theme_toggle.dart';
import '../../modules/learning_module_screen.dart';
import '../../modules/practice/quiz_data.dart';
import '../../modules/practice/quiz_screen.dart';
import '../../modules/study_knowledge_base.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({
    this.isAmharic = false,
    this.onLanguageChanged,
    super.key,
  });

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

enum _Action {
  department,
  subject,
  unit,
  ideas,
  example,
  practice,
  deeper,
  notes,
  videos,
  modules,
  unitList,
  subjectList,
  departmentList,
}

class _Choice {
  const _Choice(this.label, this.action, [this.value = '']);
  final String label;
  final _Action action;
  final String value;
}

class _Message {
  const _Message(
    this.text, {
    this.assistant = true,
    this.choices = const [],
    this.attachmentName,
    this.attachmentBytes,
  });
  final String text;
  final bool assistant;
  final List<_Choice> choices;
  final String? attachmentName;
  final Uint8List? attachmentBytes;
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  late bool _amharic = widget.isAmharic;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _knowledgeBase = StudyKnowledgeBase.shared;
  final List<_Message> _messages = [];
  String? _department;
  String? _subject;
  String? _lastQuestion;
  QuizUnit? _unit;
  bool _searching = false;
  String? _attachmentName;
  Uint8List? _attachmentBytes;

  String _t(String english, [String? amharic]) =>
      _amharic ? (amharic ?? english) : english;

  @override
  void initState() {
    super.initState();
    _welcome();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _welcome() {
    _messages
      ..clear()
      ..add(
        _Message(
          _t(
            'Hi! Ask about any course topic. I search the study notes and practice questions, then show the most relevant material with its source.',
            'ሰላም! ስለ ማንኛውም የትምህርት ርዕስ ይጠይቁ። በማስታወሻዎችና በልምምድ ጥያቄዎች ውስጥ ፈልጌ ተዛማጅ ይዘቱንና ምንጩን አሳያለሁ።',
          ),
          choices: [
            for (final d in courseSubjectsByDepartment.keys)
              _Choice(_departmentLabel(d), _Action.department, d),
          ],
        ),
      );
  }

  String _departmentLabel(String value) {
    if (!_amharic) return value;
    switch (value) {
      case 'Freshman':
        return 'ፍሬሽማን';
      case 'Pre-Engineering':
        return 'ፕሪ-ኢንጂነሪንግ';
      default:
        return 'ሌሎች';
    }
  }

  List<_Choice> _departmentChoices() => [
    for (final department in courseSubjectsByDepartment.keys)
      _Choice(_departmentLabel(department), _Action.department, department),
  ];

  List<String> _subjects(String department) =>
      courseSubjectsForDepartment(department)
          .where((name) => quizUnitsForSubject(name).isNotEmpty)
          .toList();

  List<_Choice> _subjectChoices(String department) => [
    for (final name in _subjects(department))
      _Choice(name, _Action.subject, name),
    _Choice('Change department', _Action.departmentList),
  ];

  List<_Choice> _unitChoices(List<QuizUnit> units) => [
    for (final unit in units) _Choice(unit.title, _Action.unit, unit.unitId),
    _Choice('Change subject', _Action.subjectList),
  ];

  List<_Choice> _unitActions(QuizUnit unit) => [
    _Choice('Key ideas', _Action.ideas, unit.unitId),
    _Choice('Worked example', _Action.example, unit.unitId),
    _Choice('Practice this unit', _Action.practice, unit.unitId),
    _Choice('Choose another unit', _Action.unitList),
    _Choice('Change subject', _Action.subjectList),
    ..._resourceChoices(),
  ];

  List<_Choice> _resourceChoices() {
    final subject = _subject;
    return [
      _Choice(
        subject == null ? 'Open notes' : 'Notes: $subject',
        _Action.notes,
      ),
      _Choice(subject == null ? 'Videos' : 'Videos: $subject', _Action.videos),
      _Choice(
        subject == null ? 'Modules' : 'Module: $subject',
        _Action.modules,
      ),
    ];
  }

  String _choiceLabel(_Choice choice) {
    switch (choice.action) {
      case _Action.department:
        return _departmentLabel(choice.value);
      case _Action.subject:
        return choice.value.isEmpty
            ? _t('Choose a subject', 'ትምህርት ይምረጡ')
            : choice.value;
      case _Action.unit:
        return choice.label;
      case _Action.ideas:
        return _t('Key ideas', 'ዋና ሐሳቦች');
      case _Action.example:
        return _t('Worked example', 'የተሰራ ምሳሌ');
      case _Action.practice:
        return choice.value.isEmpty
            ? _t('Practice questions', 'የልምምድ ጥያቄዎች')
            : _t('Practice this unit', 'ይህን ክፍል ተለማመድ');
      case _Action.deeper:
        return _t('Explain more', 'በጥልቀት አብራራ');
      case _Action.notes:
        return _subject == null
            ? _t('Open notes', 'ማስታወሻዎችን ክፈት')
            : _t('Notes: $_subject', 'ማስታወሻ፦ $_subject');
      case _Action.videos:
        return _subject == null
            ? _t('Videos', 'ቪዲዮዎች')
            : _t('Videos: $_subject', 'ቪዲዮዎች፦ $_subject');
      case _Action.modules:
        return _subject == null
            ? _t('Modules', 'ሞጁሎች')
            : _t('Module: $_subject', 'ሞጁል፦ $_subject');
      case _Action.unitList:
        return _t('Choose another unit', 'ሌላ ክፍል ምረጥ');
      case _Action.subjectList:
        return _t('Change subject', 'ትምህርት ቀይር');
      case _Action.departmentList:
        return _t('Change department', 'ክፍል ቀይር');
    }
  }

  void _turn(
    String userText,
    _Message answer, {
    String? attachmentName,
    Uint8List? attachmentBytes,
  }) {
    setState(() {
      _messages
        ..add(
          _Message(
            userText,
            assistant: false,
            attachmentName: attachmentName,
            attachmentBytes: attachmentBytes,
          ),
        )
        ..add(answer);
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  QuizUnit? _unitById(String id) {
    if (_subject == null) return null;
    for (final unit in quizUnitsForSubject(_subject!)) {
      if (unit.unitId == id) return unit;
    }
    return null;
  }

  Future<void> _choose(_Choice choice) async {
    late _Message response;
    switch (choice.action) {
      case _Action.department:
        _department = choice.value;
        _subject = null;
        _unit = null;
        response = _Message(
          _t(
            'Great. Which subject would you like help with?',
            'ጥሩ። በየትኛው ትምህርት ላግዝዎ?',
          ),
          choices: _subjectChoices(choice.value),
        );
        break;
      case _Action.subject:
        if (choice.value.isEmpty) {
          if (_department == null) return;
          response = _Message(
            _t(
              'Which subject would you like to explore?',
              'የትኛውን ትምህርት ማየት ይፈልጋሉ?',
            ),
            choices: _subjectChoices(_department!),
          );
          break;
        }
        _subject = choice.value;
        _unit = null;
        final units = quizUnitsForSubject(choice.value);
        final outline = units.map((u) => '• ${u.title}').join('\n');
        response = _Message(
          _t(
            '${choice.value} has ${units.length} units. We’ll work through the main ideas, examples, and practice one unit at a time.\n\nCourse units:\n$outline\n\nChoose a unit to begin.',
            '${choice.value} ውስጥ ${units.length} ክፍሎች አሉ። ዋና ሐሳቦችን፣ ምሳሌዎችን እና ልምምዶችን በእያንዳንዱ ክፍል እንማራለን።\n\nየትምህርት ክፍሎች:\n$outline\n\nለመጀመር አንድ ክፍል ይምረጡ።',
          ),
          choices: _unitChoices(units),
        );
        break;
      case _Action.unit:
        final subject = _subject;
        if (subject == null) return;
        final units = quizUnitsForSubject(subject)
            .where((u) => u.unitId == choice.value);
        if (units.isEmpty) return;
        _unit = units.first;
        response = _Message(
          _t(
            'Let’s focus on ${_unit!.title}. I’ll explain the core ideas, use examples, and check your understanding. Which topic do you want help with? Type a question or use one of the buttons below.',
            'በ${_unit!.title} ላይ እናተኩር። ዋና ሐሳቦችን እናብራራ፣ ምሳሌዎችን እንሰራ እና ግንዛቤን እንፈትሻለን። ጥያቄ ይጻፉ ወይም ከታች ይምረጡ።',
          ),
          choices: _unitActions(_unit!),
        );
        break;
      case _Action.ideas:
        final unit = _unitById(choice.value);
        if (unit == null) return;
        final ideas = unit.questions
            .where((q) => q.explanation.trim().isNotEmpty)
            .take(3)
            .map((q) => '• ${q.explanation}')
            .join('\n\n');
        response = _Message(
          _t(
            'Key ideas from ${unit.title}:\n\n${ideas.isEmpty ? 'No key ideas are available for this unit yet.' : ideas}',
            'ከ${unit.title} ዋና ሐሳቦች:\n\n${ideas.isEmpty ? 'ለዚህ ክፍል ዋና ሐሳቦች ገና አልተጨመሩም።' : ideas}',
          ),
          choices: _unitActions(unit),
        );
        break;
      case _Action.example:
        final unit = _unitById(choice.value);
        if (unit == null) return;
        final examples = unit.questions.where(
          (q) => q.type == 'application' || q.type == 'scenario',
        );
        final q = examples.isNotEmpty
            ? examples.first
            : (unit.questions.isNotEmpty ? unit.questions.first : null);
        if (q == null) return;
        final page = q.sourcePage == null
            ? ''
            : '\n\n${_t('Source page', 'ምንጭ ገጽ')}: ${q.sourcePage}';
        response = _Message(
          _t(
            'Let’s work through an example from ${unit.title}:\n\n${q.question}\n\nAnswer: ${q.correctOption.text}\n\n${q.explanation}$page',
            'ከ${unit.title} ምሳሌ እንስራ:\n\n${q.question}\n\nመልስ: ${q.correctOption.text}\n\n${q.explanation}$page',
          ),
          choices: _unitActions(unit),
        );
        break;
      case _Action.practice:
        final unit = _unitById(choice.value);
        final subject = _subject;
        if (unit == null || subject == null) {
          _openLearningResource(LearningModule.practice, choice);
          return;
        }
        var allowed = isPracticeAccessFree(
          category: _department ?? '',
          subject: subject,
        );
        try {
          allowed = await BackendApi.instance.canAccess(
            department: _department ?? '',
            subject: subject,
            contentType: 'practice',
          );
        } on Exception {
          if (!mounted) return;
          AppNotification.show(
            context,
            message: _t(
              'Connect to the internet to check your access.',
              'የመዳረሻ ፈቃድዎን ለማረጋገጥ ኢንተርኔት ያስፈልጋል።',
            ),
          );
          return;
        }
        if (!mounted) return;
        if (!allowed) {
          showAccessRequestSheet(
            context,
            title: subject,
            isAmharic: _amharic,
            onLanguageChanged: _changeLanguage,
          );
          return;
        }
        _turn(
          _choiceLabel(choice),
          _Message(
            _t(
              'Opening practice for ${unit.title}. Come back here whenever you want to review.',
              'የ${unit.title} ልምምድ እየከፈትን ነው። ለመድገም በፈለጉ ጊዜ ወደዚህ ይመለሱ።',
            ),
          ),
        );
        slideFadePush<void>(
          context,
          (_) => QuizScreen(subject: subject, unit: unit),
        );
        return;
      case _Action.deeper:
        final prompt = _lastQuestion;
        if (prompt == null) return;
        unawaited(
          _requestAnswer(
            prompt,
            userText: _choiceLabel(choice),
            detailed: true,
          ),
        );
        return;
      case _Action.notes:
        _openLearningResource(LearningModule.notes, choice);
        return;
      case _Action.videos:
        _openLearningResource(LearningModule.videos, choice);
        return;
      case _Action.modules:
        _openLearningResource(LearningModule.modules, choice);
        return;
      case _Action.unitList:
        if (_subject == null) return;
        response = _Message(
          _t('Which unit would you like to work on?', 'በየትኛው ክፍል መስራት ይፈልጋሉ?'),
          choices: _unitChoices(quizUnitsForSubject(_subject!)),
        );
        break;
      case _Action.subjectList:
        if (_department == null) {
          _choose(_Choice('Choose department', _Action.departmentList));
          return;
        }
        _subject = null;
        _unit = null;
        response = _Message(
          _t(
            'Choose another subject in ${_department!}.',
            'በ${_departmentLabel(_department!)} ውስጥ ሌላ ትምህርት ይምረጡ።',
          ),
          choices: _subjectChoices(_department!),
        );
        break;
      case _Action.departmentList:
        _department = null;
        _subject = null;
        _unit = null;
        response = _Message(
          _t('Which department are you in?', 'በየትኛው ክፍል ነዎት?'),
          choices: [
            for (final d in courseSubjectsByDepartment.keys)
              _Choice(_departmentLabel(d), _Action.department, d),
          ],
        );
        break;
    }
    _turn(_choiceLabel(choice), response);
  }

  void _openLearningResource(LearningModule module, _Choice choice) {
    final subject = _subject;
    if (subject == null) {
      final choices = _department == null
          ? [
              for (final department in courseSubjectsByDepartment.keys)
                _Choice(
                  _departmentLabel(department),
                  _Action.department,
                  department,
                ),
            ]
          : _subjectChoices(_department!);
      _turn(
        _choiceLabel(choice),
        _Message(
          _t(
            'Choose a subject first to open its learning resources.',
            'የትምህርት ሀብቶቹን ለመክፈት መጀመሪያ ትምህርት ይምረጡ።',
          ),
          choices: choices,
        ),
      );
      return;
    }
    final category = _department ?? 'Freshman';
    final resumeSubject = subject;
    final message = switch (choice.action) {
      _Action.notes => _t(
        'Opening $subject notes.',
        'የ$subject ማስታወሻዎችን እየከፈትኩ ነው።',
      ),
      _Action.videos => _t(
        'Opening videos for $subject. Video lessons are still being added.',
        'የ$subject ቪዲዮዎችን እየከፈትኩ ነው። የቪዲዮ ትምህርቶች እየተጨመሩ ነው።',
      ),
      _Action.modules => _t(
        'Opening the $subject module.',
        'የ$subject ሞጁልን እየከፈትኩ ነው።',
      ),
      _ => _t('Opening practice questions.', 'የልምምድ ጥያቄዎችን እየከፈትኩ ነው።'),
    };
    _turn(_choiceLabel(choice), _Message(message));
    slideFadePush<void>(
      context,
      (_) => LearningModuleScreen(
        module: module,
        isAmharic: _amharic,
        category: category,
        resumeSubject: resumeSubject,
        onLanguageChanged: _changeLanguage,
      ),
    );
  }

  List<_Choice> _answerChoices({required bool detailed}) => [
    if (!detailed && _lastQuestion != null)
      _Choice('Explain more', _Action.deeper),
    ..._resourceChoices(),
    _Choice(
      _unit == null ? 'Practice questions' : 'Practice this unit',
      _Action.practice,
      _unit?.unitId ?? '',
    ),
  ];

  void _send() {
    final prompt = _input.text.trim();
    final attachmentName = _attachmentName;
    final attachmentBytes = _attachmentBytes;
    if ((prompt.isEmpty && attachmentName == null) || _searching) return;
    _input.clear();
    setState(() {
      _attachmentName = null;
      _attachmentBytes = null;
    });
    if (prompt.isEmpty) {
      _turn(
        '',
        _Message(
          _t(
            'File attached. Add a course question and I’ll search the study notes and practice questions for help.',
            'ፋይሉ ተያይዟል። ከትምህርት ጥያቄ ጋር ላኩት፤ በማስታወሻዎችና በልምምድ ጥያቄዎች እፈልጋለሁ።',
          ),
        ),
        attachmentName: attachmentName,
        attachmentBytes: attachmentBytes,
      );
      return;
    }
    unawaited(
      _requestAnswer(
        prompt,
        userText: prompt,
        attachmentName: attachmentName,
        attachmentBytes: attachmentBytes,
      ),
    );
  }

  Future<void> _pickAttachment() async {
    if (_searching) return;
    try {
      final file = await FilePicker.pickFile(type: FileType.any);
      if (!mounted || file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _attachmentName = file.name;
        _attachmentBytes = bytes;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t('Could not open the file picker.', 'ፋይል መምረጫውን መክፈት አልተቻለም።'),
          ),
        ),
      );
    }
  }

  Future<void> _requestAnswer(
    String prompt, {
    required String userText,
    String? attachmentName,
    Uint8List? attachmentBytes,
    bool detailed = false,
  }) async {
    if (prompt.isEmpty || _searching) return;
    final subject = _subject;
    final department = _department;
    if (subject == null || department == null) {
      if (!mounted) return;
      setState(() => _messages.add(_Message(
            _t(
              'Choose a department and subject first so I can check your access and find the right course materials.',
              'የመዳረሻዎን ለማረጋገጥና ትክክለኛውን የትምህርት ይዘት ለማግኘት መጀመሪያ ዲፓርትመንትና ትምህርት ይምረጡ።',
            ),
            choices: _departmentChoices(),
          )));
      return;
    }
    {
      var hasStudyAccess = false;
      try {
        hasStudyAccess = await BackendApi.instance.canAccess(
              department: department,
              subject: subject,
              contentType: 'notes',
            ) ||
            await BackendApi.instance.canAccess(
              department: department,
              subject: subject,
              contentType: 'practice',
            );
      } on Exception {
        if (!mounted) return;
        AppNotification.show(
          context,
          message: _t(
            'Connect to the internet to check your access.',
            'የመዳረሻ ፈቃድዎን ለማረጋገጥ ኢንተርኔት ያስፈልጋል።',
          ),
        );
        return;
      }
      if (!mounted) return;
      if (!hasStudyAccess) {
        showAccessRequestSheet(
          context,
          title: subject,
          isAmharic: _amharic,
          onLanguageChanged: _changeLanguage,
        );
        return;
      }
    }
    _lastQuestion = prompt;
    setState(() {
      _searching = true;
      _messages.add(
        _Message(
          userText,
          assistant: false,
          attachmentName: attachmentName,
          attachmentBytes: attachmentBytes,
        ),
      );
    });
    _scrollToEnd();
    try {
      final matches = await _knowledgeBase.search(
        prompt,
        preferredSubject: _subject,
        preferredUnitId: _unit?.unitId,
        limit: detailed ? 5 : 3,
      );
      if (!mounted) return;
      final answer = matches.isEmpty
          ? _fallback()
          : _answerFrom(matches, detailed: detailed);
      setState(() {
        _searching = false;
        _messages.add(
          _Message(answer, choices: _answerChoices(detailed: detailed)),
        );
      });
      _scrollToEnd();
    } on FlutterError catch (error) {
      if (!mounted) return;
      _showKnowledgeError(error);
    } on FormatException catch (error) {
      if (!mounted) return;
      _showKnowledgeError(error);
    } on StateError catch (error) {
      if (!mounted) return;
      _showKnowledgeError(error);
    }
  }

  String _answerFrom(
    List<StudyKnowledgeMatch> matches, {
    required bool detailed,
  }) {
    final lines = <String>[
      _t(
        'I found these relevant details in your course materials:',
        'በየትምህርት ይዘቶችዎ ውስጥ የሚከተሉትን ተዛማጅ መረጃዎች አገኘሁ:',
      ),
    ];
    for (var index = 0; index < matches.length; index++) {
      final document = matches[index].document;
      final sourceKind = document.kind == StudyKnowledgeKind.notes
          ? _t('Course notes', 'የትምህርት ማስታወሻ')
          : _t('Question bank', 'የጥያቄ ባንክ');
      final page = document.sourcePage == null
          ? ''
          : ' • ${_t('page', 'ገጽ')} ${document.sourcePage}';
      final location = document.kind == StudyKnowledgeKind.notes
          ? '${document.unitTitle} • ${document.topicTitle} • ${document.heading}'
          : document.unitTitle;
      lines.add(
        '${index + 1}. ${document.heading}\n${_excerpt(document.content, detailed: detailed)}\n${_t('Source', 'ምንጭ')}: ${document.subject} • $location • $sourceKind$page',
      );
    }
    return lines.join('\n\n');
  }

  String _excerpt(String content, {required bool detailed}) {
    final maxLength = detailed ? 2400 : 1600;
    if (content.length <= maxLength) return content;
    final boundary = content.lastIndexOf(' ', maxLength);
    final end = boundary > maxLength ~/ 2 ? boundary : maxLength;
    return '${content.substring(0, end).trimRight()}…';
  }

  void _showKnowledgeError(Object error) {
    debugPrint('Could not load local study content: $error');
    setState(() {
      _searching = false;
      _messages.add(
        _Message(
          _t(
            'I couldn’t load the local course library. Please try again.',
            'የአካባቢውን የትምህርት ይዘት መክፈት አልቻልኩም። እንደገና ይሞክሩ።',
          ),
        ),
      );
    });
    _scrollToEnd();
  }

  String _fallback() {
    final context = _unit?.title ?? _subject ?? _department;
    if (context == null) {
      return _t(
        'I couldn’t find a close match in the course notes or question bank. The local material is in English, so try an English key term or choose a course to narrow the search.',
        'በማስታወሻዎችና በጥያቄ ባንኩ ውስጥ ተዛማጅ ይዘት አላገኘሁም። የአካባቢው ይዘት በእንግሊዝኛ ስለሆነ የእንግሊዝኛ ቁልፍ ቃል ይጠቀሙ ወይም ፍለጋውን ለማጥበብ ትምህርት ይምረጡ።',
      );
    }
    return _t(
      'I couldn’t find a close match for $context. Try the exact course term, or use the unit actions to review its key ideas, examples, or practice.',
      'ለ$context ተዛማጅ ይዘት አላገኘሁም። የአካባቢው ይዘት በእንግሊዝኛ ስለሆነ የእንግሊዝኛ ቁልፍ ቃል ይሞክሩ ወይም ዋና ሐሳቦችን፣ ምሳሌዎችን ወይም ልምምድን ለማየት የክፍሉን ምርጫዎች ይጠቀሙ።',
    );
  }

  void _reset() {
    setState(() {
      _input.clear();
      _attachmentName = null;
      _attachmentBytes = null;
      _department = null;
      _subject = null;
      _lastQuestion = null;
      _unit = null;
      _welcome();
    });
    _scrollToEnd();
  }

  void _changeLanguage(bool value) {
    setState(() {
      _amharic = value;
      if (_messages.length == 1 && _messages.single.assistant) {
        _welcome();
      }
    });
    widget.onLanguageChanged?.call(value);
  }

  String get _path {
    final parts = [
      if (_department != null) _departmentLabel(_department!),
      ?_subject,
      if (_unit != null) _unit!.title,
    ];
    return parts.isEmpty
        ? _t('Choose a course to get started', 'ለመጀመር ትምህርት ይምረጡ')
        : parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 56,
        title: Text(
          _t('Study assistant', 'የጥናት እገዛ'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: _t('Start over', 'ከመጀመሪያ ጀምር'),
            onPressed: _reset,
            icon: const Icon(Icons.refresh_rounded),
          ),
          ThemeToggle(isAmharic: _amharic),
          LanguageToggle(
            compact: true,
            isAmharic: _amharic,
            onChanged: _changeLanguage,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.route_rounded,
                      color: scheme.onPrimaryContainer,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('STUDY PATH', 'የጥናት መንገድ'),
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                itemCount: _messages.length + (_searching ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_searching && index == _messages.length) {
                    return _Typing(amharic: _amharic);
                  }
                  return _MessageRow(
                    message: _messages[index],
                    onChoice: _choose,
                    choiceLabel: _choiceLabel,
                    choicesEnabled: !_searching,
                  );
                },
              ),
            ),
            _Composer(
              controller: _input,
              amharic: _amharic,
              enabled: !_searching,
              attachmentName: _attachmentName,
              onPickAttachment: _pickAttachment,
              onRemoveAttachment: () => setState(() {
                _attachmentName = null;
                _attachmentBytes = null;
              }),
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.message,
    required this.onChoice,
    required this.choiceLabel,
    required this.choicesEnabled,
  });
  final _Message message;
  final ValueChanged<_Choice> onChoice;
  final String Function(_Choice) choiceLabel;
  final bool choicesEnabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final assistant = message.assistant;
    final width = MediaQuery.sizeOf(context).width;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: assistant
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: assistant
                ? MainAxisAlignment.start
                : MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (assistant) ...[
                CircleAvatar(
                  radius: 16,
                  backgroundColor: scheme.primary.withValues(alpha: 0.12),
                  foregroundColor: scheme.primary,
                  child: const Icon(Icons.smart_toy_rounded, size: 16),
                ),
                const SizedBox(width: 8),
              ],
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * 0.8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: assistant
                        ? scheme.surfaceContainerHigh
                        : scheme.primary,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(assistant ? 5 : 18),
                      bottomRight: Radius.circular(assistant ? 18 : 5),
                    ),
                    border: Border.all(
                      color: assistant
                          ? scheme.outlineVariant
                          : scheme.primary.withValues(alpha: 0.65),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.shadow.withValues(
                          alpha: assistant ? 0.07 : 0.12,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (message.attachmentName != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: assistant
                                  ? scheme.surfaceContainerLow
                                  : scheme.onPrimary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.insert_drive_file_rounded,
                                  size: 17,
                                  color: assistant
                                      ? scheme.primary
                                      : scheme.onPrimary,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    message.attachmentName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: assistant
                                          ? scheme.onSurface
                                          : scheme.onPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (message.text.isNotEmpty)
                            const SizedBox(height: 8),
                        ],
                        if (message.text.isNotEmpty)
                          SelectableText(
                            message.text,
                            style: TextStyle(
                              color: assistant
                                  ? scheme.onSurface
                                  : scheme.onPrimary,
                              height: 1.45,
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (message.choices.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                top: 10,
                left: assistant ? 38 : 0,
                right: assistant ? 0 : 8,
              ),
              child: Align(
                alignment: assistant
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final choice in message.choices)
                      ActionChip(
                        onPressed: choicesEnabled
                            ? () => onChoice(choice)
                            : null,
                        avatar: Icon(_icon(choice.action), size: 16),
                        label: Text(choiceLabel(choice)),
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        elevation: 1,
                        pressElevation: 2,
                        side: BorderSide(
                          color: scheme.primary.withValues(alpha: 0.2),
                        ),
                        backgroundColor: Color.alphaBlend(
                          scheme.primary.withValues(alpha: 0.045),
                          scheme.surface,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _icon(_Action action) {
    switch (action) {
      case _Action.department:
      case _Action.departmentList:
        return Icons.school_outlined;
      case _Action.subject:
      case _Action.subjectList:
        return Icons.menu_book_outlined;
      case _Action.unit:
      case _Action.unitList:
        return Icons.topic_outlined;
      case _Action.ideas:
        return Icons.lightbulb_outline_rounded;
      case _Action.example:
        return Icons.calculate_outlined;
      case _Action.practice:
        return Icons.quiz_outlined;
      case _Action.deeper:
        return Icons.auto_awesome_outlined;
      case _Action.notes:
        return Icons.menu_book_outlined;
      case _Action.videos:
        return Icons.play_circle_outline_rounded;
      case _Action.modules:
        return Icons.library_books_outlined;
    }
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.amharic,
    required this.enabled,
    required this.attachmentName,
    required this.onPickAttachment,
    required this.onRemoveAttachment,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool amharic;
  final bool enabled;
  final String? attachmentName;
  final VoidCallback onPickAttachment;
  final VoidCallback onRemoveAttachment;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (attachmentName != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(10, 7, 5, 7),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.attach_file_rounded, size: 18, color: scheme.primary),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      attachmentName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: amharic ? 'አስወግድ' : 'Remove attachment',
                    visualDensity: VisualDensity.compact,
                    onPressed: enabled ? onRemoveAttachment : null,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: amharic ? 'ፋይል አያይዝ' : 'Attach a file',
                onPressed: enabled ? onPickAttachment : null,
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 48),
                  foregroundColor: scheme.primary,
                ),
                icon: const Icon(Icons.attach_file_rounded),
              ),
              const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: amharic ? 'ጥያቄዎን ይጻፉ…' : 'Ask about a course topic…',
                filled: true,
                fillColor: scheme.surfaceContainerLow,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(color: scheme.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(color: scheme.primary, width: 1.4),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: amharic ? 'ላክ' : 'Send',
            onPressed: enabled ? onSend : null,
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: scheme.primary,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing({required this.amharic});
  final bool amharic;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 38, bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 9),
            Text(
              amharic ? 'በማሰብ ላይ…' : 'Thinking…',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
