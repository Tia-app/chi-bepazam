import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chi_bepazam/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('all fourteen native protein cards can be selected and cleared', (tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const proteinItems = <Ingredient>[
      Ingredient('egg', '🥚', 'تخم‌مرغ', 'protein'),
      Ingredient('chicken', '🍗', 'مرغ', 'protein'),
      Ingredient('beef', '🥩', 'گوشت تکه', 'protein'),
      Ingredient('minced', '🥩', 'گوشت چرخ‌کرده', 'protein'),
      Ingredient('fish', '🐟', 'ماهی', 'protein'),
      Ingredient('tuna', '🐟', 'تن ماهی', 'protein'),
      Ingredient('shrimp', '🦐', 'میگو', 'protein'),
      Ingredient('sausage', '🌭', 'سوسیس', 'protein'),
      Ingredient('lentil', '🌰', 'عدس', 'protein'),
      Ingredient('chickpea', '🥣', 'نخود', 'protein'),
      Ingredient('bean', '🌰', 'لوبیا قرمز', 'protein'),
      Ingredient('mung', '🌱', 'ماش', 'protein'),
      Ingredient('splitpea', '🟡', 'لپه', 'protein'),
      Ingredient('fava', '🌿', 'باقالی', 'protein'),
    ];
    final data = FoodData(
      const [FoodGroup('protein', 'پروتئین و حبوبات', '🍗', proteinItems)],
      const [],
    );

    await tester.pumpWidget(ChiBepazamApp(data: data));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final pageScroll = find.byType(SingleChildScrollView).first;
    const ids = <String>[
      'egg', 'chicken', 'beef', 'minced', 'fish', 'tuna', 'shrimp',
      'sausage', 'lentil', 'chickpea', 'bean', 'mung', 'splitpea', 'fava',
    ];

    for (final id in ids) {
      final card = find.byKey(ValueKey('ingredient-$id'));
      var attempts = 0;
      while (card.evaluate().isEmpty && attempts < 20) {
        await tester.drag(pageScroll, const Offset(0, -240));
        await tester.pump(const Duration(milliseconds: 200));
        attempts++;
      }
      expect(card, findsOneWidget, reason: 'Missing native ingredient card: $id');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump(const Duration(milliseconds: 220));
    }

    expect(find.text('۱۴ انتخاب'), findsWidgets);

    final lastCard = find.byKey(const ValueKey('ingredient-fava'));
    await tester.ensureVisible(lastCard);
    await tester.tap(lastCard);
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('۱۳ انتخاب'), findsWidgets);

    await tester.drag(pageScroll, const Offset(0, 1800));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('پاک‌کردن').first);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('۱۳ انتخاب'), findsNothing);
    expect(find.text('سینی مواد شما · ۰'), findsNothing);
  });
}
