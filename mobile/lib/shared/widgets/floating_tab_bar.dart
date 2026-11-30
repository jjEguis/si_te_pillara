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
    return GlassCard(
      radius: radius,
      blur: true,
      child: Material(
        type: MaterialType.transparency,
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
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final PillaraTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xffffb7d0) : const Color(0xffccbac8);
    return Semantics(
      button: true,
      selected: selected,
      explicitChildNodes: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const RadialGradient(
                            colors: [Color(0xff754253), Color(0x00754253)],
                          )
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 1,
                    ),
                    child: Icon(
                      tab.icon,
                      size: 24,
                      color: color,
                      shadows: selected
                          ? const [
                              Shadow(color: Color(0xffff92ba), blurRadius: 12),
                            ]
                          : null,
                    ),
                  ),
                ),
                Text(
                  tab.label,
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
    );
  }
}
