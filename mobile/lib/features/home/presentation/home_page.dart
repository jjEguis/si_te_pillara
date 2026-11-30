import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({required this.onPlay, required this.onLink, super.key});

  final VoidCallback onPlay;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final inset = PillaraTokens.of(context).pageInset + 7;
    final type = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final heroHeight = (constraints.maxWidth * .86)
            .clamp(280.0, 410.0)
            .roundToDouble();
        final titleSize = (constraints.maxWidth * .108).clamp(32.0, 45.0);
        final titleTop = (height * .49).clamp(252.0, 430.0);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: IntrinsicHeight(
              child: Stack(
                children: [
                  Positioned(
                    top: 105,
                    left: 0,
                    right: 0,
                    height: heroHeight,
                    child: const _HeroPhoto(),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(inset, 78, inset, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const BrandWordmark(),
                        SizedBox(height: titleTop - 128),
                        Semantics(
                          header: true,
                          child: Text(
                            '¿Cuánto\nnos conocemos?',
                            style: type.displaySmall!.copyWith(
                              fontSize: titleSize,
                            ),
                          ),
                        ),
                        const SizedBox(height: 17),
                        Text(
                          'Responde, adivina y compite\ncon tu pareja.',
                          style: type.bodyLarge!.copyWith(
                            color: PillaraTokens.muted,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Spacer(),
                        PillButton(
                          label: 'Jugar ahora',
                          icon: Icons.arrow_forward_rounded,
                          primary: true,
                          onPressed: onPlay,
                        ),
                        const SizedBox(height: 11),
                        PillButton(
                          label: 'Vincular pareja',
                          icon: Icons.link_rounded,
                          onPressed: onLink,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 42,
                    right: 24,
                    child: SizedBox.square(
                      dimension: 48,
                      child: IconButton(
                        tooltip: 'Vincular pareja',
                        onPressed: onLink,
                        icon: const Icon(
                          Icons.favorite_border_rounded,
                          size: 23,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0x705c354d),
                          foregroundColor: PillaraTokens.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroPhoto extends StatelessWidget {
  const _HeroPhoto();

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.transparent,
        Colors.black,
        Colors.black,
        Colors.transparent,
      ],
      stops: [.01, .25, .55, .96],
    ).createShader(bounds),
    child: Image.asset(
      'assets/images/couple-hero.webp',
      fit: BoxFit.cover,
      alignment: const Alignment(0, -.2),
      excludeFromSemantics: true,
    ),
  );
}
