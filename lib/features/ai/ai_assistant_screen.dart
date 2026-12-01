import 'package:flutter/material.dart';

import '../../core/course_catalog.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated/page_transition.dart';
import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import '../modules/practice/quiz_data.dart';
import '../modules/practice/quiz_screen.dart';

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
  const _Message(this.text, {this.assistant = true, this.choices = const []});
  final String text;
  final bool assistant;
  final List<_Choice> choices;
}

class _Match {
  const _Match(this.subject, this.unit, this.question, this.score);
  final String subject;
  final QuizUnit unit;
  final QuizQuestion question;
  final int score;
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  late bool _amharic = widget.isAmharic;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_Message> _messages = [];
  String? _department;
  String? _subject;
  QuizUnit? _unit;
  bool _searching = false;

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
            'Hi! I’m your study companion. I can help you explore your courses, understand topics, work through examples, and open practice. Which department are you in?',
            'ሰላም! የትምህርት አጋርዎ ነኝ። የትምህርት ክፍሎችን ለመረዳት፣ ምሳሌዎችን ለመስራት እና ልምምድ ለመክፈት እረዳዎታለሁ። በየትኛው ክፍል ነዎት?',
          ),
          choices: [
            for (final d in courseSubjectsByDepartment.keys)
              _Choice(_departmentLabel(d), _Action.department, d),
          ],
        ),
      );
  }

  String _departmentLabel(String value) {
    if (!_amharic || value == 'Freshman' || value == 'Pre-Engineering') {
      return value;
    }
    return 'ሌሎች';
  }

  List<String> _subjects(String department) =>
      courseSubjectsForDepartment(department)
          .where((name) => quizUnitsForSubject(name).isNotEmpty)
          .toList();

  List<_Choice> _subjectChoices(String department) => [
    for (final name in _subjects(department))
      _Choice(name, _Action.subject, name),
    _Choice(_t('Change department', 'ክፍል ቀይር'), _Action.departmentList),
  ];

  List<_Choice> _unitChoices(List<QuizUnit> units) => [
    for (final unit in units) _Choice(unit.title, _Action.unit, unit.unitId),
    _Choice(_t('Change subject', 'ትምህርት ቀይር'), _Action.subjectList),
  ];

  List<_Choice> _unitActions(QuizUnit unit) => [
    _Choice(_t('Key ideas', 'ዋና ሐሳቦች'), _Action.ideas, unit.unitId),
    _Choice(_t('Worked example', 'የተሰራ ምሳሌ'), _Action.example, unit.unitId),
    _Choice(
      _t('Practice this unit', 'ይህን ክፍል ተለማመድ'),
      _Action.practice,
      unit.unitId,
    ),
    _Choice(_t('Choose another unit', 'ሌላ ክፍል ምረጥ'), _Action.unitList),
    _Choice(_t('Change subject', 'ትምህርት ቀይር'), _Action.subjectList),
  ];

  void _turn(String userText, _Message answer) {
    setState(() {
      _messages
        ..add(_Message(userText, assistant: false))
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

  void _choose(_Choice choice) {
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
            '${choice.value} has ${units.length} units. We’ll study one unit at a time: first the main ideas, then clear explanations and examples, followed by a quick check of your understanding.\n\nCourse overview:\n$outline\n\nWhich unit should we start with?',
            '${choice.value} ውስጥ ${units.length} ክፍሎች አሉ። በየክፍሉ ዋና ሐሳቦችን፣ ማብራሪያዎችን፣ ምሳሌዎችን እና አጭር ማረጋገጫ እንሰራለን።\n\nየትምህርት አጠቃላይ እይታ:\n$outline\n\nከየትኛው ክፍል እንጀምር?',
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
            'Key ideas from ${unit.title}:\n\n$ideas',
            'የ${unit.title} ዋና ሐሳቦች:\n\n$ideas',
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
            : '\n\nSource page: ${q.sourcePage}';
        response = _Message(
          'Let’s work through an example from ${unit.title}:\n\n${q.question}\n\nAnswer: ${q.correctOption.text}\n\n${q.explanation}$page',
          choices: _unitActions(unit),
        );
        break;
      case _Action.practice:
        final unit = _unitById(choice.value);
        final subject = _subject;
        if (unit == null || subject == null) return;
        _turn(
          choice.label,
          _Message(
            'Opening ${unit.title} practice. Come back here whenever you want to review.',
          ),
        );
        slideFadePush<void>(
          context,
          (_) => QuizScreen(subject: subject, unit: unit),
        );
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
          _choose(
            _Choice(
              _t('Choose department', 'ክፍል ይምረጡ'),
              _Action.departmentList,
            ),
          );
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
    _turn(choice.label, response);
  }

  Future<void> _send() async {
    final prompt = _input.text.trim();
    if (prompt.isEmpty || _searching) return;
    _input.clear();
    setState(() {
      _searching = true;
      _messages.add(_Message(prompt, assistant: false));
    });
    _scrollToEnd();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final match = _findMatch(prompt);
    final answer = match == null ? _fallback() : _reply(match);
    setState(() {
      _searching = false;
      _messages.add(
        _Message(
          answer,
          choices: _unit == null
              ? [
                  if (_subject != null)
                    _Choice(_t('Choose a unit'), _Action.unitList),
                  _Choice(_t('Change subject'), _Action.subjectList),
                ]
              : _unitActions(_unit!),
        ),
      );
    });
    _scrollToEnd();
  }

  Iterable<QuizUnit> _searchableUnits() {
    if (_subject != null) return quizUnitsForSubject(_subject!);
    if (_department != null) {
      return _subjects(_department!).expand(quizUnitsForSubject);
    }
    return quizUnitsBySubject.values.expand((units) => units);
  }

  _Match? _findMatch(String prompt) {
    const ignored = {
      'about',
      'after',
      'again',
      'also',
      'and',
      'are',
      'can',
      'does',
      'explain',
      'from',
      'help',
      'how',
      'into',
      'what',
      'when',
      'where',
      'which',
      'with',
      'would',
      'your',
      'this',
      'that',
      'have',
      'tell',
      'please',
    };
    final terms = RegExp(r'[a-zA-Z0-9]{4,}')
        .allMatches(prompt.toLowerCase())
        .map((m) => m.group(0)!)
        .where((word) => !ignored.contains(word))
        .toSet();
    if (terms.isEmpty) return null;
    _Match? best;
    for (final unit in _searchableUnits()) {
      for (final q in unit.questions) {
        final text = [
          q.question,
          q.explanation,
          ...q.options.map((o) => o.text),
        ].join(' ').toLowerCase();
        final hits = terms.where(text.contains).length;
        final strong = terms.any(
          (word) => word.length >= 6 && text.contains(word),
        );
        if (hits == 0 || (hits < 2 && !strong)) continue;
        String? subject;
        for (final entry in quizUnitsBySubject.entries) {
          if (entry.value.any((u) => u.unitId == unit.unitId)) {
            subject = entry.key;
            break;
          }
        }
        if (subject != null && (best == null || hits > best.score)) {
          best = _Match(subject, unit, q, hits);
        }
      }
    }
    return best;
  }

  String _reply(_Match match) {
    final context = _unit?.unitId == match.unit.unitId
        ? match.unit.title
        : '${match.subject} • ${match.unit.title}';
    final page = match.question.sourcePage == null
        ? ''
        : '\n\nSource page: ${match.question.sourcePage}';
    return 'I found a related explanation in $context:\n\n${match.question.question}\n\nAnswer: ${match.question.correctOption.text}\n\n${match.question.explanation}$page';
  }

  String _fallback() {
    final context = _unit?.title ?? _subject ?? _department;
    if (context == null) {
      return _t(
        'I can search the course questions and explanations built into the app. Choose your department and subject, or ask about a specific course concept.',
        'በመተግበሪያው ያሉ ጥያቄዎችንና ማብራሪያዎችን መፈለግ እችላለሁ። ክፍልዎንና ትምህርትዎን ይምረጡ ወይም የትምህርት ርዕስ ይጠይቁ።',
      );
    }
    return _t(
      'I couldn’t find a close match in the built-in explanations for $context. Try naming the concept, formula, or example. I can also show key ideas, work through an example, or open this unit’s practice.',
      'በ$context ውስጥ ተዛማጅ ማብራሪያ አላገኘሁም። ጽንሰ ሐሳቡን፣ ፎርሙላውን ወይም ምሳሌውን ይጻፉ። ዋና ሐሳቦችን ማየት፣ ምሳሌ መስራት ወይም ልምምድ መክፈት ይችላሉ።',
    );
  }

  void _reset() {
    setState(() {
      _department = null;
      _subject = null;
      _unit = null;
      _welcome();
    });
    _scrollToEnd();
  }

  String get _path {
    final parts = [
      if (_department != null) _departmentLabel(_department!),
      ?_subject,
      if (_unit != null) _unit!.title,
    ];
    return parts.isEmpty
        ? _t('Choose your study path', 'የትምህርት መንገድዎን ይምረጡ')
        : parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_amharic);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.aiTitle,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            Text(_t('Your personal study guide')),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _t('Start over', 'ከመጀመሪያ ጀምር'),
            onPressed: _reset,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const ThemeToggle(),
          LanguageToggle(
            isAmharic: _amharic,
            onChanged: (value) {
              setState(() => _amharic = value);
              widget.onLanguageChanged?.call(value);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.route_rounded, color: scheme.primary, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                itemCount: _messages.length + (_searching ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_searching && index == _messages.length) {
                    return _Typing(amharic: _amharic);
                  }
                  return _MessageRow(
                    message: _messages[index],
                    onChoice: _choose,
                  );
                },
              ),
            ),
            _Composer(
              controller: _input,
              amharic: _amharic,
              enabled: !_searching,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({required this.message, required this.onChoice});
  final _Message message;
  final ValueChanged<_Choice> onChoice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final assistant = message.assistant;
    final width = MediaQuery.sizeOf(context).width;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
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
                  radius: 15,
                  backgroundColor: AppColors.burgundy.withValues(alpha: 0.12),
                  foregroundColor: AppColors.burgundy,
                  child: const Icon(Icons.auto_awesome_rounded, size: 16),
                ),
                const SizedBox(width: 8),
              ],
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * 0.78),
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
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                    child: SelectableText(
                      message.text,
                      style: TextStyle(
                        color: assistant ? scheme.onSurface : scheme.onPrimary,
                        height: 1.45,
                        fontSize: 14,
                      ),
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
                  runSpacing: 2,
                  children: [
                    for (final choice in message.choices)
                      ActionChip(
                        onPressed: () => onChoice(choice),
                        avatar: Icon(_icon(choice.action), size: 16),
                        label: Text(choice.label),
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(color: scheme.outlineVariant),
                        backgroundColor: scheme.surface,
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
    }
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.amharic,
    required this.enabled,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool amharic;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: amharic
                    ? 'ጥያቄዎን ይጻፉ…'
                    : 'Ask about a topic or type a question…',
                prefixIcon: const Icon(Icons.edit_note_rounded),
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
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: amharic ? 'ላክ' : 'Send',
            onPressed: enabled ? onSend : null,
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: AppColors.burgundy,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.arrow_upward_rounded),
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
