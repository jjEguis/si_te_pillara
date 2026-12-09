import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import 'game_frame.dart';

class QuestionEmojiFont {
  QuestionEmojiFont(this._load);

  static const family = 'Pillara Emoji';
  static final shared = QuestionEmojiFont(() {
    final loader = FontLoader(family)
      ..addFont(rootBundle.load('assets/fonts/PillaraEmoji.ttf'));
    return loader.load();
  });

  final Future<void> Function() _load;
  Future<bool>? _preparing;
  bool _ready = false;

  bool get ready => _ready;

  Future<bool> prepare() {
    if (_ready) return Future.value(true);
    return _preparing ??= _prepare();
  }

  Future<bool> _prepare() async {
    try {
      await Future<void>.sync(_load);
      _ready = true;
      return true;
    } catch (_) {
      return false;
    } finally {
      _preparing = null;
    }
  }
}

class GamePreparation extends StatefulWidget {
  const GamePreparation({
    required this.onBack,
    required this.child,
    this.font,
    super.key,
  });

  final VoidCallback onBack;
  final Widget child;
  final QuestionEmojiFont? font;

  @override
  State<GamePreparation> createState() => _GamePreparationState();
}

class _GamePreparationState extends State<GamePreparation> {
  QuestionEmojiFont get _font => widget.font ?? QuestionEmojiFont.shared;

  late Future<bool>? _preparation = _font.ready ? null : _font.prepare();

  @override
  Widget build(BuildContext context) {
    final preparation = _preparation;
    if (preparation == null) return widget.child;

    return FutureBuilder<bool>(
      future: preparation,
      builder: (context, snapshot) {
        final finished = snapshot.connectionState == ConnectionState.done;
        if (finished && snapshot.data == true) return widget.child;
        return GameFrame(
          title: 'Preparando la partida…',
          onBack: widget.onBack,
          child: Padding(
            padding: const EdgeInsets.only(top: 32),
            child: finished
                ? Column(
                    children: [
                      const Text(
                        'No pudimos preparar las opciones.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _preparation = _font.prepare();
                          });
                        },
                        child: const Text('Reintentar'),
                      ),
                    ],
                  )
                : const Center(
                    child: CircularProgressIndicator(
                      color: PillaraTokens.pink,
                      semanticsLabel: 'Cargando opciones',
                    ),
                  ),
          ),
        );
      },
    );
  }
}
