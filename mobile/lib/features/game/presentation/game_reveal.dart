import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import 'game_question.dart';

import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

class GameReveal extends StatelessWidget {
  const GameReveal({
    required this.prompt,
    required this.prediction,
    this.answer,
    required this.correct,
    required this.message,
    this.points,
    this.animate = true,
    super.key,
  });

  final String prompt;
  final ({String label, String value}) prediction;
  final ({String label, String value})? answer;
  final bool? correct;
  final String? message, points;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context) || !animate;
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(
          switch (correct) {
            true => '¡Coincidieron!',
            false => 'Esta vez no coincidieron',
            null => '¿Coincidieron?',
          },
          textAlign: TextAlign.center,
          style: type.titleMedium?.copyWith(
            color: correct == true ? PillaraTokens.pink : PillaraTokens.muted,
          ),
        ),
        const SizedBox(height: 12),
        QuestionPrompt(prompt),
        const SizedBox(height: 26),
        TweenAnimationBuilder<double>(
          key: ValueKey(correct),
          tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
          duration: reduceMotion ? Duration.zero : PillaraTokens.revealMotion,
          curve: Curves.easeOutCubic,
          builder: (context, progress, child) =>
              Opacity(opacity: reduceMotion ? 1 : progress, child: child),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GameResponsePair(
                prediction: prediction,
                answer: answer,
                correct: correct,
              ),
              if (correct case final bool matched) ...[
                const SizedBox(height: 24),
                Icon(
                  matched ? PillaraIcons.heart : PillaraIcons.heart,
                  size: 40,
                  color: matched ? PillaraTokens.pink : PillaraTokens.purple,
                  shadows: matched
                      ? const [Shadow(color: Color(0xaad866a0), blurRadius: 19)]
                      : const [],
                ),
              ],
              if (points case final String value) ...[
                const SizedBox(height: 8),
                Text(
                  value,
                  textAlign: TextAlign.center,
                  style: type.titleMedium?.copyWith(color: PillaraTokens.pink),
                ),
              ],
              if (message case final String value) ...[
                const SizedBox(height: 14),
                Text(
                  value,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: PillaraTokens.muted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class GameResponsePair extends StatelessWidget {
  const GameResponsePair({
    required this.prediction,
    this.answer,
    this.correct,
    super.key,
  });

  final ({String label, String value}) prediction;
  final ({String label, String value})? answer;
  final bool? correct;

  @override
  Widget build(BuildContext context) {
    final predictionCard = _ResponseCard(response: prediction);
    final response = answer;
    if (response == null) return predictionCard;
    final answerCard = _ResponseCard(
      response: response,
      accent: switch (correct) {
        true => PillaraTokens.pink,
        false => PillaraTokens.purple,
        null => null,
      },
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelWidth = MediaQuery.textScalerOf(context).scale(150);
        if (constraints.maxWidth < 2 * labelWidth + 12) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [predictionCard, const SizedBox(height: 10), answerCard],
          );
        }
        // Table sizes the row from the laid-out children and stretches both
        // cells to it, so fractional text heights can't overflow like they did
        // with IntrinsicHeight.
        return Table(
          columnWidths: const {0: FlexColumnWidth(), 1: FlexColumnWidth()},
          defaultVerticalAlignment: TableCellVerticalAlignment.fill,
          children: [
            TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: predictionCard,
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: answerCard,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ResponseCard extends StatelessWidget {
  const _ResponseCard({required this.response, this.accent});

  final ({String label, String value}) response;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final color = accent;
    return GlassCard(
      radius: PillaraTokens.of(context).cardRadius,
      elevated: color != null,
      gradient: color == null
          ? PillaraTokens.optionGlass
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(PillaraTokens.elevated, color, .26)!,
                PillaraTokens.surface,
                Color.lerp(PillaraTokens.elevated, color, .32)!,
              ],
            ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              response.label,
              style: type.labelLarge?.copyWith(
                color: color ?? PillaraTokens.muted,
              ),
            ),
            const SizedBox(height: 10),
            Text(response.value, style: type.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class GameWaitPanel extends StatelessWidget {
  const GameWaitPanel({
    required this.title,
    required this.description,
    this.hint,
    super.key,
  });

  final String title, description;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      liveRegion: true,
      child: GlassCard(
        radius: PillaraTokens.of(context).cardRadius,
        elevated: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
                duration: reduceMotion
                    ? Duration.zero
                    : PillaraTokens.revealMotion,
                builder: (context, progress, _) {
                  final pulse = 4 * progress * (1 - progress);
                  return Icon(
                    PillaraIcons.hourglass,
                    size: 38,
                    color: PillaraTokens.pink,
                    shadows: [
                      Shadow(
                        color: PillaraTokens.pink.withValues(
                          alpha: .55 * pulse,
                        ),
                        blurRadius: 18,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall
                    ?.copyWith(fontSize: 29, letterSpacing: -.5),
              ),
              const SizedBox(height: 10),
              Text(description, textAlign: TextAlign.center),
              if (hint case final String value) ...[
                const SizedBox(height: 10),
                Text(
                  value,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: PillaraTokens.muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
