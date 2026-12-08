import 'package:flutter/widgets.dart';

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

  static const Map<RoadmapIconName, IconData> _icons = {
    RoadmapIconName.flame: IconData(0xf2e9, fontFamily: 'Lucide'),
    RoadmapIconName.gem: IconData(0xf32a, fontFamily: 'Lucide'),
    RoadmapIconName.book: IconData(0xf1b6, fontFamily: 'Lucide'),
    RoadmapIconName.lock: IconData(0xf3ae, fontFamily: 'Lucide'),
    RoadmapIconName.check: IconData(0xf1ee, fontFamily: 'Lucide'),
    RoadmapIconName.trophy: IconData(0xf54e, fontFamily: 'Lucide'),
    RoadmapIconName.star: IconData(0xf500, fontFamily: 'Lucide'),
    RoadmapIconName.zap: IconData(0xf5a3, fontFamily: 'Lucide'),
    RoadmapIconName.gift: IconData(0xf32c, fontFamily: 'Lucide'),
    RoadmapIconName.home: IconData(0xf35e, fontFamily: 'Lucide'),
    RoadmapIconName.map: IconData(0xf3bf, fontFamily: 'Lucide'),
    RoadmapIconName.user: IconData(0xf564, fontFamily: 'Lucide'),
    RoadmapIconName.back: IconData(0xf14f, fontFamily: 'Lucide'),
    RoadmapIconName.moon: IconData(0xf3eb, fontFamily: 'Lucide'),
    RoadmapIconName.sun: IconData(0xf50f, fontFamily: 'Lucide'),
    RoadmapIconName.bulb: IconData(0xf394, fontFamily: 'Lucide'),
    RoadmapIconName.flask: IconData(0xf2ec, fontFamily: 'Lucide'),
    RoadmapIconName.target: IconData(0xf528, fontFamily: 'Lucide'),
    RoadmapIconName.heart: IconData(0xf354, fontFamily: 'Lucide'),
    RoadmapIconName.cap: IconData(0xf33e, fontFamily: 'Lucide'),
    RoadmapIconName.play: IconData(0xf457, fontFamily: 'Lucide'),
    RoadmapIconName.x: IconData(0xf59e, fontFamily: 'Lucide'),
  };

  IconData get _icon => _icons[name]!;

  @override
  Widget build(BuildContext context) {
    return Icon(_icon, size: size, color: color);
  }
}
