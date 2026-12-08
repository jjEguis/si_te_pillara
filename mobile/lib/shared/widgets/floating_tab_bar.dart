import 'package:material_ui/material_ui.dart';

import '../../app/theme/pillara_theme.dart';
import 'design_widgets.dart';

enum PillaraTab {
  home('Inicio', Icons.home_outlined),
  statistics('Estadísticas', Icons.bar_chart_outlined),
  categories('Categorías', Icons.grid_view_outlined),
  couple('Pareja', Icons.person_outline_rounded);

  const PillaraTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({
    required this.active,
    required this.onSelect,
    super.key,
  });

  final PillaraTab active;
  final ValueChanged<PillaraTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final radius = PillaraTokens.of(context).navigationRadius;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: GlassCard(
          radius: radius,
          blur: true,
          elevated: true,
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                children: [
                  for (final tab in PillaraTab.values)
                    Expanded(
                      child: _TabButton(
                        tab: tab,
                        selected: tab == active,
                        onTap: () => onSelect(tab),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatefulWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final PillaraTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TabButton> createState() => _TabButtonState();
}

class _TabButtonState extends State<_TabButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: PillaraTokens.navigationMotion,
  );

  bool _focused = false;

  @override
  void didUpdateWidget(covariant _TabButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected && !widget.selected) _glow.reset();
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final color = selected ? const Color(0xffffb7d0) : const Color(0xffccbac8);
    return Semantics(
      button: true,
      selected: selected,
      explicitChildNodes: true,
      child: InkWell(
        onTap: () {
          if (!reduceMotion) _glow.reverse(from: 1);
          widget.onTap();
        },
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: const Color(0x14ff92ba),
        focusColor: Colors.transparent,
        onFocusChange: (focused) => setState(() => _focused = focused),
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: _focused
                ? Border.all(color: PillaraTokens.pink, width: 2)
                : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _glow,
                    builder: (context, _) {
                      final pulse = reduceMotion
                          ? 0.0
                          : const Interval(
                              0,
                              0.82,
                              curve: Curves.easeInOutCubic,
                            ).transform(_glow.value);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: selected
                              ? Border.all(color: PillaraTokens.border)
                              : null,
                          gradient: selected || pulse > 0
                              ? LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color.lerp(
                                      const Color(0xff754253),
                                      const Color(0xffd15f93),
                                      pulse,
                                    )!,
                                    const Color(0x30754253),
                                  ],
                                )
                              : null,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 1,
                          ),
                          child: Icon(
                            widget.tab.icon,
                            size: 24,
                            color: Color.lerp(
                              color,
                              const Color(0xffffd8e8),
                              pulse,
                            ),
                            shadows: selected || pulse > 0
                                ? [
                                    Shadow(
                                      color: const Color(0xffff92ba),
                                      blurRadius: 12 + 12 * pulse,
                                    ),
                                    if (pulse > 0)
                                      Shadow(
                                        color: PillaraTokens.pink.withValues(
                                          alpha: pulse,
                                        ),
                                        blurRadius: 5,
                                      ),
                                  ]
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                  Text(
                    widget.tab.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 10,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
