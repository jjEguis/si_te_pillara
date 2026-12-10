import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';

class GameFrame extends StatelessWidget {
  const GameFrame({
    required this.title,
    required this.onBack,
    required this.child,
    this.subtitle,
    this.adaptiveHeader = false,
    this.progress,
    this.steps,
    this.progressGroup,
    this.footer,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool adaptiveHeader;
  final VoidCallback onBack;
  final Widget child;
  final double? progress;
  final int? steps;
  final Object? progressGroup;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AmbientBackground(
        child: SafeArea(
          minimum: const EdgeInsets.only(top: 24, bottom: 14),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: PillaraTokens.of(context).pageInset,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: onBack,
                            tooltip: 'Volver',
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(48),
                              visualDensity: VisualDensity.standard,
                            ),
                            icon: const Icon(PillaraIcons.arrowLeft),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: 48,
                            end:
                                adaptiveHeader &&
                                    MediaQuery.textScalerOf(context).scale(27) >
                                        40
                                ? 0
                                : 48,
                          ),
                          child: Semantics(
                            header: true,
                            child: Column(
                              children: [
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall
                                      ?.copyWith(
                                        fontSize: 27,
                                        letterSpacing: -.8,
                                      ),
                                ),
                                if (subtitle case final String value)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      value,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: PillaraTokens.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (progress case final double value)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: _GameProgress(
                          key: ValueKey(progressGroup),
                          value: value.clamp(0, 1),
                          steps: (steps ?? 1).clamp(1, 15),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: child,
                      ),
                    ),
                    if (footer case final Widget actions)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 6),
                        child: actions,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _GameProgress extends StatelessWidget {
  const _GameProgress({required this.value, required this.steps, super.key});

  final double value;
  final int steps;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Progreso de la partida',
      value: '${(value * 100).round()} %',
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: reduceMotion ? Duration.zero : PillaraTokens.progressMotion,
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => Row(
          children: [
            for (var index = 0; index < steps; index++) ...[
              if (index != 0) const SizedBox(width: 4),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: ColoredBox(
                    color: PillaraTokens.elevated,
                    child: FractionallySizedBox(
                      widthFactor:
                          ((reduceMotion ? value : progress) * steps - index)
                              .clamp(0, 1),
                      alignment: AlignmentDirectional.centerStart,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: PillaraTokens.action,
                        ),
                        child: SizedBox(height: 6),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

InputDecoration gameField(String label, {String? hint, IconData? icon}) {
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Color(0xff68505e)),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    hintStyle: const TextStyle(color: PillaraTokens.muted),
    prefixIcon: icon == null
        ? null
        : Icon(icon, size: 20, color: PillaraTokens.muted),
    filled: true,
    fillColor: PillaraTokens.surface,
    border: outline,
    enabledBorder: outline,
    focusedBorder: outline.copyWith(
      borderSide: const BorderSide(color: PillaraTokens.pink),
    ),
  );
}
