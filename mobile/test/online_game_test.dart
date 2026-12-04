import 'package:flutter_test/flutter_test.dart';
import 'package:si_te_pillara/features/online/data/online.dart';

OnlineGame game({
  String status = 'ACTIVE',
  String? phase,
  int own = 0,
  int total = 10,
}) => OnlineGame({
  'gameId': 'test-game',
  'categoryTitle': 'Nuestra historia',
  'categoryId': 'history',
  'mode': 'competitive',
  'questionType': 'mixed',
  'createdBy': 'a',
  'status': status,
  'questionCount': 10,
  'version': 1,
  'phase': ?phase,
  'ownProgress': own,
  'partnerProgress': 0,
  'phaseTotal': total,
});

void main() {
  test('resume label follows the viewer and the current phase', () {
    expect(game(status: 'WAITING').nextStep('b'), 'Acepta la invitación');
    expect(
      game(status: 'WAITING').nextStep('a'),
      'Esperando que tu pareja acepte',
    );
    expect(
      game(phase: 'ANSWER', own: 7).nextStep('a'),
      'Te quedan 3 preguntas por responder',
    );
    expect(
      game(phase: 'ANSWER', own: 10).nextStep('a'),
      'Tu pareja sigue respondiendo',
    );
    expect(game(phase: 'PREDICT').nextStep('a'), 'Ya puedes adivinar');
    expect(
      game(phase: 'REVIEW', own: 4, total: 5).nextStep('a'),
      'Te queda 1 pregunta por revisar',
    );
    expect(
      game(status: 'COMPLETED', phase: 'RESULTS').nextStep('a'),
      'Ya puedes ver el resultado',
    );
    expect(game().nextStep('a'), 'En curso');
  });
}
