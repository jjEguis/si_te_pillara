import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/sliding_segments.dart';

void main() {
  const options = [(value: 1, label: 'Uno'), (value: 2, label: 'Dos')];
  final indicator = find.byType(FractionallySizedBox);

  Future<void> showSegments(
    WidgetTester tester, {
    required List<({int value, String label})> values,
    required int selected,
    ValueChanged<int>? onSelect,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SlidingSegments<int>(
          options: values,
          selected: selected,
          onSelect: onSelect,
        ),
      ),
    ),
  );

  testWidgets('empty options take up no space', (tester) async {
    await showSegments(tester, values: [], selected: 1);

    expect(tester.getSize(find.byType(SlidingSegments<int>)), Size.zero);
    expect(indicator, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one selected option has a full-width indicator', (tester) async {
    await showSegments(tester, values: [options.first], selected: 1);

    expect(tester.getRect(indicator), tester.getRect(find.byType(TextButton)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown selection leaves the options actionable', (
    tester,
  ) async {
    int? selection;
    await showSegments(
      tester,
      values: options,
      selected: 3,
      onSelect: (value) => selection = value,
    );

    expect(indicator, findsNothing);
    await tester.tap(find.text('Dos'));
    expect(selection, 2);
  });

  testWidgets('multiple options move the indicator to the selected button', (
    tester,
  ) async {
    await showSegments(tester, values: options, selected: 1);
    final start = tester.getCenter(indicator).dx;
    await showSegments(tester, values: options, selected: 2);
    await tester.pumpAndSettle();

    expect(tester.getCenter(indicator).dx, greaterThan(start));
    expect(
      tester.getCenter(indicator).dx,
      tester.getCenter(find.text('Dos')).dx,
    );
  });
}
