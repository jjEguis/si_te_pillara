import 'package:material_ui/material_ui.dart';

import '../../app/theme/pillara_theme.dart';

class SlidingSegments<T> extends StatelessWidget {
  const SlidingSegments({
    required this.options,
    required this.selected,
    required this.onSelect,
    this.gradient,
    super.key,
  });

  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T>? onSelect;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();

    final selectedIndex = options.indexWhere(
      (option) => option.value == selected,
    );
    final radius = BorderRadius.circular(28);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PillaraTokens.segmentMotion;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: PillaraTokens.surface,
        borderRadius: radius,
        border: Border.all(color: PillaraTokens.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Stack(
          children: [
            if (selectedIndex >= 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedAlign(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    alignment: AlignmentDirectional(
                      options.length == 1
                          ? 0
                          : 2 * selectedIndex / (options.length - 1) - 1,
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / options.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: gradient == null ? PillaraTokens.pink : null,
                          gradient: gradient,
                          borderRadius: radius,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                for (final option in options)
                  Expanded(
                    child: Semantics(
                      selected: option.value == selected,
                      child: TextButton(
                        onPressed: onSelect == null
                            ? null
                            : () => onSelect!(option.value),
                        style:
                            TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              visualDensity: VisualDensity.standard,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              shape: const StadiumBorder(),
                              foregroundColor: option.value == selected
                                  ? PillaraTokens.background
                                  : PillaraTokens.ink,
                              disabledForegroundColor: option.value == selected
                                  ? PillaraTokens.background
                                  : PillaraTokens.muted,
                              animationDuration: duration,
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ).copyWith(
                              side: WidgetStateProperty.resolveWith((states) {
                                if (!states.contains(WidgetState.focused)) {
                                  return BorderSide.none;
                                }
                                return BorderSide(
                                  color: option.value == selected
                                      ? PillaraTokens.background
                                      : PillaraTokens.pink,
                                  width: 2,
                                );
                              }),
                            ),
                        child: Text(option.label, textAlign: TextAlign.center),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
