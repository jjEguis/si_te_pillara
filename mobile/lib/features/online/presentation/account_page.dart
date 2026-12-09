import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../game/presentation/game_frame.dart';
import '../data/online.dart';
import 'google_button.dart'
    if (dart.library.js_interop) 'google_button_web.dart';

const _googleClient = String.fromEnvironment('GOOGLE_CLIENT_ID');
const _googleIOSClient = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
final _google = GoogleSignIn.instance;
Future<void>? _googleInitialization;

enum _GoogleStatus { unavailable, loading, ready, timedOut, failed }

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
  var _googleStatus = _GoogleStatus.unavailable;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleEvents;
  String? _error;

  bool get _supportsGoogle =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  bool get _hasGoogleClient =>
      _googleClient.isNotEmpty &&
      (kIsWeb ||
          defaultTargetPlatform != TargetPlatform.iOS ||
          _googleIOSClient.isNotEmpty);

  @override
  void initState() {
    super.initState();
    if (_supportsGoogle && _hasGoogleClient) unawaited(_prepareGoogle());
  }

  Future<void> _prepareGoogle() async {
    setState(() => _googleStatus = _GoogleStatus.loading);
    try {
      await (_googleInitialization ??= _google.initialize(
        clientId: kIsWeb
            ? _googleClient
            : defaultTargetPlatform == TargetPlatform.iOS
            ? _googleIOSClient
            : null,
        serverClientId: kIsWeb ? null : _googleClient,
      )).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (kIsWeb) {
        _googleEvents = _google.authenticationEvents.listen((event) {
          if (event case GoogleSignInAuthenticationEventSignIn(:final user)) {
            unawaited(_submit(() => _finishGoogle(user)));
          }
        }, onError: _showError);
      }
      setState(() => _googleStatus = _GoogleStatus.ready);
    } on TimeoutException {
      if (mounted) setState(() => _googleStatus = _GoogleStatus.timedOut);
    } catch (_) {
      if (mounted) setState(() => _googleStatus = _GoogleStatus.failed);
    }
  }

  @override
  void dispose() {
    unawaited(_googleEvents?.cancel());
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    if (!mounted ||
        (error is GoogleSignInException &&
            error.code == GoogleSignInExceptionCode.canceled)) {
      return;
    }
    setState(
      () => _error = switch (error) {
        OnlineError() => error.message,
        GoogleSignInException() =>
          'No pudimos conectar con Google. Inténtalo de nuevo.',
        _ => 'No pudimos guardar la sesión en este dispositivo.',
      },
    );
  }

  Future<void> _finishGoogle(GoogleSignInAccount user) async {
    final token = user.authentication.idToken;
    if (token == null || token.isEmpty) {
      throw const OnlineError(
        'INVALID_GOOGLE_CREDENTIAL',
        'No pudimos verificar tu cuenta de Google. Inténtalo de nuevo.',
      );
    }
    await widget.repository.googleAccount(token);
  }

  Future<void> _submit(Future<void> Function() signIn) async {
    if (!mounted || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await signIn();
      if (mounted) widget.onSuccess();
    } catch (e) {
      _showError(e);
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
        onPressed: _busy
            ? null
            : () => _submit(
                () => widget.repository.account(
                  _email.text.trim(),
                  _password.text,
                  name: widget.register ? _name.text.trim() : null,
                ),
              ),
      ),
      child: GlassCard(
        radius: PillaraTokens.of(context).cardRadius,
        elevated: true,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_supportsGoogle) ...[
                  if (_googleStatus == _GoogleStatus.ready)
                    googleButton(
                      _busy
                          ? null
                          : () => _submit(
                              () async =>
                                  _finishGoogle(await _google.authenticate()),
                            ),
                    )
                  else
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        switch (_googleStatus) {
                          _GoogleStatus.loading => 'Conectando con Google…',
                          _GoogleStatus.timedOut =>
                            'Google está tardando en conectarse.',
                          _GoogleStatus.failed => 'No pudimos cargar Google. Vuelve a abrir la app para intentarlo.',
                          _ =>
                            'El acceso con Google todavía no está disponible.',
                        },
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  if (_googleStatus == _GoogleStatus.timedOut)
                    TextButton(
                      onPressed: _busy ? null : _prepareGoogle,
                      child: const Text('Reintentar conexión con Google'),
                    ),
                  const SizedBox(height: 24),
                  Text(
                    'O continúa con tu correo',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 12),
                ],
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
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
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
        ),
      ),
    );
  }
}
