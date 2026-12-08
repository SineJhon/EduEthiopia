import 'package:flutter/material.dart';

/// Roadmap-only design tokens. These colors are scoped to the roadmap route.
@immutable
class RoadmapColors extends ThemeExtension<RoadmapColors> {
  const RoadmapColors({
    required this.bg,
    required this.card,
    required this.text,
    required this.muted,
    required this.line,
    required this.lock,
    required this.g1,
    required this.g2,
    required this.gold,
    required this.red,
    required this.orange,
    required this.cyan,
  });

  final Color bg;
  final Color card;
  final Color text;
  final Color muted;
  final Color line;
  final Color lock;
  final Color g1;
  final Color g2;
  final Color gold;
  final Color red;
  final Color orange;
  final Color cyan;

  static const light = RoadmapColors(
    bg: Color(0xFFE8F0EA),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF12251A),
    muted: Color(0xFF697C70),
    line: Color(0xFFD3E1D8),
    lock: Color(0xFFCDD7D0),
    g1: Color(0xFF14804F),
    g2: Color(0xFF0A4D31),
    gold: Color(0xFFF5B72E),
    red: Color(0xFFE5484D),
    orange: Color(0xFFFF7A1A),
    cyan: Color(0xFF18B6D9),
  );

  static const dark = RoadmapColors(
    bg: Color(0xFF08110C),
    card: Color(0xFF12201A),
    text: Color(0xFFE8F5EC),
    muted: Color(0xFF8AA093),
    line: Color(0xFF1F3329),
    lock: Color(0xFF2A3B32),
    g1: Color(0xFF14804F),
    g2: Color(0xFF0A4D31),
    gold: Color(0xFFF5B72E),
    red: Color(0xFFE5484D),
    orange: Color(0xFFFF7A1A),
    cyan: Color(0xFF18B6D9),
  );

  static RoadmapColors of(BuildContext context) {
    return Theme.of(context).extension<RoadmapColors>() ?? light;
  }

  @override
  RoadmapColors copyWith({
    Color? bg,
    Color? card,
    Color? text,
    Color? muted,
    Color? line,
    Color? lock,
    Color? g1,
    Color? g2,
    Color? gold,
    Color? red,
    Color? orange,
    Color? cyan,
  }) {
    return RoadmapColors(
      bg: bg ?? this.bg,
      card: card ?? this.card,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      lock: lock ?? this.lock,
      g1: g1 ?? this.g1,
      g2: g2 ?? this.g2,
      gold: gold ?? this.gold,
      red: red ?? this.red,
      orange: orange ?? this.orange,
      cyan: cyan ?? this.cyan,
    );
  }

  @override
  RoadmapColors lerp(covariant RoadmapColors? other, double t) {
    if (other == null) return this;
    return RoadmapColors(
      bg: Color.lerp(bg, other.bg, t)!,
      card: Color.lerp(card, other.card, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      lock: Color.lerp(lock, other.lock, t)!,
      g1: Color.lerp(g1, other.g1, t)!,
      g2: Color.lerp(g2, other.g2, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      red: Color.lerp(red, other.red, t)!,
      orange: Color.lerp(orange, other.orange, t)!,
      cyan: Color.lerp(cyan, other.cyan, t)!,
    );
  }
}
