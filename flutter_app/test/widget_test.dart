import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chi_bepazam/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('all fourteen protein ingredients are native tappable controls', (tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ChiBepazamApp());
    await tester.pump(const Duration(seconds: 1));

    const names = <String>[
      'تخم‌مرغ', 'مرغ', 'گوشت تکه', 'گوشت چرخ‌کرده', 'ماهی', 'تن ماهی',
      'میگو', 'سوسیس', 'عدس', 'نخود', 'لوبیا قرمز', 'ماش', 'لپه', 'باقالی',
    ];
    for (final name in names) {
      final chip = find.text(name).first;
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pump(const Duration(milliseconds: 220));
    }
    expect(find.text('۱۴ انتخاب'), findsWidgets);
    expect(find.byKey(const ValueKey('ingredient-egg')), findsOneWidget);
    expect(find.byKey(const ValueKey('ingredient-fava')), findsOneWidget);

    for (final name in names.reversed) {
      final chip = find.text(name).first;
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pump(const Duration(milliseconds: 220));
    }
    expect(find.text('مواد غذایی خانه'), findsOneWidget);
    expect(find.text('سینی مواد شما · ۰'), findsNothing);
  });
}
