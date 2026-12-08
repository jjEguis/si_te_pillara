import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../domain/catalog.dart';

class CategoryCard extends StatefulWidget {
  const CategoryCard({required this.category, required this.onTap, super.key});

  final GameCategory category;
  final VoidCallback onTap;

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard>
    with SingleTickerProviderStateMixin {
  late final _selection = AnimationController(
    vsync: this,
    duration: PillaraTokens.cardMotion,
  );

  bool _focused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && _selection.isAnimating) {
      _selection.stop(canceled: false);
      _selection.value = 0;
    }
  }

  Future<void> _activate() async {
    if (_selection.isAnimating) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      try {
        await _selection.forward(from: 0).orCancel;
      } on TickerCanceled {
        return;
      }
    }
    if (mounted) widget.onTap();
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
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
        painter: _CardGlow(low, high, radius, _selection, _focused),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _activate,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            focusColor: Colors.transparent,
            onFocusChange: (focused) => setState(() => _focused = focused),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: _selection,
                      builder: (context, child) {
                        final lift = _selectionPulse(_selection.value);
                        return Transform.translate(
                          offset: Offset(0, -5 * lift),
                          child: Transform.scale(
                            scale: 1 + .15 * lift,
                            child: child,
                          ),
                        );
                      },
                      child: Icon(icon, color: light, size: 31),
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

double _selectionPulse(double progress) =>
    Curves.easeOutCubic.transform(1 - (2 * progress - 1).abs());

class _CardGlow extends CustomPainter {
  _CardGlow(this.base, this.glow, this.radius, this.selection, this.focused)
    : super(repaint: selection);

  final Color base;
  final Color glow;
  final BorderRadius radius;
  final Animation<double> selection;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final shape = radius.toRRect(bounds.deflate(.5));
    final pulse = _selectionPulse(selection.value);
    final lift = size.height * .34 * pulse;
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(
              base,
              PillaraTokens.elevated,
              .44,
            )!.withValues(alpha: .85),
            base.withValues(alpha: .83),
            PillaraTokens.elevated.withValues(alpha: .77),
          ],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(.80, -1.18 - .38 * pulse),
          radius: 1.03,
          colors: [
            Color.lerp(glow, PillaraTokens.peach, .20)!.withAlpha(190),
            glow.withAlpha(71),
            glow.withAlpha(0),
          ],
          stops: const [0, .39, 1],
        ).createShader(bounds),
    );
    final crest = Path()
      ..moveTo(size.width * .72, -lift)
      ..cubicTo(
        size.width * .7,
        size.height * .54 - lift,
        size.width * .91,
        size.height * .34 - lift,
        size.width * .87,
        size.height - lift,
      );
    final sweep = Path.from(crest)
      ..lineTo(size.width * .87, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, -lift)
      ..close();
    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawPath(
      sweep,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            glow.withAlpha(0),
            glow.withAlpha((27 + 75 * pulse).round()),
          ],
        ).createShader(bounds),
    );
    if (pulse > 0) {
      canvas.drawPath(
        crest,
        Paint()
          ..color = Color.lerp(
            glow,
            Colors.white,
            .35,
          )!.withValues(alpha: .66 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.restore();
    canvas.drawRRect(
      radius.toRRect(bounds.deflate(focused ? 1 : .5)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            focused
                ? PillaraTokens.ink
                : Color.lerp(
                    PillaraTokens.glassEdge,
                    PillaraTokens.pink,
                    pulse,
                  )!,
            focused ? PillaraTokens.pink : PillaraTokens.border,
          ],
        ).createShader(bounds)
        ..strokeWidth = focused ? 2 : 1
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _CardGlow oldDelegate) =>
      oldDelegate.base != base ||
      oldDelegate.glow != glow ||
      oldDelegate.radius != radius ||
      oldDelegate.selection != selection ||
      oldDelegate.focused != focused;
}
