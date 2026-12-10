import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import 'game_preparation.dart';

import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

class QuestionEntrance extends StatelessWidget {
  const QuestionEntrance({
    required this.identity,
    required this.child,
    super.key,
  });

  final Object identity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = KeyedSubtree(key: ValueKey(identity), child: child);
    if (MediaQuery.disableAnimationsOf(context)) return content;

    return AnimatedSwitcher(
      duration: PillaraTokens.questionMotion,
      switchInCurve: Curves.easeOutCubic,
      // A previous question must not remain interactive or visible.
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 16 * (1 - animation.value)),
            child: child,
          ),
        ),
      ),
      child: content,
    );
  }
}

class QuestionPrompt extends StatelessWidget {
  const QuestionPrompt(this.prompt, {super.key});

  final String prompt;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      prompt,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.displaySmall
          ?.copyWith(fontSize: 34, height: 1.14, letterSpacing: -.9),
    ),
  );
}

class QuestionOptions extends StatelessWidget {
  const QuestionOptions({
    required this.options,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final Iterable<({String id, String label})> options;
  final String? selected;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, option) in options.indexed)
          Padding(
            key: ValueKey(option.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
              duration: reduceMotion
                  ? Duration.zero
                  : PillaraTokens.questionMotion,
              curve: Interval(
                index.clamp(0, 3) * .11,
                1,
                curve: Curves.easeOutCubic,
              ),
              builder: (context, progress, child) =>
                  Opacity(opacity: reduceMotion ? 1 : progress, child: child),
              child: _QuestionOption(
                marker: index < 26
                    ? String.fromCharCode(65 + index)
                    : '${index + 1}',
                label: option.label,
                selected: option.id == selected,
                onPressed: onSelect == null ? null : () => onSelect!(option.id),
              ),
            ),
          ),
      ],
    );
  }
}

class _QuestionOption extends StatelessWidget {
  const _QuestionOption({
    required this.marker,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String marker;
  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PillaraTokens.segmentMotion;
    final radius = BorderRadius.circular(
      PillaraTokens.of(context).controlRadius,
    );
    return Semantics(
      selected: selected,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: selected ? PillaraTokens.pink : PillaraTokens.glassEdge,
          ),
          gradient: selected
              ? PillaraTokens.selectionGlass
              : PillaraTokens.optionGlass,
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x45ec8eb2),
                    blurRadius: 14,
                    offset: Offset(0, 3),
                  ),
                ]
              : const [],
        ),
        child: TextButton(
          onPressed: onPressed,
          style:
              TextButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                visualDensity: VisualDensity.standard,
                foregroundColor: PillaraTokens.ink,
                disabledForegroundColor: PillaraTokens.muted,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                shape: RoundedRectangleBorder(borderRadius: radius),
              ).copyWith(
                animationDuration: duration,
                side: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? const BorderSide(color: PillaraTokens.ink, width: 2)
                      : BorderSide.none,
                ),
              ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? PillaraTokens.pink
                        : PillaraTokens.elevated,
                  ),
                  child: Text(
                    marker,
                    style: TextStyle(
                      color: selected
                          ? PillaraTokens.background
                          : PillaraTokens.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFamilyFallback: [QuestionEmojiFont.family],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(
                child: Icon(
                  PillaraIcons.checkCircle,
                  size: 20,
                  color: selected ? PillaraTokens.pink : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
