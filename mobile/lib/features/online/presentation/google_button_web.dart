import 'dart:math';

import 'package:google_sign_in_web/web_only.dart' as google;
import 'package:material_ui/material_ui.dart';

Widget googleButton(VoidCallback? onPressed) =>
    _GoogleWebButton(enabled: onPressed != null);

class _GoogleWebButton extends StatefulWidget {
  const _GoogleWebButton({required this.enabled});
  final bool enabled;

  @override
  State<_GoogleWebButton> createState() => _GoogleWebButtonState();
}

class _GoogleWebButtonState extends State<_GoogleWebButton> {
  double? _width;
  Widget? _button;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = min(320.0, constraints.maxWidth).floorToDouble();
      if (width != _width) {
        _width = width;
        _button = google.renderButton(
          configuration: google.GSIButtonConfiguration(
            theme: google.GSIButtonTheme.filledBlack,
            size: google.GSIButtonSize.large,
            shape: google.GSIButtonShape.pill,
            text: google.GSIButtonText.continueWith,
            locale: 'es',
            minimumWidth: width,
          ),
        );
      }
      return Center(
        child: ExcludeFocus(
          excluding: !widget.enabled,
          child: IgnorePointer(ignoring: !widget.enabled, child: _button),
        ),
      );
    },
  );
}
