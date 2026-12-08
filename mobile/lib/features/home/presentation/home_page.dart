import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderAbstractViewport, RenderBox;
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
        constraints: const BoxConstraints(maxWidth: 560),
        child: LayoutBuilder(
          builder: (context, viewport) {
            final portraitSpace = (viewport.maxHeight * .40).clamp(
              158.0,
              310.0,
            );
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: viewport.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        Positioned.fill(
                          child: _HeroPhoto(
                            softEdges: viewport.maxWidth >= 500,
                          ),
                        ),
                        const Positioned.fill(child: _HomeAurora()),
                        Padding(
                          padding: EdgeInsets.fromLTRB(inset, 28, inset, 18),
                          child: Column(
                            children: [
                              Semantics(
                                header: true,
                                child: const BrandWordmark(
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 290,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      '¿Cuánto nos conocemos?',
                                      textAlign: TextAlign.center,
                                      style: type.titleMedium!.copyWith(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Responde, adivina y compite con tu pareja.',
                                      textAlign: TextAlign.center,
                                      style: type.bodyMedium!.copyWith(
                                        color: PillaraTokens.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                height: portraitSpace,
                                child: const Align(
                                  alignment: Alignment(0, -.48),
                                  child: ExcludeSemantics(
                                    child: Icon(
                                      Icons.favorite_border_rounded,
                                      size: 40,
                                      color: Color(0xffffc4d5),
                                      shadows: [
                                        Shadow(
                                          color: Color(0xffe17ca9),
                                          blurRadius: 14,
                                        ),
                                        Shadow(
                                          color: Color(0x99ff856e),
                                          blurRadius: 25,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 300,
                                ),
                                child: PillButton(
                                  label: 'Jugar ahora',
                                  icon: Icons.play_arrow_rounded,
                                  primary: true,
                                  reactive: true,
                                  onPressed: onPlay,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(inset, 4, inset, 14),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 224),
                          child: PillButton(
                            label: 'Vincular pareja',
                            icon: Icons.link_rounded,
                            onPressed: onLink,
                          ),
                        ),
                      ),
                    ),
                  ],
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
          Color(0x45000000),
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [0, .26, .47, .74, 1],
      ).createShader(bounds),
      child: Image.asset(
        'assets/images/couple-hero.webp',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -.12),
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
        stops: [0, .19, .81, 1],
      ).createShader(bounds),
      child: photo,
    );
  }
}

class _HomeAurora extends StatefulWidget {
  const _HomeAurora();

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

  bool _isVisible() {
    final position = _scroll;
    if (position == null || !position.hasViewportDimension) return true;

    final painter = context.findRenderObject();
    if (painter is! RenderBox || !painter.hasSize) return true;
    final viewport = RenderAbstractViewport.maybeOf(painter);
    if (viewport == null) return true;

    final top = painter.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return top < position.viewportDimension && top + painter.size.height > 0;
  }

  void _updateAnimation() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (_motionEnabled &&
        _isVisible() &&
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
