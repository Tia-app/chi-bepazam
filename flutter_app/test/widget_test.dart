import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chi_bepazam/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('all fourteen protein ingredient cards can be selected and cleared', (tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ChiBepazamApp());
    await tester.pump(const Duration(seconds: 1));

    const ids = <String>[
      'egg', 'chicken', 'beef', 'minced', 'fish', 'tuna', 'shrimp',
      'sausage', 'lentil', 'chickpea', 'bean', 'mung', 'splitpea', 'fava',
    ];

    for (final id in ids) {
      final card = find.byKey(ValueKey('ingredient-$id'));
      expect(card, findsOneWidget, reason: 'Missing native ingredient card: $id');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump(const Duration(milliseconds: 220));
    }

    expect(find.text('۱۴ انتخاب'), findsWidgets);
    expect(find.byKey(const ValueKey('ingredient-egg')), findsOneWidget);
    expect(find.byKey(const ValueKey('ingredient-fava')), findsOneWidget);

    for (final id in ids.reversed) {
      final card = find.byKey(ValueKey('ingredient-$id'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump(const Duration(milliseconds: 220));
    }

    expect(find.text('سینی مواد شما · ۰'), findsNothing);
  });
}
