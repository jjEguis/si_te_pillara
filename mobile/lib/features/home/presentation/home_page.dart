import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderAbstractViewport, RenderBox;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/app_info.dart';
import '../../../shared/widgets/design_widgets.dart';
import 'home_drawer.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    required this.onPlay,
    required this.onProfile,
    required this.onStatistics,
    required this.onSettings,
    required this.onLogout,
    super.key,
  });

  final VoidCallback onPlay;
  final VoidCallback onProfile;
  final VoidCallback onStatistics;
  final VoidCallback onSettings;
  final Future<void> Function() onLogout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scaffold = GlobalKey<ScaffoldState>();

  void _closeDrawer() => _scaffold.currentState?.closeDrawer();

  void _openProfile() {
    _closeDrawer();
    widget.onProfile();
  }

  void _openStatistics() {
    _closeDrawer();
    widget.onStatistics();
  }

  void _openSettings() {
    _closeDrawer();
    widget.onSettings();
  }

  void _openLanguage() {
    _closeDrawer();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: PillaraTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Idioma',
                textAlign: TextAlign.center,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: const Icon(
                  PillaraIcons.translate,
                  color: PillaraTokens.pink,
                ),
                title: const Text('Español'),
                trailing: const Icon(
                  PillaraIcons.check,
                  color: PillaraTokens.pink,
                ),
                onTap: () => Navigator.pop(sheet),
              ),
              for (final language in ['Inglés', 'Portugués'])
                ListTile(
                  enabled: false,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: const Icon(
                    PillaraIcons.translate,
                    color: PillaraTokens.muted,
                  ),
                  title: Text(language),
                  subtitle: const Text('Próximamente'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAbout() {
    _closeDrawer();
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: PillaraTokens.surface,
        title: const Text('Si te pillara'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Versión $appVersion'),
            SizedBox(height: 8),
            Text('Un juego para parejas que quieren conocerse mejor.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => showLicensePage(
              context: dialog,
              applicationName: 'Si te pillara',
              applicationVersion: appVersion,
            ),
            child: const Text('Licencias'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _openPremium() {
    _closeDrawer();
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: PillaraTokens.surface,
        title: const Text('Premium'),
        content: const Text(
          'Muy pronto vas a poder quitar los anuncios con Premium.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    _closeDrawer();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: PillaraTokens.surface,
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Podrás volver a entrar cuando quieras.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final inset = PillaraTokens.of(context).pageInset;
    final type = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    final menu = Builder(
      builder: (context) => IconButton(
        onPressed: () => Scaffold.of(context).openDrawer(),
        tooltip: 'Menú',
        style: IconButton.styleFrom(minimumSize: const Size.square(48)),
        icon: const _MenuGlyph(),
      ),
    );
    return Scaffold(
      key: _scaffold,
      drawer: HomeDrawer(
        onProfile: _openProfile,
        onStatistics: _openStatistics,
        onSettings: _openSettings,
        onLanguage: _openLanguage,
        onAbout: _openAbout,
        onPremium: _openPremium,
        onLogout: _logout,
      ),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: AmbientBackground(
          child: SafeArea(
            minimum: const EdgeInsets.only(top: 24, bottom: 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: LayoutBuilder(
                  builder: (context, viewport) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: viewport.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: _HeroPhoto(
                                softEdges: viewport.maxWidth >= 500,
                              ),
                            ),
                            const Positioned.fill(child: _HomeAurora()),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                inset,
                                20,
                                inset,
                                14,
                              ),
                              child: Column(
                                children: [
                                  // Con texto al 200 % la marca ocupa varias líneas;
                                  // reservar ancho para el botón de menú desbordaría.
                                  Semantics(
                                    header: true,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Padding(
                                          padding: largeText
                                              ? EdgeInsets.zero
                                              : const EdgeInsets.symmetric(
                                                  horizontal: 48,
                                                ),
                                          child: const _BrandLockup(),
                                        ),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: menu,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 300,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          '¿Cuánto nos conocemos?',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontFamily: 'Playfair Display',
                                            fontSize: 26,
                                            fontWeight: FontWeight.w500,
                                            height: 1.12,
                                            letterSpacing: -.5,
                                            color: PillaraTokens.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Responde, adivina y compite con tu pareja.',
                                          textAlign: TextAlign.center,
                                          style: type.bodyMedium!.copyWith(
                                            color: PillaraTokens.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Solo para mayores de 18 años',
                                          textAlign: TextAlign.center,
                                          style: type.bodySmall?.copyWith(
                                            color: PillaraTokens.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 340,
                                    ),
                                    child: PillButton(
                                      label: 'Jugar ahora',
                                      icon: PillaraIcons.play,
                                      primary: true,
                                      glass: true,
                                      reactive: true,
                                      onPressed: widget.onPlay,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 224,
                                    ),
                                    child: PillButton(
                                      label: 'Vincular pareja',
                                      icon: PillaraIcons.link,
                                      onPressed: widget.onProfile,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      ExcludeSemantics(
        child: Icon(
          PillaraIcons.heart,
          size: 42,
          color: const Color(0xffffc4d5),
          shadows: const [
            Shadow(color: Color(0xffe17ca9), blurRadius: 14),
            Shadow(color: Color(0x99ff856e), blurRadius: 24),
          ],
        ),
      ),
      const SizedBox(width: 10),
      const Flexible(child: BrandWordmark(textAlign: TextAlign.center)),
    ],
  );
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
        stops: [0, .22, .40, .80, 1],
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
          Color(0x998a4e9b),
          Color(0x3d865596),
          Colors.transparent,
        ],
      ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    paint.shader = RadialGradient(
      center: Alignment(.35 - .06 * drift, .3 - .05 * drift),
      radius: .28,
      colors: const [Color(0x8fa74a6a), Color(0x409e4a78), Colors.transparent],
    ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AuroraLight oldDelegate) =>
      oldDelegate.cycle != cycle;
}

/// Tres líneas dibujadas: no hay glifo de menú en la fuente Phosphor vendorizada.
class _MenuGlyph extends StatelessWidget {
  const _MenuGlyph();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var index = 0; index < 3; index++)
        Container(
          width: 20,
          height: 2,
          margin: EdgeInsets.only(top: index == 0 ? 0 : 4),
          decoration: BoxDecoration(
            color: PillaraTokens.muted,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
    ],
  );
}
