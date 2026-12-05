import 'package:flutter/material.dart';

import '../../../core/design/app_dimensions.dart';
import '../../../core/security/screen_capture_protection.dart';
import '../../../core/widgets/theme_toggle.dart';
import 'quiz_data.dart';
import 'quiz_models.dart';

class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({required this.result, this.keepQuizScreen = false, super.key});

  final QuizAttemptResult result;
  final bool keepQuizScreen;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final passed = result.percentage >= 60;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scoreColor = passed
        ? (isDark ? const Color(0xFF83D6A0) : const Color(0xFF17834F))
        : (isDark ? const Color(0xFFFF9B91) : const Color(0xFFB3261E));
    return ScreenCaptureProtection(child: Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Results', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [ThemeToggle(), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.md,
            AppDimensions.sm,
            AppDimensions.md,
            AppDimensions.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                result.unitTitle,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                '${result.correct} / ${result.totalQuestions} correct',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: scoreColor.withValues(alpha: 0.48),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scoreColor.withValues(alpha: isDark ? 0.10 : 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: scoreColor.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        passed
                            ? Icons.workspace_premium_rounded
                            : Icons.refresh_rounded,
                        color: scoreColor,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${result.percentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: scoreColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      passed ? 'Passed' : 'Not passed',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: scoreColor,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              _StatRow(label: 'Correct', value: '${result.correct}', color: isDark ? const Color(0xFF83D6A0) : const Color(0xFF17834F)),
              _StatRow(label: 'Incorrect', value: '${result.incorrect}', color: isDark ? const Color(0xFFFF9B91) : const Color(0xFFB3261E)),
              _StatRow(
                  label: 'Total', value: '${result.totalQuestions}',
                  color: colorScheme.onSurfaceVariant),
              const SizedBox(height: AppDimensions.lg),
              if (result.incorrectReviews.isNotEmpty) ...[
                Text(
                  'Review Incorrect Answers',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: result.incorrectReviews.length,
                  itemBuilder: (context, i) =>
                      _ReviewItem(item: result.incorrectReviews[i]),
                ),
                const SizedBox(height: AppDimensions.md),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop(); // leave result screen
                        if (!keepQuizScreen) Navigator.of(context).pop();
                      },
                      child: const Text('Back to Units'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(context).pop(); // leave result screen
                        if (!keepQuizScreen) Navigator.of(context).pop();
                      },
                      child: const Text('Retry Unit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({required this.item});
  final QuizReviewItem item;
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wrongColor = isDark
        ? const Color(0xFFFF9B91)
        : const Color(0xFFB3261E);
    final correctColor = isDark
        ? const Color(0xFF83D6A0)
        : const Color(0xFF17834F);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.question.question, style: TextStyle(fontWeight: FontWeight.w700, color: colorScheme.onSurface)),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.cancel_rounded, color: wrongColor, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text('You: ${item.selectedOptionId.isNotEmpty ? item.selectedOptionId : '—'}', style: TextStyle(color: wrongColor, fontSize: 12, fontWeight: FontWeight.w700))),
                const SizedBox(width: 12),
                Icon(Icons.check_circle_rounded, color: correctColor, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text('Correct: ${item.correctOptionId}', style: TextStyle(color: correctColor, fontSize: 12, fontWeight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: 6),
            Text(item.question.explanation, style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

