import 'dart:io';

import 'package:black_bar_creator/main.dart';
import 'package:black_bar_creator/preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    final control = find.text(label).last;
    await tester.ensureVisible(control);
    await tester.tap(control);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Switching languages keeps edits and restores the system locale',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      var saved = const Preferences();
      await tester.pumpWidget(
        BlackBarCreator(
          onSave: (prefs) {
            saved = prefs;
            return true;
          },
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, 'Custom');
      await tester.enterText(find.byType(TextField).first, '1440');
      await tap(tester, 'Settings');
      await tap(tester, 'Русский');
      expect(saved.language, Language.ru);
      expect(find.text('Язык'), findsOneWidget);
      await tap(tester, 'OLED');
      await tap(tester, 'Редактор');
      expect(find.text('1440'), findsOneWidget);
      expect(find.text('Ширина'), findsOneWidget);
      await tap(tester, 'Настройки');
      await tap(tester, 'English');
      tester.platformDispatcher.localesTestValue = const [Locale('ru', 'KZ')];
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsOneWidget);
      await tap(tester, 'System');
      expect(saved.language, Language.system);
      expect(find.text('Язык'), findsOneWidget);
    },
  );

  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(1140, 760),
  ]) {
    testWidgets('Theme selection and true black at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const accent = Color(0xff019977);
      const initial = Preferences(language: Language.ru);
      await tester.pumpWidget(
        const BlackBarCreator(initial: initial, initialAccent: accent),
      );
      await tester.pumpAndSettle();
      ThemeData current() =>
          Theme.of(tester.element(find.byType(NavigationBar)));
      await tap(tester, 'Настройки');
      final classic = current().colorScheme.primary;
      await tap(tester, 'Material You');
      expect(current().colorScheme.primary, isNot(classic));
      await tap(tester, 'Тёмный');
      expect(current().brightness, Brightness.dark);
      expect(current().scaffoldBackgroundColor, isNot(Colors.black));
      final dynamicDark = current().colorScheme.primary;
      await tap(tester, 'Светлый');
      await tap(tester, 'Material You OLED');
      expect(current().scaffoldBackgroundColor, Colors.black);
      expect(current().colorScheme.primary, dynamicDark);
      expect(current().brightness, Brightness.dark);
      await tap(tester, 'OLED');
      expect(current().scaffoldBackgroundColor, Colors.black);
      expect(current().colorScheme.primary, isNot(dynamicDark));
      await tap(tester, 'Классическая');
      expect(current().brightness, Brightness.light);
      expect(tester.takeException(), isNull);
    });
  }

  test('Preferences survive restarts, invalid options and missing data', () {
    final dir = Directory.systemTemp.createTempSync('blackbar-settings-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/settings.json');
    expect(Preferences.read(file).language, Language.system);
    const prefs = Preferences(
      language: Language.en,
      style: AppStyle.materialYouOled,
      mode: ThemeMode.dark,
    );
    expect(prefs.save(file), isTrue);
    expect(prefs.copyWith(language: Language.ru).save(file), isTrue);
    final restored = Preferences.read(file);
    expect(restored.language, Language.ru);
    expect(restored.style, AppStyle.materialYouOled);
    expect(restored.mode, ThemeMode.dark);
    file.writeAsStringSync('{"language":"xx","style":"oled"}');
    expect(Preferences.read(file).language, Language.system);
    expect(Preferences.read(file).style, AppStyle.oled);
    file.writeAsStringSync('bad json');
    expect(Preferences.read(file).style, AppStyle.classic);
  });

  testWidgets(
    'Native accent supports signed Android colors and RGB on desktop',
    (tester) async {
      const channel = MethodChannel('blackbar/appearance');
      final messenger = tester.binding.defaultBinaryMessenger;
      for (final value in [-16711936, 0x00ff00, null]) {
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'accent');
          return value;
        });
        expect(
          await systemAccent(),
          value == null ? null : const Color(0xff00ff00),
        );
      }
    },
  );
}
