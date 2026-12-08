import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../domain/catalog.dart';

class CategoryCard extends StatefulWidget {
  const CategoryCard({
    required this.category,
    required this.onTap,
    required this.tile,
    super.key,
  });

  final GameCategory category;
  final VoidCallback onTap;
  final bool tile;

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
    final (icon, accent, light) = switch (category.id) {
      CategoryId.history => (
        Icons.favorite_border_rounded,
        const Color(0xffa64d76),
        const Color(0xffffbed8),
      ),
      CategoryId.knowledge => (
        Icons.psychology_outlined,
        const Color(0xff8056ac),
        const Color(0xffe9cbff),
      ),
      CategoryId.trick => (
        Icons.local_fire_department_outlined,
        const Color(0xffa85c44),
        const Color(0xffffc7a6),
      ),
      CategoryId.future => (
        Icons.nightlight_outlined,
        const Color(0xff6257a1),
        const Color(0xffd8d0ff),
      ),
      CategoryId.unfiltered => (
        Icons.visibility_outlined,
        const Color(0xffa04d65),
        const Color(0xffffc5cb),
      ),
      CategoryId.connection => (
        Icons.auto_awesome_outlined,
        const Color(0xff925892),
        const Color(0xfff6d1f5),
      ),
    };
    final radius = BorderRadius.circular(PillaraTokens.of(context).cardRadius);
    final theme = Theme.of(context).textTheme;

    final emblem = AnimatedBuilder(
      animation: _selection,
      builder: (context, child) {
        final lift = _selectionPulse(_selection.value);
        return Transform.translate(
          offset: Offset(0, -5 * lift),
          child: Transform.scale(scale: 1 + .15 * lift, child: child),
        );
      },
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: light.withValues(alpha: .32)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              light.withValues(alpha: .22),
              accent.withValues(alpha: .17),
            ],
          ),
        ),
        child: Icon(icon, color: light, size: 25),
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category.title,
          style: theme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          category.description,
          style: theme.bodyMedium!.copyWith(
            color: PillaraTokens.muted,
            fontSize: 13,
          ),
        ),
      ],
    );
    final chevron = Icon(Icons.chevron_right_rounded, size: 20, color: light);

    return ClipRRect(
      borderRadius: radius,
      child: CustomPaint(
        painter: _CardGlass(accent, light, radius, _selection, _focused),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _activate,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            focusColor: Colors.transparent,
            hoverColor: light.withValues(alpha: .08),
            onFocusChange: (focused) => setState(() => _focused = focused),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.tile ? 136 : 84),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: widget.tile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [emblem, chevron],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: text,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          emblem,
                          const SizedBox(width: 14),
                          Expanded(child: text),
                          const SizedBox(width: 8),
                          chevron,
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

class _CardGlass extends CustomPainter {
  _CardGlass(this.accent, this.light, this.radius, this.selection, this.focused)
    : super(repaint: selection);

  final Color accent;
  final Color light;
  final BorderRadius radius;
  final Animation<double> selection;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final shape = radius.toRRect(bounds.deflate(.5));
    final pulse = _selectionPulse(selection.value);
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, .45, 1],
          colors: [
            Color.lerp(PillaraTokens.elevated, accent, .36)!,
            PillaraTokens.surface.withValues(alpha: .85),
            Color.lerp(PillaraTokens.elevated, accent, .26 + .25 * pulse)!,
          ],
        ).createShader(bounds),
    );

    canvas.drawRRect(
      shape,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.15, -1.26),
          radius: 1.35,
          colors: [
            light.withValues(alpha: .22 + .20 * pulse),
            light.withValues(alpha: .04),
            light.withValues(alpha: 0),
          ],
          stops: const [0, .48, 1],
        ).createShader(bounds),
    );

    canvas.drawRRect(
      radius.toRRect(bounds.deflate(focused ? 1 : .5)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, .48, 1],
          colors: [
            light.withValues(alpha: focused ? .98 : .42 + .38 * pulse),
            light.withValues(alpha: focused ? .92 : .10 + .32 * pulse),
            light.withValues(alpha: focused ? .98 : .38 + .36 * pulse),
          ],
        ).createShader(bounds)
        ..strokeWidth = focused ? 2 : 1
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _CardGlass oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.light != light ||
      oldDelegate.radius != radius ||
      oldDelegate.selection != selection ||
      oldDelegate.focused != focused;
}
