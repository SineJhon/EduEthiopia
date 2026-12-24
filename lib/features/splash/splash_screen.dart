import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Animated splash screen that draws the brand emblem and ring before
/// revealing the Edu Ethiopia logo and wordmark.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    required this.onFinished,
    this.isAmharic = false,
    super.key,
  });

  final VoidCallback onFinished;
  final bool isAmharic;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _drawProgress;
  late final Animation<double> _logoReveal;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );

    _drawProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.68, curve: Curves.easeInOutCubic),
    );

    _logoReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 0.82, curve: Curves.easeOutBack),
    );

    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.65, 0.95, curve: Curves.easeOut),
    );

    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.65, 0.95, curve: Curves.easeOutCubic),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_completed) {
        _completed = true;
        unawaited(
          Future<void>.delayed(const Duration(milliseconds: 280), () {
            if (mounted) widget.onFinished();
          }),
        );
      }
    });

    unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    colorScheme.surface,
                    Color.alphaBlend(
                      AppColors.green.withValues(alpha: 0.10),
                      colorScheme.surface,
                    ),
                  ]
                : [
                    colorScheme.surface,
                    Color.alphaBlend(
                      AppColors.green.withValues(alpha: 0.06),
                      colorScheme.surface,
                    ),
                  ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final revealScale =
                    0.72 + (0.28 * _logoReveal.value.clamp(0.0, 1.15));
                final revealOpacity = _logoReveal.value.clamp(0.0, 1.0);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 152,
                      height: 152,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(152, 152),
                            painter: _LogoDrawPainter(
                              progress: _drawProgress.value,
                              revealOpacity: revealOpacity,
                            ),
                          ),
                          Opacity(
                            opacity: revealOpacity,
                            child: Transform.scale(
                              scale: revealScale,
                              child: Container(
                                width: 108,
                                height: 108,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.gold.withValues(
                                        alpha: 0.25 * revealOpacity,
                                      ),
                                      blurRadius: 20,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/edu_ethiopia_logo.jpg',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeTransition(
                      opacity: _textFade,
                      child: SlideTransition(
                        position: _textSlide,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Edu Ethiopia',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.4,
                                    color: colorScheme.onSurface,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.isAmharic
                                  ? 'የኢትዮጵያ ዩኒቨርሲቲ ተማሪዎች መድረክ'
                                  : 'Ethiopian University Study Companion',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoDrawPainter extends CustomPainter {
  _LogoDrawPainter({
    required this.progress,
    required this.revealOpacity,
  });

  final double progress;
  final double revealOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.45;
    final innerRadius = size.width * 0.39;

    // 1. Outer tricolor-inspired arc draw (green, gold, burgundy segments).
    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final outerPath = Path()
      ..addArc(outerRect, -math.pi / 2, math.pi * 2);

    _drawTrimmedPath(
      canvas: canvas,
      path: outerPath,
      progress: (progress / 0.75).clamp(0.0, 1.0),
      paint: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [
            AppColors.green,
            AppColors.gold,
            AppColors.burgundy,
            AppColors.green,
          ],
        ).createShader(outerRect),
    );

    // 2. Inner gold ring draw (slightly delayed).
    final innerT = ((progress - 0.15) / 0.7).clamp(0.0, 1.0);
    if (innerT > 0) {
      final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
      final innerPath = Path()
        ..addArc(innerRect, math.pi / 2, math.pi * 2);
      _drawTrimmedPath(
        canvas: canvas,
        path: innerPath,
        progress: innerT,
        paint: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = AppColors.gold.withValues(alpha: 0.8),
      );
    }

    // 3. Stylized open-book emblem drawn in the center, fading out as the
    //    photographic brand logo fades in.
    final emblemOpacity = (1.0 - revealOpacity).clamp(0.0, 1.0);
    if (emblemOpacity > 0.01) {
      final bookT = ((progress - 0.1) / 0.65).clamp(0.0, 1.0);
      final w = size.width * 0.28;
      final h = size.height * 0.20;
      final bookPath = Path()
        // Left page
        ..moveTo(center.dx, center.dy + h * 0.45)
        ..quadraticBezierTo(
          center.dx - w * 0.55,
          center.dy + h * 0.25,
          center.dx - w,
          center.dy + h * 0.4,
        )
        ..lineTo(center.dx - w, center.dy - h * 0.45)
        ..quadraticBezierTo(
          center.dx - w * 0.5,
          center.dy - h * 0.65,
          center.dx,
          center.dy - h * 0.3,
        )
        // Right page
        ..quadraticBezierTo(
          center.dx + w * 0.5,
          center.dy - h * 0.65,
          center.dx + w,
          center.dy - h * 0.45,
        )
        ..lineTo(center.dx + w, center.dy + h * 0.4)
        ..quadraticBezierTo(
          center.dx + w * 0.55,
          center.dy + h * 0.25,
          center.dx,
          center.dy + h * 0.45,
        )
        // Spine
        ..moveTo(center.dx, center.dy - h * 0.3)
        ..lineTo(center.dx, center.dy + h * 0.45);

      _drawTrimmedPath(
        canvas: canvas,
        path: bookPath,
        progress: bookT,
        paint: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.green.withValues(alpha: emblemOpacity),
      );
    }
  }

  void _drawTrimmedPath({
    required Canvas canvas,
    required Path path,
    required double progress,
    required Paint paint,
  }) {
    if (progress <= 0) return;
    for (final metric in path.computeMetrics()) {
      final length = metric.length * progress;
      if (length > 0) {
        canvas.drawPath(metric.extractPath(0, length), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LogoDrawPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.revealOpacity != revealOpacity;
}
