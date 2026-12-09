import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../game/presentation/game_frame.dart';

/// Keep in sync with the version in pubspec.yaml.
const appVersion = '0.1.0';

class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.onBack, required this.onCouple, super.key});

  final VoidCallback onBack;
  final VoidCallback onCouple;

  @override
  Widget build(BuildContext context) => GameFrame(
    title: 'Ajustes',
    adaptiveHeader: true,
    onBack: onBack,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingsRow(
          icon: Icons.people_outline_rounded,
          label: 'Cuenta y pareja',
          onTap: onCouple,
          trailing: const _Chevron(),
        ),
        const SizedBox(height: 10),
        const _SettingsRow(
          icon: Icons.notifications_none_rounded,
          label: 'Notificaciones',
          upcoming: true,
        ),
        const SizedBox(height: 10),
        const _SettingsRow(
          icon: Icons.volume_up_outlined,
          label: 'Sonidos',
          upcoming: true,
        ),
        const SizedBox(height: 10),
        const _SettingsRow(
          icon: Icons.vibration_rounded,
          label: 'Vibración',
          upcoming: true,
        ),
        const SizedBox(height: 10),
        _SettingsRow(
          icon: Icons.dark_mode_outlined,
          label: 'Tema',
          onTap: () => _showOptions(
            context,
            title: 'Tema',
            options: const [
              _Option('Oscuro', Icons.dark_mode_outlined, selected: true),
              _Option('Sistema', Icons.brightness_auto_outlined),
              _Option('Claro', Icons.light_mode_outlined),
            ],
          ),
          trailing: const _Value('Oscuro'),
        ),
        const SizedBox(height: 10),
        _SettingsRow(
          icon: Icons.language_rounded,
          label: 'Idioma',
          onTap: () => _showOptions(
            context,
            title: 'Idioma',
            options: const [
              _Option('Español', Icons.check_rounded, selected: true),
              _Option('Inglés', Icons.translate_rounded),
              _Option('Portugués', Icons.translate_rounded),
            ],
          ),
          trailing: const _Value('Español'),
        ),
        const SizedBox(height: 10),
        _SettingsRow(
          icon: Icons.favorite_border_rounded,
          label: 'Privacidad',
          onTap: () => _showPrivacy(context),
          trailing: const _Chevron(),
        ),
        const SizedBox(height: 10),
        _SettingsRow(
          icon: Icons.info_outline_rounded,
          label: 'Acerca de',
          onTap: () => _showAbout(context),
          trailing: const _Chevron(),
        ),
        const SizedBox(height: 24),
        Text(
          'Si te pillara · $appVersion',
          textAlign: TextAlign.center,
          style: const TextStyle(color: PillaraTokens.muted, fontSize: 12),
        ),
      ],
    ),
  );

  void _showOptions(
    BuildContext context, {
    required String title,
    required List<_Option> options,
  }) {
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
                title,
                textAlign: TextAlign.center,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final option in options)
                ListTile(
                  enabled: option.selected,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: Icon(
                    option.icon,
                    color: option.selected
                        ? PillaraTokens.pink
                        : PillaraTokens.muted,
                  ),
                  title: Text(option.label),
                  subtitle: option.selected ? null : const Text('Próximamente'),
                  trailing: option.selected
                      ? const Icon(
                          Icons.check_rounded,
                          color: PillaraTokens.pink,
                        )
                      : null,
                  onTap: option.selected ? () => Navigator.pop(sheet) : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: PillaraTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Privacidad',
                textAlign: TextAlign.center,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                'Guardamos tu historial de partidas en este dispositivo. '
                'Si tienes cuenta, tu perfil, tu avatar y tu vínculo con tu '
                'pareja se guardan en el servidor, y la foto solo se comparte '
                'con tu pareja activa. No vendemos tus datos ni los usamos '
                'para publicidad.',
                textAlign: TextAlign.center,
                style: Theme.of(sheet).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.pop(sheet);
                  onCouple();
                },
                child: const Text('Gestionar cuenta y pareja'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAbout(BuildContext context) {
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
}

class _Option {
  const _Option(this.label, this.icon, {this.selected = false});

  final String label;
  final IconData icon;
  final bool selected;
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    this.upcoming = false,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool upcoming;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x2e2a2030),
                border: Border.all(color: PillaraTokens.border),
              ),
              child: Icon(icon, size: 19, color: PillaraTokens.muted),
            ),
          ),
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
                if (upcoming)
                  Text(
                    'Próximamente',
                    style: type.bodySmall?.copyWith(
                      color: PillaraTokens.muted.withValues(alpha: .6),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing case final Widget value) value,
        ],
      ),
    );
    return GlassCard(
      radius: 20,
      child: onTap == null
          ? content
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onTap,
                child: content,
              ),
            ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Icon(
    Icons.chevron_right_rounded,
    color: PillaraTokens.muted.withValues(alpha: .6),
  );
}

class _Value extends StatelessWidget {
  const _Value(this.value);

  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(value, style: const TextStyle(color: PillaraTokens.muted)),
      const _Chevron(),
    ],
  );
}
