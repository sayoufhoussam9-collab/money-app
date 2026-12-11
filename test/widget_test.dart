import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_app/app.dart';
import 'package:money_app/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsController> _settings([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  final s = SettingsController();
  await s.load();
  return s;
}

void main() {
  testWidgets('home shows balance in English', (tester) async {
    await tester.pumpWidget(MoneyApp(settings: await _settings({'locale': 'en'})));
    await tester.pumpAndSettle();
    expect(find.text('Total balance'), findsOneWidget);
  });

  testWidgets('Arabic uses right-to-left layout', (tester) async {
    await tester.pumpWidget(MoneyApp(settings: await _settings({'locale': 'ar'})));
    await tester.pumpAndSettle();
    expect(find.text('الرصيد الإجمالي'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('الرصيد الإجمالي')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('add sheet: amount + category enables Save', (tester) async {
    await tester.pumpWidget(MoneyApp(settings: await _settings({'locale': 'en'})));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.tap(find.byKey(const Key('key_1')));
    await tester.tap(find.byKey(const Key('key_5')));
    await tester.pump();
    expect(find.text(r'$15'), findsOneWidget);

    await tester.tap(find.text('Food'));
    await tester.pump();
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
  });
}
