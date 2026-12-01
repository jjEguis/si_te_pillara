import 'package:material_ui/material_ui.dart';

Widget googleButton(VoidCallback? onPressed) => OutlinedButton(
  onPressed: onPressed,
  style: OutlinedButton.styleFrom(
    minimumSize: const Size(0, 48),
    backgroundColor: const Color(0xff131314),
    foregroundColor: const Color(0xffe3e3e3),
    side: const BorderSide(color: Color(0xff8e918f)),
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Image.asset(
        'assets/images/google-g.png',
        width: 18,
        height: 18,
        excludeFromSemantics: true,
      ),
      const SizedBox(width: 12),
      const Flexible(child: Text('Continuar con Google')),
    ],
  ),
);
