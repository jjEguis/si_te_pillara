import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({required this.onPlay, required this.onLink, super.key});

  final VoidCallback onPlay;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final inset = PillaraTokens.of(context).pageInset;
    final type = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final heroHeight = (constraints.maxWidth * 1.08).clamp(
              315.0,
              475.0,
            );
            final titleSize = (constraints.maxWidth * .111).clamp(32.0, 48.0);
            final titleTop = (height * .55).clamp(286.0, 440.0);
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height),
                child: IntrinsicHeight(
                  child: Stack(
                    children: [
                      Positioned(
                        top: 62,
                        left: 0,
                        right: 0,
                        height: heroHeight,
                        child: _HeroPhoto(
                          softEdges: constraints.maxWidth > 520,
                        ),
                      ),
                      Positioned(
                        top: 48,
                        left: 0,
                        right: 0,
                        height: heroHeight + 84,
                        child: _HomeAurora(visibleBottom: heroHeight + 132),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(inset, 78, inset, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(right: 48),
                              child: BrandWordmark(),
                            ),
                            SizedBox(height: titleTop - 128),
                            Semantics(
                              header: true,
                              child: Text(
                                '¿Cuánto\nnos conocemos?',
                                style: type.displaySmall!.copyWith(
                                  fontSize: titleSize,
                                ),
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              'Responde, adivina y compite\ncon tu pareja.',
                              style: type.bodyLarge!.copyWith(
                                color: PillaraTokens.muted,
                              ),
                            ),
                            const SizedBox(height: 28),
                            const Spacer(),
                            PillButton(
                              label: 'Jugar ahora',
                              icon: Icons.arrow_forward_rounded,
                              primary: true,
                              reactive: true,
                              onPressed: onPlay,
                            ),
                            const SizedBox(height: 10),
                            PillButton(
                              label: 'Vincular pareja',
                              icon: Icons.link_rounded,
                              onPressed: onLink,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 34,
                        right: inset,
                        child: GlassCard(
                          radius: 24,
                          elevated: true,
                          child: SizedBox.square(
                            dimension: 48,
                            child: IconButton(
                              tooltip: 'Vincular pareja',
                              onPressed: onLink,
                              icon: const Icon(
                                Icons.favorite_border_rounded,
                                size: 23,
                              ),
                              color: PillaraTokens.pink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeroPhoto extends StatelessWidget {
  const _HeroPhoto({required this.softEdges});

  final bool softEdges;

  @override
  Widget build(BuildContext context) {
    final photo = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [.02, .23, .54, .98],
      ).createShader(bounds),
      child: Image.asset(
        'assets/images/couple-hero.webp',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -.24),
        excludeFromSemantics: true,
      ),
    );
    if (!softEdges) return photo;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [0, .18, .82, 1],
      ).createShader(bounds),
      child: photo,
    );
  }
}

class _HomeAurora extends StatefulWidget {
  const _HomeAurora({required this.visibleBottom});

  final double visibleBottom;

  @override
  State<_HomeAurora> createState() => _HomeAuroraState();
}

class _HomeAuroraState extends State<_HomeAurora>
    with SingleTickerProviderStateMixin {
  late final _cycle = AnimationController(
    vsync: this,
    duration: PillaraTokens.auroraCycle,
  );
  late final AppLifecycleListener _lifecycle;
  bool _motionEnabled = false;
  ScrollPosition? _scroll;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _updateAnimation());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (_scroll != position) {
      _scroll?.removeListener(_updateAnimation);
      _scroll = position;
      _scroll?.addListener(_updateAnimation);
    }
    _motionEnabled =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context) &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    _updateAnimation();
  }

  @override
  void didUpdateWidget(covariant _HomeAurora oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visibleBottom != widget.visibleBottom) _updateAnimation();
  }

  void _updateAnimation() {
    final position = _scroll;
    final onScreen =
        position == null ||
        !position.hasPixels ||
        position.pixels < widget.visibleBottom;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (_motionEnabled &&
        onScreen &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed)) {
      if (!_cycle.isAnimating) _cycle.repeat();
    } else {
      _cycle.stop();
    }
  }

  @override
  void dispose() {
    _scroll?.removeListener(_updateAnimation);
    _lifecycle.dispose();
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _AuroraLight(
          MediaQuery.disableAnimationsOf(context)
              ? const AlwaysStoppedAnimation<double>(0)
              : _cycle,
        ),
      ),
    ),
  );
}

class _AuroraLight extends CustomPainter {
  _AuroraLight(this.cycle) : super(repaint: cycle);

  final Animation<double> cycle;

  @override
  void paint(Canvas canvas, Size size) {
    final drift = math.sin(cycle.value * 2 * math.pi);
    canvas.save();
    canvas.scale(size.width, size.height);
    const bounds = Rect.fromLTWH(0, 0, 1, 1);
    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment(-.31 + .07 * drift, -.27 + .07 * drift),
        radius: .29,
        colors: const [
          Color(0x668a4e9b),
          Color(0x24865596),
          Colors.transparent,
        ],
      ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    paint.shader = RadialGradient(
      center: Alignment(.35 - .06 * drift, .3 - .05 * drift),
      radius: .28,
      colors: const [Color(0x62a74a6a), Color(0x279e4a78), Colors.transparent],
    ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AuroraLight oldDelegate) =>
      oldDelegate.cycle != cycle;
}
