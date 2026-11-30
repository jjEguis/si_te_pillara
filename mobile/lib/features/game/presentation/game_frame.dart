import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';

class GameFrame extends StatelessWidget {
  const GameFrame({
    required this.title,
    required this.onBack,
    required this.child,
    this.progress,
    this.footer,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final Widget child;
  final double? progress;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AmbientBackground(
        child: SafeArea(
          minimum: const EdgeInsets.only(top: 24, bottom: 14),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: PillaraTokens.of(context).pageInset,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: onBack,
                            tooltip: 'Volver',
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 48),
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (progress case final double value)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: LinearProgressIndicator(
                          value: value,
                          borderRadius: BorderRadius.circular(12),
                          minHeight: 10,
                          color: PillaraTokens.pink,
                          backgroundColor: PillaraTokens.elevated,
                          semanticsLabel: 'Progreso de la partida',
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: child,
                      ),
                    ),
                    if (footer case final Widget actions)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 6),
                        child: actions,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

InputDecoration gameField(String label, {String? hint}) => InputDecoration(
  labelText: label,
  hintText: hint,
  hintStyle: const TextStyle(color: PillaraTokens.muted),
  filled: true,
  fillColor: PillaraTokens.surface,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: PillaraTokens.border),
  ),
);
