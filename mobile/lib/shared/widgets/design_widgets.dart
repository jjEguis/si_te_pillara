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
        center: Alignment(-1.08, 0.4),
        radius: 1.38,
        colors: [Color(0xff2a1822), PillaraTokens.background],
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(1.03, 0.96),
          radius: .82,
          colors: [Color(0x70582c49), Color(0x00582c49)],
        ),
      ),
      child: child,
    ),
  );
}

class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    required this.radius,
    this.blur = false,
    this.gradient,
    super.key,
  });

  final Widget child;
  final double radius;
  final bool blur;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: PillaraTokens.border),
        gradient:
            gradient ??
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xb5352432), Color(0xc2211822)],
            ),
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: shape,
      child: blur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: surface,
            )
          : surface,
    );
  }
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key});

  @override
  Widget build(BuildContext context) => Text.rich(
    const TextSpan(
      text: 'si te pillara',
      children: [
        TextSpan(
          text: '.',
          style: TextStyle(color: PillaraTokens.pink),
        ),
      ],
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context).textTheme.displaySmall!.copyWith(
      fontSize: 44,
      letterSpacing: -1.7,
      shadows: const [Shadow(color: Color(0x99592252), blurRadius: 18)],
    ),
  );
}

class PillButton extends StatelessWidget {
  const PillButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.leadingLabel,
    this.primary = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? leadingLabel;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
      PillaraTokens.of(context).controlRadius,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: primary && onPressed != null ? PillaraTokens.action : null,
        color: primary && onPressed != null ? null : const Color(0x7731242e),
        border: Border.all(
          color: primary && onPressed != null
              ? const Color(0x80ffc0d2)
              : const Color(0xff68505e),
        ),
        boxShadow: primary && onPressed != null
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
        style: TextButton.styleFrom(
          foregroundColor: primary
              ? const Color(0xff22101a)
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
            if (!primary && icon != null) ...[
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
            if (primary && icon != null) ...[
              const SizedBox(width: 12),
              Icon(icon, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
