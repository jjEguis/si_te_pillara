import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/pillara_theme.dart';

class AmbientBackground extends StatelessWidget {
  const AmbientBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: PillaraTokens.background,
      gradient: RadialGradient(
        center: Alignment(-.92, -.86),
        radius: 1.55,
        colors: [
          Color(0xff54263f),
          Color(0xff2c1626),
          PillaraTokens.background,
        ],
        stops: [0, .46, 1],
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(1.03, .96),
          radius: .92,
          colors: [Color(0x9a74356f), Color(0x0074356f)],
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(.1, .2),
            radius: .9,
            colors: [Color(0x554d1f3d), Color(0x004d1f3d)],
          ),
        ),
        child: child,
      ),
    ),
  );
}

class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    required this.radius,
    this.blur = false,
    this.elevated = false,
    this.gradient,
    super.key,
  });

  final Widget child;
  final double radius;
  final bool blur;
  final bool elevated;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final sigma = elevated ? 18.0 : 12.0;
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(
          color: elevated ? PillaraTokens.glassEdge : PillaraTokens.border,
        ),
        gradient:
            gradient ??
            (elevated
                ? PillaraTokens.glassElevated
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xb5352432), Color(0xc2211822)],
                  )),
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: shape,
      child: blur && !MediaQuery.disableAnimationsOf(context)
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: surface,
            )
          : surface,
    );
  }
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({this.textAlign, super.key});

  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text.rich(
    const TextSpan(
      text: 'Si te pillara',
      children: [
        TextSpan(
          text: '.',
          style: TextStyle(color: PillaraTokens.pink),
        ),
      ],
    ),
    textAlign: textAlign,
    style: Theme.of(context).textTheme.displaySmall!.copyWith(
      fontSize: 40,
      letterSpacing: -1.4,
      shadows: const [Shadow(color: Color(0x99592252), blurRadius: 18)],
    ),
  );
}

class PillButton extends StatefulWidget {
  const PillButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.leadingLabel,
    this.primary = false,
    this.reactive = false,
    this.glass = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? leadingLabel;
  final bool primary;
  final bool reactive;
  final bool glass;

  @override
  State<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<PillButton> {
  WidgetStatesController? _states;

  @override
  void dispose() {
    _states?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PillButton(
      :label,
      :onPressed,
      :icon,
      :leadingLabel,
      :primary,
      :reactive,
      :glass,
    ) = widget;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PillaraTokens.microMotion;
    final states = reactive ? _states ??= WidgetStatesController() : null;
    final radius = BorderRadius.circular(
      PillaraTokens.of(context).controlRadius,
    );
    final glassPrimary = primary && glass && onPressed != null;
    final button = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: primary && onPressed != null
            ? (glassPrimary
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0x8ae9a9c7),
                        Color(0x664a2438),
                        Color(0x7ae9a9c7),
                      ],
                    )
                  : (reactive
                        ? PillaraTokens.heroAction
                        : PillaraTokens.action))
            : null,
        color: primary && onPressed != null ? null : const Color(0x7731242e),
        border: Border.all(
          color: glassPrimary
              ? const Color(0xccf3bcd4)
              : primary && onPressed != null
              ? const Color(0x80ffc0d2)
              : const Color(0xff68505e),
        ),
        boxShadow: glassPrimary
            ? const [
                BoxShadow(
                  color: Color(0x66e9a9c7),
                  blurRadius: 26,
                  offset: Offset(0, 4),
                ),
              ]
            : primary && onPressed != null
            ? const [
                BoxShadow(
                  color: Color(0x46dc6e9b),
                  blurRadius: 22,
                  offset: Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: TextButton(
        onPressed: onPressed,
        statesController: states,
        style:
            TextButton.styleFrom(
              foregroundColor: primary
                  ? (glass ? const Color(0xffffeef5) : const Color(0xff22101a))
                  : PillaraTokens.ink,
              disabledForegroundColor: PillaraTokens.muted,
              minimumSize: Size(double.infinity, primary ? 58 : 48),
              visualDensity: VisualDensity.standard,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              shape: RoundedRectangleBorder(borderRadius: radius),
              textStyle: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: primary ? FontWeight.w700 : FontWeight.w500,
                fontSize: primary ? 17 : 15,
              ),
            ).copyWith(
              side: reactive
                  ? WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.focused)) {
                        return const BorderSide(
                          color: PillaraTokens.background,
                          width: 2,
                        );
                      }
                      return BorderSide.none;
                    })
                  : null,
              animationDuration: reactive ? motion : null,
            ),
        child: Row(
          mainAxisAlignment: leadingLabel == null
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            if (leadingLabel case final String label) ...[
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary
                        ? const Color(0x2522101a)
                        : PillaraTokens.elevated,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(label),
                  ),
                ),
              ),
              const SizedBox(width: 14),
            ],
            if ((!primary || reactive || glass) && icon != null) ...[
              Icon(icon, size: 21),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: leadingLabel == null
                    ? TextAlign.center
                    : TextAlign.start,
              ),
            ),
            if (primary && !reactive && icon != null) ...[
              const SizedBox(width: 12),
              Icon(icon, size: 20),
            ],
          ],
        ),
      ),
    );
    if (states == null || motion == Duration.zero) return button;

    return ValueListenableBuilder(
      valueListenable: states,
      child: button,
      builder: (context, value, child) => AnimatedScale(
        scale: value.contains(WidgetState.pressed) ? .97 : 1,
        duration: motion,
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
  }
}
