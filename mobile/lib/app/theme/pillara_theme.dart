import 'package:material_ui/material_ui.dart';

@immutable
class PillaraTokens extends ThemeExtension<PillaraTokens> {
  const PillaraTokens();

  static const background = Color(0xff121015);
  static const surface = Color(0xff201923);
  static const elevated = Color(0xff3a2a3b);
  static const pink = Color(0xffe9a9c7);
  static const purple = Color(0xff9575cd);
  static const peach = Color(0xfff5b18e);
  static const ink = Color(0xfff7eff6);
  static const muted = Color(0xffd7c8d6);
  static const border = Color(0x21ffffff);
  static const action = LinearGradient(
    colors: [Color(0xffd878a7), Color(0xfff19cb6), Color(0xffffb19b)],
  );

  static const revealMotion = Duration(milliseconds: 560);
  static const celebrationMotion = Duration(milliseconds: 700);
  static const questionMotion = Duration(milliseconds: 360);
  static const progressMotion = Duration(milliseconds: 300);
  static const optionGlass = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xef4c3447), Color(0xe02b1e2d), Color(0xed472e42)],
  );
  static const selectionGlass = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff8a5165), Color(0xff5c3050), Color(0xff8f5670)],
  );

  static const microMotion = Duration(milliseconds: 180);
  static const segmentMotion = Duration(milliseconds: 240);
  static const cardMotion = Duration(milliseconds: 260);
  static const navigationMotion = Duration(milliseconds: 340);
  static const auroraCycle = Duration(seconds: 16);
  static const glassEdge = Color(0x36ffffff);
  static const glassElevated = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xea4e3549), Color(0xe02f2232), Color(0xe8452c41)],
    stops: [0, .56, 1],
  );
  static const heroAction = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xffffdbe8),
      Color(0xffe598b9),
      Color(0xffd880ae),
      Color(0xffffb49d),
    ],
    stops: [0, .23, .58, 1],
  );

  final double pageInset = 24;
  final double cardRadius = 22;
  final double controlRadius = 28;
  final double navigationRadius = 32;

  static PillaraTokens of(BuildContext context) =>
      Theme.of(context).extension<PillaraTokens>()!;

  @override
  PillaraTokens copyWith() => this;

  @override
  PillaraTokens lerp(covariant PillaraTokens? other, double t) => this;
}

ThemeData pillaraTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: PillaraTokens.background,
    colorScheme: const ColorScheme.dark(
      primary: PillaraTokens.pink,
      secondary: PillaraTokens.purple,
      surface: PillaraTokens.surface,
      onSurface: PillaraTokens.ink,
      error: Color(0xffff9c9c),
    ),
    extensions: const [PillaraTokens()],
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: PillaraTokens.ink, displayColor: PillaraTokens.ink)
        .copyWith(
          displaySmall: const TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 43,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.9,
            height: 1.02,
            color: PillaraTokens.ink,
          ),
          titleLarge: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: PillaraTokens.ink,
          ),
          titleMedium: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: PillaraTokens.ink,
          ),
          bodyLarge: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 17,
            height: 1.4,
            color: PillaraTokens.ink,
          ),
          bodyMedium: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 14,
            height: 1.4,
            color: PillaraTokens.ink,
          ),
        ),
  );
}
