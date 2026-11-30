import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../domain/catalog.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({required this.category, required this.onTap, super.key});

  final GameCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, low, high, light) = switch (category.id) {
      CategoryId.history => (
        Icons.favorite_border_rounded,
        const Color(0xff3c1e2d),
        const Color(0xffad567a),
        const Color(0xffffc8dd),
      ),
      CategoryId.knowledge => (
        Icons.psychology_outlined,
        const Color(0xff3b264a),
        const Color(0xff8e559b),
        const Color(0xffefd2ff),
      ),
      CategoryId.trick => (
        Icons.local_fire_department_outlined,
        const Color(0xff3d242a),
        const Color(0xffab5267),
        const Color(0xffffba96),
      ),
      CategoryId.future => (
        Icons.nightlight_outlined,
        const Color(0xff34233e),
        const Color(0xff8f5390),
        const Color(0xfff0cbf9),
      ),
      CategoryId.unfiltered => (
        Icons.visibility_outlined,
        const Color(0xff42232e),
        const Color(0xffa95f6a),
        const Color(0xffffd3dc),
      ),
      CategoryId.connection => (
        Icons.auto_awesome_outlined,
        const Color(0xff302439),
        const Color(0xff775583),
        const Color(0xffead1ff),
      ),
    };
    final radius = BorderRadius.circular(PillaraTokens.of(context).cardRadius);
    final theme = Theme.of(context).textTheme;

    return ClipRRect(
      borderRadius: radius,
      child: CustomPaint(
        painter: _CardGlow(low, high, radius),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 90),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      color: light,
                      size: 31,
                      shadows: [
                        Shadow(color: light.withAlpha(100), blurRadius: 13),
                      ],
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category.title, style: theme.titleMedium),
                          const SizedBox(height: 3),
                          Text(
                            category.description,
                            style: theme.bodyMedium!.copyWith(
                              color: const Color(0xffebdce8),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 24,
                      color: Color(0xfff9dce9),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardGlow extends CustomPainter {
  const _CardGlow(this.base, this.glow, this.radius);
  final Color base;
  final Color glow;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final shape = radius.toRRect(bounds.deflate(.5));
    canvas.drawRRect(shape, Paint()..color = base);
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.91, -1.32),
          radius: 1.20,
          colors: [glow, glow.withAlpha(58), glow.withAlpha(0)],
          stops: const [0, .52, 1],
        ).createShader(bounds),
    );
    final sweep = Path()
      ..moveTo(size.width * .72, 0)
      ..cubicTo(
        size.width * .7,
        size.height * .54,
        size.width * .91,
        size.height * .34,
        size.width * .87,
        size.height,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawPath(
      sweep,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [glow.withAlpha(0), glow.withAlpha(35)],
        ).createShader(bounds),
    );
    canvas.restore();
    canvas.drawRRect(
      shape,
      Paint()
        ..color = PillaraTokens.border
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _CardGlow oldDelegate) =>
      oldDelegate.base != base ||
      oldDelegate.glow != glow ||
      oldDelegate.radius != radius;
}
