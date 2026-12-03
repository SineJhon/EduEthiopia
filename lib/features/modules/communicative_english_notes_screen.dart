import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/widgets/theme_toggle.dart';

class CommunicativeEnglishNotesScreen extends StatefulWidget {
  const CommunicativeEnglishNotesScreen({
    this.assetPath = 'assets/content/communicative_english_1/notes.json',
    this.appBarTitle = 'Communicative English',
    this.courseCode = 'FLEn 1011',
    super.key,
  });

  final String assetPath;
  final String appBarTitle;
  final String courseCode;

  @override
  State<CommunicativeEnglishNotesScreen> createState() =>
      _CommunicativeEnglishNotesScreenState();
}

class _CommunicativeEnglishNotesScreenState
    extends State<CommunicativeEnglishNotesScreen> {
  Map<String, dynamic>? _content;
  int _currentUnitIndex = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  void _navigateToUnit(int index) {
    if (index < 0 ||
        _content == null ||
        index >= (_content!['units'] as List<dynamic>).length) {
      return;
    }
    setState(() => _currentUnitIndex = index);
  }

  Future<void> _loadNotes() async {
    try {
      final source = await rootBundle.loadString(widget.assetPath);
      final decoded = jsonDecode(source);
      if (!mounted) return;
      setState(() {
        _content = Map<String, dynamic>.from(decoded as Map);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load the study notes.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.appBarTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: const [ThemeToggle(), SizedBox(width: 8)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : _buildUnitReader(context, colorScheme),
    );
  }

  Widget _buildUnitReader(BuildContext context, ColorScheme colorScheme) {
    final subjectTitle = _content!['subjectTitle'] as String;
    final units = (_content!['units'] as List<dynamic>)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList(growable: false);
    if (units.isEmpty) {
      return const Center(child: Text('No study units are available.'));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  subjectTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _CourseCodeBadge(courseCode: widget.courseCode),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity;
              if (velocity == null) return;
              if (velocity < 0) {
                _navigateToUnit(_currentUnitIndex + 1);
              } else if (velocity > 0) {
                _navigateToUnit(_currentUnitIndex - 1);
              }
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.04, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: _UnitCard(
                key: ValueKey(
                  units[_currentUnitIndex]['id'] ??
                      '${widget.assetPath}_$_currentUnitIndex',
                ),
                unit: units[_currentUnitIndex],
                selectable: true,
                showTopicSelector: false,
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: _UnitNavigation(
              currentIndex: _currentUnitIndex,
              unitCount: units.length,
              onPrevious: _currentUnitIndex == 0
                  ? null
                  : () => _navigateToUnit(_currentUnitIndex - 1),
              onNext: _currentUnitIndex >= units.length - 1
                  ? null
                  : () => _navigateToUnit(_currentUnitIndex + 1),
              onExit: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
      ],
    );
  }
}

class _CourseCodeBadge extends StatelessWidget {
  const _CourseCodeBadge({required this.courseCode});

  final String courseCode;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        courseCode,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _UnitNavigation extends StatelessWidget {
  const _UnitNavigation({
    required this.currentIndex,
    required this.unitCount,
    required this.onPrevious,
    required this.onNext,
    required this.onExit,
  });

  final int currentIndex;
  final int unitCount;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLastUnit = currentIndex >= unitCount - 1;
    return Material(
      color: colorScheme.surfaceContainerLow,
      elevation: 2,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('notes-previous-unit'),
                onPressed: onPrevious,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Previous'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${currentIndex + 1} / $unitCount',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    width: 52,
                    child: LinearProgressIndicator(
                      value: (currentIndex + 1) / unitCount,
                      minHeight: 3,
                      color: colorScheme.primary,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FilledButton.icon(
                key: ValueKey(isLastUnit ? 'notes-exit' : 'notes-next-unit'),
                onPressed: isLastUnit ? onExit : onNext,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: Icon(
                  isLastUnit
                      ? Icons.exit_to_app_rounded
                      : Icons.arrow_forward_rounded,
                  size: 18,
                ),
                label: Text(isLastUnit ? 'Exit' : 'Next'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FocusedStudyNoteScreen extends StatefulWidget {
  const FocusedStudyNoteScreen({
    required this.assetPath,
    required this.appBarTitle,
    required this.unitIndex,
    super.key,
  });

  final String assetPath;
  final String appBarTitle;
  final int unitIndex;

  @override
  State<FocusedStudyNoteScreen> createState() => _FocusedStudyNoteScreenState();
}

class _FocusedStudyNoteScreenState extends State<FocusedStudyNoteScreen> {
  late final Future<Map<String, dynamic>> _content = _loadContent();

  Future<Map<String, dynamic>> _loadContent() async {
    final source = await rootBundle.loadString(widget.assetPath);
    return Map<String, dynamic>.from(jsonDecode(source) as Map);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.appBarTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: const [ThemeToggle(), SizedBox(width: 8)],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _content,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load the study notes.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final content = snapshot.data!;
          final units = content['units'] as List<dynamic>;
          if (widget.unitIndex < 0 || widget.unitIndex >= units.length) {
            return const Center(child: Text('This note unit is unavailable.'));
          }
          final unit = Map<String, dynamic>.from(
            units[widget.unitIndex] as Map,
          );
          return _UnitCard(unit: unit);
        },
      ),
    );
  }
}

class _UnitCard extends StatefulWidget {
  const _UnitCard({
    required this.unit,
    this.selectable = false,
    this.showTopicSelector = true,
    super.key,
  });

  final Map<String, dynamic> unit;
  final bool selectable;
  final bool showTopicSelector;

  @override
  State<_UnitCard> createState() => _UnitCardState();
}

class _UnitCardState extends State<_UnitCard> {
  late final ScrollController _scrollController;
  late final List<GlobalKey> _topicKeys;
  int _selectedTopicIndex = 0;

  List<Map<String, dynamic>> get _topics =>
      (widget.unit['topics'] as List<dynamic>)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _topicKeys = List.generate(_topics.length, (_) => GlobalKey());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _jumpToTopic(int index) {
    setState(() => _selectedTopicIndex = index);
    final topicContext = _topicKeys[index].currentContext;
    if (topicContext == null) return;
    Scrollable.ensureVisible(
      topicContext,
      alignment: 0.06,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final topics = _topics;

    final noteContent = SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.primaryContainer,
                  colorScheme.primaryContainer.withValues(alpha: 0.62),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.unit['title'] as String,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        widget.showTopicSelector
                            ? '${topics.length} topics  ·  Select a topic to jump'
                            : '${topics.length} topics  ·  Read through the notes',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.showTopicSelector) ...[
            const SizedBox(height: 16),
            Text(
              'TOPICS',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: topics.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => ChoiceChip(
                  key: ValueKey('notes-topic-chip-$index'),
                  selected: _selectedTopicIndex == index,
                  showCheckmark: false,
                  label: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: Text(
                      topics[index]['title'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  onSelected: (_) => _jumpToTopic(index),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          for (var index = 0; index < topics.length; index++)
            _TopicCard(
              key: _topicKeys[index],
              topic: topics[index],
              position: index + 1,
              isSelected: _selectedTopicIndex == index,
            ),
        ],
      ),
    );
    return widget.selectable ? SelectionArea(child: noteContent) : noteContent;
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.position,
    required this.isSelected,
    super.key,
  });

  final Map<String, dynamic> topic;
  final int position;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final sections = (topic['sections'] as List<dynamic>)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: isSelected ? colorScheme.surfaceContainerLow : colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected
              ? colorScheme.primary.withValues(alpha: 0.6)
              : colorScheme.outlineVariant,
          width: isSelected ? 1.4 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: isSelected
                      ? colorScheme.primary
                      : colorScheme.secondaryContainer,
                  foregroundColor: isSelected
                      ? colorScheme.onPrimary
                      : colorScheme.onSecondaryContainer,
                  child: Text(
                    '$position',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    topic['title'] as String,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${sections.length} sections',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var index = 0; index < sections.length; index++)
              _Section(
                key: ValueKey('${topic['id'] ?? topic['title']}_$index'),
                section: sections[index],
              ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatefulWidget {
  const _Section({required this.section, super.key});

  final Map<String, dynamic> section;

  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState extends State<_Section> {
  bool _isHighlighted = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final heading = widget.section['heading'] as String?;
    final paragraphs =
        (widget.section['paragraphs'] as List<dynamic>?)
            ?.map((value) => value as String)
            .toList() ??
        const <String>[];
    final bullets =
        (widget.section['bullets'] as List<dynamic>?)
            ?.map((value) => value as String)
            .toList() ??
        const <String>[];
    final tableValue = widget.section['table'];
    final isReview = heading?.toLowerCase().contains('exam') ?? false;
    final accent = isReview ? colorScheme.tertiary : colorScheme.primary;
    final accentContainer = isReview
        ? colorScheme.tertiaryContainer
        : colorScheme.primaryContainer;
    final onAccentContainer = isReview
        ? colorScheme.onTertiaryContainer
        : colorScheme.onPrimaryContainer;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isHighlighted
            ? colorScheme.tertiaryContainer.withValues(alpha: 0.45)
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isHighlighted
              ? colorScheme.tertiary
              : colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (heading != null)
                Expanded(
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: accentContainer,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isReview) ...[
                              Icon(
                                Icons.lightbulb_rounded,
                                size: 15,
                                color: onAccentContainer,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Text(
                                heading,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: onAccentContainer,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_isHighlighted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.tertiary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'KEY IDEA',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: colorScheme.onTertiary,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              IconButton(
                tooltip: _isHighlighted
                    ? 'Remove key idea highlight'
                    : 'Highlight as key idea',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  setState(() => _isHighlighted = !_isHighlighted);
                },
                icon: Icon(
                  _isHighlighted
                      ? Icons.bookmark_added_rounded
                      : Icons.bookmark_add_outlined,
                  color: _isHighlighted
                      ? colorScheme.tertiary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final paragraph in paragraphs) ...[
            _StudyText(
              text: paragraph,
              style: Theme.of(context).textTheme.bodyLarge!
                  .copyWith(color: colorScheme.onSurface, height: 1.6),
            ),
            const SizedBox(height: 10),
          ],
          for (final bullet in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StudyText(
                      text: bullet,
                      style: Theme.of(context).textTheme.bodyLarge!
                          .copyWith(color: colorScheme.onSurface, height: 1.55),
                    ),
                  ),
                ],
              ),
            ),
          if (tableValue != null)
            _Table(table: Map<String, dynamic>.from(tableValue as Map)),
        ],
      ),
    );
  }
}

class _StudyText extends StatelessWidget {
  const _StudyText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final emphasis = RegExp(r'^(.{1,56}?)(:\s+| — | – | = )(.*)$')
        .firstMatch(text);
    if (emphasis == null) {
      return Text(text, style: style);
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${emphasis.group(1)}${emphasis.group(2)}',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
          TextSpan(text: emphasis.group(3)),
        ],
      ),
      style: style,
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.table});

  final Map<String, dynamic> table;

  @override
  Widget build(BuildContext context) {
    final headers = (table['headers'] as List<dynamic>)
        .map((value) => value as String)
        .toList();
    final rows = (table['rows'] as List<dynamic>)
        .map(
          (row) =>
              (row as List<dynamic>).map((value) => value as String).toList(),
        )
        .toList();
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        decoration: BoxDecoration(
          border: Border.all(color: colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.symmetric(
            inside: BorderSide(color: colorScheme.outlineVariant),
          ),
          children: [
            TableRow(
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(9),
                ),
              ),
              children: headers
                  .map(
                    (header) => Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        header,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            for (final row in rows)
              TableRow(
                children: row
                    .map(
                      (cell) => Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(cell),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
