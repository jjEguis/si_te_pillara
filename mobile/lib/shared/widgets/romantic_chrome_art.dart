import 'package:material_ui/material_ui.dart';

/// Ilustraciones Romantic Chrome del pack de UI.
///
/// Son piezas decorativas con fondo transparente: acompañan al texto, nunca
/// sustituyen controles ni botones.
enum RomanticChromeArt {
  onlineHearts('assets/images/romantic_chrome/online_hearts.webp'),
  invitationEnvelope('assets/images/romantic_chrome/invitation_envelope.webp'),
  onlinePhone('assets/images/romantic_chrome/online_phone.webp'),
  invitationQr('assets/images/romantic_chrome/invitation_qr.webp'),
  localTwoPlayers('assets/images/romantic_chrome/local_two_players.webp'),
  categoryRoulette('assets/images/romantic_chrome/category_roulette.webp'),
  trophy('assets/images/romantic_chrome/trophy.webp'),
  confetti('assets/images/romantic_chrome/confetti.webp'),
  successHearts('assets/images/romantic_chrome/success_hearts.webp'),
  partnerLock('assets/images/romantic_chrome/partner_lock.webp'),
  successCheck('assets/images/romantic_chrome/success_check.webp'),
  statistics('assets/images/romantic_chrome/statistics.webp'),
  sparkles('assets/images/romantic_chrome/sparkles.webp');

  const RomanticChromeArt(this.asset);

  final String asset;
}

/// Muestra una ilustración Romantic Chrome respetando su proporción original.
///
/// Es decorativa por defecto. Si aporta significado, pasar [semanticLabel]
/// para que los lectores de pantalla lo anuncien una única vez.
class RomanticChromeArtView extends StatelessWidget {
  const RomanticChromeArtView(
    this.art, {
    this.height = 96,
    this.semanticLabel,
    this.alignment = Alignment.center,
    super.key,
  });

  final RomanticChromeArt art;
  final double height;
  final String? semanticLabel;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      art.asset,
      height: height,
      fit: BoxFit.contain,
      alignment: alignment,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: image);
    return Semantics(image: true, label: label, child: image);
  }
}
