import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/chapters.dart';
import '../game/constants.dart';
import '../game/game_rules.dart';
import '../game/roadmap_localization.dart';
import '../state/roadmap_controller.dart';
import '../theme/roadmap_colors.dart';
import '../widgets/roadmap_icon.dart';

/// Full intro, one-question quiz, score, and reward collection flow.
class RoadmapQuizSheet extends ConsumerStatefulWidget {
  const RoadmapQuizSheet({
    required this.chapter,
    this.isAmharic = false,
    super.key,
  });

  final RoadmapChapter chapter;
  final bool isAmharic;

  @override
  ConsumerState<RoadmapQuizSheet> createState() => _RoadmapQuizSheetState();
}

enum _QuizStage { intro, question, result }

class _RoadmapQuizSheetState extends ConsumerState<RoadmapQuizSheet> {
  _QuizStage _stage = _QuizStage.intro;
  int _wrongAnswers = 0;
  int? _selectedOption;
  bool _showCorrectAnswer = false;
  bool _answerLocked = false;
  int _visibleStars = 0;
  Timer? _answerTimer;
  Timer? _starTimer;
  bool _collecting = false;

  bool get _animationsEnabled => !MediaQuery.disableAnimationsOf(context);

  @override
  void dispose() {
    _answerTimer?.cancel();
    _starTimer?.cancel();
    super.dispose();
  }

  void _startQuestion() {
    setState(() => _stage = _QuizStage.question);
  }

  void _answer(int optionIndex) {
    if (_answerLocked || _stage != _QuizStage.question) return;
    final isCorrect = optionIndex == widget.chapter.question.correctOptionIndex;
    HapticFeedback.selectionClick();

    setState(() {
      _selectedOption = optionIndex;
      _wrongAnswers += isCorrect ? 0 : 1;
      _showCorrectAnswer = !isCorrect && _wrongAnswers >= 2;
      _answerLocked = isCorrect || _wrongAnswers >= 2;
    });

    if (isCorrect || _wrongAnswers >= 2) {
      _answerTimer?.cancel();
      _answerTimer = Timer(
        const Duration(
          milliseconds: RoadmapGameConstants.answerRevealMilliseconds,
        ),
        _showResult,
      );
    }
  }

  void _showResult() {
    if (!mounted) return;
    final totalStars = quizScoreForWrongAnswers(_wrongAnswers).stars;
    setState(() => _stage = _QuizStage.result);
    _visibleStars = _animationsEnabled ? 0 : totalStars;
    _starTimer?.cancel();
    if (!_animationsEnabled) return;
    _starTimer = Timer.periodic(
      const Duration(
        milliseconds: RoadmapGameConstants.starStaggerMilliseconds,
      ),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        final totalStars = quizScoreForWrongAnswers(_wrongAnswers).stars;
        setState(
          () => _visibleStars = (_visibleStars + 1).clamp(0, totalStars),
        );
        if (_visibleStars >= totalStars) timer.cancel();
      },
    );
  }

  Future<void> _collect() async {
    if (_collecting) return;
    setState(() => _collecting = true);
    final score = quizScoreForWrongAnswers(_wrongAnswers);
    try {
      final result = await ref
          .read(roadmapControllerProvider.notifier)
          .completeChapter(chapterId: widget.chapter.id, stars: score.stars);
      if (!mounted) return;
      if (!result.success) {
        setState(() => _collecting = false);
        return;
      }
      Navigator.of(context).pop(result);
    } catch (_) {
      if (mounted) setState(() => _collecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    return FocusScope(
      autofocus: true,
      child: FocusTraversalGroup(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: widget.isAmharic ? 'ምዕራፉን ዝጋ' : 'Close chapter',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const RoadmapIcon(name: RoadmapIconName.x),
                  ),
                ),
                AnimatedSwitcher(
                  duration: Duration(
                    milliseconds: _animationsEnabled ? 220 : 0,
                  ),
                  child: switch (_stage) {
                    _QuizStage.intro => _buildIntro(colors),
                    _QuizStage.question => _buildQuestion(colors),
                    _QuizStage.result => _buildResult(colors),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro(RoadmapColors colors) {
    final strings = RoadmapLocalization(widget.isAmharic);
    return Column(
      key: const ValueKey('intro'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.gold.withValues(alpha: 0.2),
            ),
            child: RoadmapIcon(
              name: _chapterIcon(widget.chapter.iconName),
              size: 34,
              color: colors.gold,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          strings.chapterTitle(widget.chapter),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.text,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '${strings.chapterTopic(widget.chapter)} · 1 ${widget.isAmharic ? 'ፈጣን ጥያቄ' : 'quick question'}',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.muted),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            _RewardChip(label: widget.isAmharic ? 'እስከ +50 XP' : 'up to +50 XP', color: colors.gold),
            _RewardChip(label: '+5 ${strings.gem}', color: colors.cyan),
          ],
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _startQuestion,
          child: Text(widget.isAmharic ? 'ምዕራፉን ጀምር' : 'Start chapter'),
        ),
      ],
    );
  }

  Widget _buildQuestion(RoadmapColors colors) {
    final question = widget.chapter.question;
    final strings = RoadmapLocalization(widget.isAmharic);
    final options = strings.questionOptions(widget.chapter);
    return Column(
      key: const ValueKey('question'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.isAmharic ? 'ጥያቄ 1 ከ 1' : 'QUESTION 1 OF 1',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.g1,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          strings.questionPrompt(widget.chapter),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.text,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 20),
        for (var index = 0; index < options.length; index++) ...[
          _buildOption(options[index], index),
          if (index < options.length - 1) const SizedBox(height: 10),
        ],
        if (_showCorrectAnswer) ...[
          const SizedBox(height: 10),
          Text(
            widget.isAmharic
                ? 'ትክክለኛው መልስ፦ ${options[question.correctOptionIndex]}'
                : 'Correct answer: ${options[question.correctOptionIndex]}',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.g1, fontWeight: FontWeight.w800),
          ),
        ],
        if (_wrongAnswers == 1 && !_answerLocked) ...[
          const SizedBox(height: 10),
          Text(
            widget.isAmharic ? 'ሌላ መልስ ይሞክሩ' : 'Try another answer',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted),
          ),
        ],
      ],
    );
  }

  _AnswerState _optionState(int index) {
    if (index == widget.chapter.question.correctOptionIndex &&
        _showCorrectAnswer) {
      return _AnswerState.correct;
    }
    if (index != _selectedOption) return _AnswerState.idle;
    return index == widget.chapter.question.correctOptionIndex
        ? _AnswerState.correct
        : _AnswerState.wrong;
  }

  Widget _buildOption(String label, int index) {
    final option = _AnswerOption(
      label: label,
      state: _optionState(index),
      enabled:
          !_answerLocked && !(_selectedOption == index && _wrongAnswers > 0),
      onPressed: () => _answer(index),
    );
    if (_optionState(index) != _AnswerState.wrong || !_animationsEnabled) {
      return option;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey('wrong-option-$index-$_wrongAnswers'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(
        milliseconds: RoadmapUiConstants.answerShakeMilliseconds,
      ),
      builder: (context, value, child) {
        final offset =
            math.sin(value * math.pi * 8) *
            (1 - value) *
            RoadmapUiConstants.answerShakeDistance;
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: option,
    );
  }

  Widget _buildResult(RoadmapColors colors) {
    final score = quizScoreForWrongAnswers(_wrongAnswers);
    final strings = RoadmapLocalization(widget.isAmharic);
    final headline = switch (score.stars) {
      3 => widget.isAmharic ? 'ፍጹም!' : 'Perfect!',
      2 => widget.isAmharic ? 'በጣም ጥሩ!' : 'Great job!',
      _ => widget.isAmharic ? 'ምዕራፉ ተጠናቋል' : 'Chapter complete',
    };
    final subline = score.stars == 3
        ? (widget.isAmharic ? 'በመጀመሪያው ሙከራ ትክክል መለሱ!' : 'You got it on the first try!')
        : score.stars == 2
        ? (widget.isAmharic ? 'አንድ ተጨማሪ ሙከራ ብቻ ወስዶብዎታል።' : 'One more try and you got it.')
        : (widget.isAmharic ? 'ይህን ርዕስ ለመቆጣጠር ልምምድ ይቀጥሉ።' : 'Keep practicing to master this topic.');

    return Column(
      key: const ValueKey('result'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < 3; index++) ...[
              TweenAnimationBuilder<double>(
                key: ValueKey('result-star-$index'),
                tween: Tween(end: index < _visibleStars ? 1 : 0),
                duration: const Duration(milliseconds: 220),
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: RoadmapIcon(
                  name: RoadmapIconName.star,
                  size: 42,
                  color: index < score.stars ? colors.gold : colors.lock,
                ),
              ),
              if (index < 2) const SizedBox(width: 7),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Text(
          headline,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.text,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subline,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.muted),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            _RewardChip(label: '+${score.xpReward} XP', color: colors.gold),
            _RewardChip(label: '+5 ${strings.gem}', color: colors.cyan),
          ],
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _collecting ? null : _collect,
          child: _collecting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.isAmharic ? 'ሽልማቶችን ውሰድ' : 'Collect rewards'),
        ),
      ],
    );
  }
}

enum _AnswerState { idle, correct, wrong }

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.label,
    required this.state,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final _AnswerState state;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final foreground = switch (state) {
      _AnswerState.correct => colors.g1,
      _AnswerState.wrong => colors.red,
      _AnswerState.idle => colors.text,
    };
    final background = switch (state) {
      _AnswerState.correct => colors.g1.withValues(alpha: 0.12),
      _AnswerState.wrong => colors.red.withValues(alpha: 0.12),
      _AnswerState.idle => colors.card,
    };
    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: background,
        foregroundColor: foreground,
        side: BorderSide(color: foreground.withValues(alpha: 0.45)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, textAlign: TextAlign.left)),
          if (state == _AnswerState.correct)
            RoadmapIcon(
              name: RoadmapIconName.check,
              color: colors.g1,
              size: 19,
            ),
          if (state == _AnswerState.wrong)
            RoadmapIcon(name: RoadmapIconName.x, color: colors.red, size: 19),
        ],
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: RoadmapColors.of(context).text,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

RoadmapIconName _chapterIcon(String iconName) => switch (iconName) {
  'book' => RoadmapIconName.book,
  'bulb' => RoadmapIconName.bulb,
  'flask' => RoadmapIconName.flask,
  'target' => RoadmapIconName.target,
  'heart' => RoadmapIconName.heart,
  'cap' => RoadmapIconName.cap,
  _ => RoadmapIconName.book,
};
