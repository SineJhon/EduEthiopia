import 'package:flutter/widgets.dart';
import 'package:lucide_icons/lucide_icons.dart';

enum RoadmapIconName {
  flame,
  gem,
  book,
  lock,
  check,
  trophy,
  star,
  zap,
  gift,
  home,
  map,
  user,
  back,
  moon,
  sun,
  bulb,
  flask,
  target,
  heart,
  cap,
  play,
  x,
}

/// Inline Lucide glyphs used by the roadmap feature.
class RoadmapIcon extends StatelessWidget {
  const RoadmapIcon({
    required this.name,
    this.size = 24,
    this.color,
    super.key,
  });

  final RoadmapIconName name;
  final double size;
  final Color? color;

  IconData get _icon => switch (name) {
    RoadmapIconName.flame => LucideIcons.flame,
    RoadmapIconName.gem => LucideIcons.gem,
    RoadmapIconName.book => LucideIcons.bookOpen,
    RoadmapIconName.lock => LucideIcons.lock,
    RoadmapIconName.check => LucideIcons.check,
    RoadmapIconName.trophy => LucideIcons.trophy,
    RoadmapIconName.star => LucideIcons.star,
    RoadmapIconName.zap => LucideIcons.zap,
    RoadmapIconName.gift => LucideIcons.gift,
    RoadmapIconName.home => LucideIcons.home,
    RoadmapIconName.map => LucideIcons.map,
    RoadmapIconName.user => LucideIcons.user,
    RoadmapIconName.back => LucideIcons.arrowLeft,
    RoadmapIconName.moon => LucideIcons.moon,
    RoadmapIconName.sun => LucideIcons.sun,
    RoadmapIconName.bulb => LucideIcons.lightbulb,
    RoadmapIconName.flask => LucideIcons.flaskConical,
    RoadmapIconName.target => LucideIcons.target,
    RoadmapIconName.heart => LucideIcons.heart,
    RoadmapIconName.cap => LucideIcons.graduationCap,
    RoadmapIconName.play => LucideIcons.play,
    RoadmapIconName.x => LucideIcons.x,
  };

  @override
  Widget build(BuildContext context) {
    return Icon(_icon, size: size, color: color);
  }
}
