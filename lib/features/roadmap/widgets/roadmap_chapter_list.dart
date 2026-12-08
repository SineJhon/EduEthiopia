import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/chapters.dart';
import '../game/constants.dart';
import '../game/game_rules.dart';
import '../game/roadmap_localization.dart';
import '../state/roadmap_state.dart';
import '../theme/roadmap_colors.dart';
import 'roadmap_icon.dart';

class RoadmapChapterList extends StatelessWidget {
  const RoadmapChapterList({
    required this.state,
    required this.animate,
    required this.onCurrentChapter,
    required this.onToast,
    this.isAmharic = false,
    super.key,
  });

  final RoadmapState state;
  final bool animate;
  final ValueChanged<RoadmapChapter> onCurrentChapter;
  final ValueChanged<String> onToast;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final doneCount = state.currentChapter.clamp(0, roadmapChapters.length);
    final progress = doneCount / roadmapChapters.length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(RoadmapUiConstants.cardRadius),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              RoadmapIcon(
                name: RoadmapIconName.book,
                color: colors.g1,
                size: 22,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  strings.course,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.g1.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$doneCount/${roadmapChapters.length}',
                  style: TextStyle(
                    color: colors.g1,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: colors.line,
              valueColor: AlwaysStoppedAnimation(colors.g1),
            ),
          ),
          const SizedBox(height: 16),
          for (var index = 0; index < roadmapChapters.length; index++) ...[
            if (index > 0)
              SizedBox(
                width: RoadmapUiConstants.chapterBadgeSize,
                height: RoadmapUiConstants.chapterConnectorHeight,
                child: Center(
                  child: CustomPaint(
                    size: const Size(
                      2,
                      RoadmapUiConstants.chapterConnectorHeight,
                    ),
                    painter: _DottedConnectorPainter(color: colors.line),
                  ),
                ),
              ),
            _ChapterRow(
              chapter: roadmapChapters[index],
              isAmharic: isAmharic,
              index: index,
              state: state,
              animate: animate,
              onPressed: () {
                final chapterState = chapterProgressState(
                  chapterIndex: index,
                  currentChapter: state.currentChapter,
                );
                switch (chapterState) {
                  case ChapterProgressState.done:
                    onToast('Chapter completed');
                    break;
                  case ChapterProgressState.now:
                    onCurrentChapter(roadmapChapters[index]);
                    break;
                  case ChapterProgressState.locked:
                    HapticFeedback.selectionClick();
                    onToast(
                      isAmharic
                          ? 'መጀመሪያ ያለፈውን ምዕራፍ ይጨርሱ'
                          : 'Finish the previous chapter first',
                    );
                    break;
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ChapterRow extends StatefulWidget {
  const _ChapterRow({
    required this.chapter,
    required this.isAmharic,
    required this.index,
    required this.state,
    required this.animate,
    required this.onPressed,
  });

  final RoadmapChapter chapter;
  final bool isAmharic;
  final int index;
  final RoadmapState state;
  final bool animate;
  final VoidCallback onPressed;

  @override
  State<_ChapterRow> createState() => _ChapterRowState();
}

class _ChapterRowState extends State<_ChapterRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  ChapterProgressState get _chapterState => chapterProgressState(
    chapterIndex: widget.index,
    currentChapter: widget.state.currentChapter,
  );

  void _handleTap() {
    if (_chapterState == ChapterProgressState.locked && widget.animate) {
      _shakeController.forward(from: 0);
    }
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final isDone = _chapterState == ChapterProgressState.done;
    final stars =
        widget.state.starsByChapter[widget.chapter.id] ?? (isDone ? 1 : 0);
    final icon = _iconFor(widget.chapter.iconName);

    final card = Row(
      children: [
        SizedBox(
          width: RoadmapUiConstants.chapterBadgeSize,
          height: RoadmapUiConstants.chapterBadgeSize,
          child: Center(
            child: _ChapterBadge(
              state: _chapterState,
              icon: icon,
              animate: widget.animate,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ChapterCard(
            chapter: widget.chapter,
            isAmharic: widget.isAmharic,
            state: _chapterState,
            stars: stars,
            icon: icon,
            animate: widget.animate,
            onPressed: _handleTap,
          ),
        ),
      ],
    );

    if (_chapterState != ChapterProgressState.locked || !widget.animate) {
      return card;
    }
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final offset =
            math.sin(_shakeController.value * math.pi * 8) *
            (1 - _shakeController.value) *
            5;
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: card,
    );
  }

  RoadmapIconName _iconFor(String iconName) => switch (iconName) {
    'book' => RoadmapIconName.book,
    'bulb' => RoadmapIconName.bulb,
    'flask' => RoadmapIconName.flask,
    'target' => RoadmapIconName.target,
    'heart' => RoadmapIconName.heart,
    'cap' => RoadmapIconName.cap,
    _ => RoadmapIconName.book,
  };
}

class _ChapterBadge extends StatelessWidget {
  const _ChapterBadge({
    required this.state,
    required this.icon,
    required this.animate,
  });

  final ChapterProgressState state;
  final RoadmapIconName icon;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    if (state == ChapterProgressState.now && animate) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: -2, end: 2),
        duration: const Duration(milliseconds: 1250),
        curve: Curves.easeInOut,
        builder: (context, value, child) =>
            Transform.translate(offset: Offset(0, value), child: child),
        child: _badgeContent(colors, true),
      );
    }
    return _badgeContent(colors, state == ChapterProgressState.now);
  }

  Widget _badgeContent(RoadmapColors colors, bool current) {
    final background = switch (state) {
      ChapterProgressState.done => colors.g1,
      ChapterProgressState.now => colors.gold,
      ChapterProgressState.locked => colors.lock,
    };
    final foreground = state == ChapterProgressState.now
        ? const Color(0xFF533900)
        : Colors.white;
    final glyph = state == ChapterProgressState.done
        ? RoadmapIconName.check
        : state == ChapterProgressState.locked
        ? RoadmapIconName.lock
        : icon;

    return Container(
      width: RoadmapUiConstants.chapterBadgeSize,
      height: RoadmapUiConstants.chapterBadgeSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background,
        border: current ? Border.all(color: colors.g1, width: 3) : null,
        boxShadow: current
            ? [
                BoxShadow(
                  color: colors.gold.withValues(alpha: 0.45),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Center(
        child: RoadmapIcon(name: glyph, color: foreground, size: 25),
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.chapter,
    required this.isAmharic,
    required this.state,
    required this.stars,
    required this.icon,
    required this.animate,
    required this.onPressed,
  });

  final RoadmapChapter chapter;
  final bool isAmharic;
  final ChapterProgressState state;
  final int stars;
  final RoadmapIconName icon;
  final bool animate;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = RoadmapColors.of(context);
    final strings = RoadmapLocalization(isAmharic);
    final current = state == ChapterProgressState.now;
    final locked = state == ChapterProgressState.locked;
    final textColor = locked ? colors.muted : colors.text;

    final card = Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: current ? null : colors.card,
        gradient: current
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.g1.withValues(alpha: 0.10), colors.card],
              )
            : null,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: current ? colors.g1 : colors.line,
          width: current ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.chapterTitle(chapter),
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  strings.chapterTopic(chapter),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.muted, fontSize: 11),
                ),
                if (state == ChapterProgressState.done) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      for (var star = 0; star < 3; star++) ...[
                        RoadmapIcon(
                          name: RoadmapIconName.star,
                          size: 15,
                          color: star < stars ? colors.gold : colors.lock,
                        ),
                        if (star < 2) const SizedBox(width: 2),
                      ],
                    ],
                  ),
                ],
                if (current) ...[
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      _RewardChip(
                        label: isAmharic ? 'እስከ +50 XP' : 'up to +50 XP',
                        color: colors.gold,
                      ),
                      _RewardChip(
                        label: '+5 ${strings.gem}',
                        color: colors.cyan,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (current) ...[
            const SizedBox(width: 7),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.g1,
                boxShadow: [
                  BoxShadow(
                    color: colors.g2.withValues(alpha: 0.3),
                    offset: const Offset(0, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
            ),
          ],
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: true,
      label: _semanticsLabel(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: ExcludeSemantics(child: card),
        ),
      ),
    );
  }

  String _semanticsLabel() {
    return switch (state) {
      ChapterProgressState.done =>
        '${chapter.title}, completed, $stars of 3 stars',
      ChapterProgressState.now =>
        '${chapter.title}, current chapter, up to 50 XP and 5 gems',
      ChapterProgressState.locked => '${chapter.title}, locked',
    };
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: RoadmapColors.of(context).text,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DottedConnectorPainter extends CustomPainter {
  const _DottedConnectorPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawCircle(Offset(size.width / 2, y), 1, paint);
    }
  }

  @override
  bool shouldRepaint(_DottedConnectorPainter oldDelegate) =>
      oldDelegate.color != color;
}
