import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

import '../../../app/theme/pillara_theme.dart';

/// Menú lateral de Inicio: accesos directos a perfil, estadísticas, ajustes,
/// idioma, información, premium y cierre de sesión.
class HomeDrawer extends StatelessWidget {
  const HomeDrawer({
    required this.onProfile,
    required this.onStatistics,
    required this.onSettings,
    required this.onLanguage,
    required this.onAbout,
    required this.onPremium,
    required this.onLogout,
    super.key,
  });

  final VoidCallback onProfile;
  final VoidCallback onStatistics;
  final VoidCallback onSettings;
  final VoidCallback onLanguage;
  final VoidCallback onAbout;
  final VoidCallback onPremium;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => Drawer(
    backgroundColor: PillaraTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
    ),
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            child: Row(
              children: [
                const ExcludeSemantics(
                  child: Icon(
                    PillaraIcons.heart,
                    size: 26,
                    color: Color(0xffffc4d5),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    const TextSpan(
                      text: 'Si te pillara',
                      children: [
                        TextSpan(
                          text: '.',
                          style: TextStyle(color: PillaraTokens.pink),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontFamily: 'Playfair Display',
                      fontSize: 23,
                      color: PillaraTokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: PillaraTokens.border),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              children: [
                _MenuRow(
                  icon: PillaraIcons.user,
                  label: 'Perfil',
                  onTap: onProfile,
                ),
                _MenuRow(
                  icon: PillaraIcons.chartBar,
                  label: 'Estadísticas',
                  onTap: onStatistics,
                ),
                _MenuRow(
                  icon: PillaraIcons.gear,
                  label: 'Ajustes',
                  onTap: onSettings,
                ),
                _MenuRow(
                  icon: PillaraIcons.translate,
                  label: 'Idioma',
                  trailing: 'Español',
                  onTap: onLanguage,
                ),
                _MenuRow(
                  icon: PillaraIcons.info,
                  label: 'Acerca de',
                  onTap: onAbout,
                ),
                _MenuRow(
                  icon: PillaraIcons.sparkle,
                  label: 'Premium',
                  subtitle: 'Quita los anuncios',
                  trailing: 'Próximamente',
                  onTap: onPremium,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: PillaraTokens.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: _MenuRow(
              icon: PillaraIcons.arrowLeft,
              label: 'Cerrar sesión',
              onTap: onLogout,
            ),
          ),
        ],
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 22, color: PillaraTokens.pink),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: type.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle case final String value)
                      Text(
                        value,
                        style: type.bodySmall?.copyWith(
                          color: PillaraTokens.muted.withValues(alpha: .7),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing case final String value)
                Text(
                  value,
                  style: const TextStyle(
                    color: PillaraTokens.muted,
                    fontSize: 12,
                  ),
                )
              else
                Icon(
                  PillaraIcons.caretRight,
                  size: 16,
                  color: PillaraTokens.muted.withValues(alpha: .6),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
