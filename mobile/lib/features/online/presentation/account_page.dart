import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/design_widgets.dart';
import '../../game/presentation/game_frame.dart';
import '../data/online.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({
    required this.repository,
    required this.register,
    required this.onBack,
    required this.onSuccess,
    super.key,
  });
  final OnlineRepository repository;
  final bool register;
  final VoidCallback onBack, onSuccess;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.account(
        _email.text.trim(),
        _password.text,
        name: widget.register ? _name.text.trim() : null,
      );
      if (mounted) widget.onSuccess();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is OnlineError
              ? e.message
              : 'No pudimos guardar la sesión en este dispositivo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.register ? 'Crear cuenta' : 'Iniciar sesión';
    return GameFrame(
      title: title,
      onBack: widget.onBack,
      footer: PillButton(
        label: title,
        primary: true,
        onPressed: _busy ? null : _submit,
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.register) ...[
              TextField(
                controller: _name,
                readOnly: _busy,
                decoration: gameField('Nombre visible'),
                autofillHints: const [AutofillHints.nickname],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _email,
              readOnly: _busy,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: gameField('Correo electrónico'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              readOnly: _busy,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              autofillHints: [
                widget.register
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              decoration: gameField('Contraseña').copyWith(
                helperText: widget.register
                    ? 'Usa al menos 12 caracteres.'
                    : null,
              ),
            ),
            if (_error case final String error) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Conectando',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
