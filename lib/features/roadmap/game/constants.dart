/// Shared numeric rules for the roadmap game.
abstract final class RoadmapGameConstants {
  static const int xpPerLevel = 100;
  static const int quizBaseXp = 20;
  static const int quizXpPerStar = 10;
  static const int chapterGemReward = 5;
  static const int streakXpReward = 20;
  static const int streakGemReward = 5;
  static const int answerRevealMilliseconds = 450;
  static const int starStaggerMilliseconds = 200;
  static const int confettiDurationSeconds = 2;
  static const int confettiParticleCount = 18;
  static const double confettiEmissionFrequency = 0.04;
}

/// Shared layout and motion values for the roadmap widgets.
abstract final class RoadmapUiConstants {
  static const double contentMaxWidth = 430;
  static const double pageHorizontalPadding = 20;
  static const double cardRadius = 24;
  static const double cardGap = 16;
  static const double heroRingSize = 64;
  static const double heroRingStroke = 6;
  static const double navigationHeight = 68;
  static const double chapterBadgeSize = 56;
  static const double chapterConnectorHeight = 22;
  static const double badgeCircleSize = 58;
  static const double minTapTarget = 48;
  static const int ringAnimationMilliseconds = 650;
  static const int pulseAnimationMilliseconds = 1100;
  static const int answerShakeMilliseconds = 320;
  static const double answerShakeDistance = 5;
  static const int toastDurationMilliseconds = 2200;
  static const int toastEntryMilliseconds = 240;
  static const int floatingXpDurationMilliseconds = 1200;
  static const double floatingXpRiseDistance = 48;
}
