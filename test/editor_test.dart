import 'package:black_bar_creator/main.dart';
import 'package:black_bar_creator/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (locale, isRussian) in const [
    (Locale('en', 'GB'), false),
    (Locale('ru', 'RU'), true),
    (Locale('ru', 'KZ'), true),
    (Locale('de', 'DE'), false),
  ]) {
    for (final size in [const Size(360, 780), const Size(1140, 760)]) {
      testWidgets('Edit and validate dimensions in $locale at $size', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.localesTestValue = [locale];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        await tester.pumpWidget(const BlackBarCreator());
        await tester.pumpAndSettle();
        expect(
          find.text(isRussian ? 'Выбрать видео' : 'Select video'),
          findsOneWidget,
        );
        expect(
          find.text(isRussian ? 'Только добавить поля' : 'Add bars only'),
          findsOneWidget,
        );
        expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
        expect(find.textContaining('1926 × 3424'), findsOneWidget);
        await tester.tap(find.text('16:9'));
        await tester.pumpAndSettle();
        expect(find.textContaining('1920 × 1080  ·'), findsOneWidget);
        final custom = find.text(isRussian ? 'Свой' : 'Custom');
        await tester.ensureVisible(custom);
        await tester.tap(custom);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, '721');
        await tester.pump();
        expect(
          find.textContaining(isRussian ? 'чётные размеры' : 'even dimensions'),
          findsOneWidget,
        );
        await tester.enterText(find.byType(TextField).first, '720');
        await tester.pump();
        expect(find.textContaining('720 × 1080  ·'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'Language changes preserve the current edit and update system labels',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [
        Locale('en', 'US'),
        Locale('ru'),
      ];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(const BlackBarCreator());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Custom'));
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '900');
      await tester.pump();
      expect(find.text('Width'), findsOneWidget);
      tester.platformDispatcher.localesTestValue = const [
        Locale('ru', 'BY'),
        Locale('en'),
      ];
      await tester.pumpAndSettle();
      expect(find.text('Ширина'), findsOneWidget);
      expect(find.text('900'), findsOneWidget);
      expect(find.text('Width'), findsNothing);
      expect(find.byTooltip('О приложении'), findsOneWidget);
      await tester.tap(find.byTooltip('О приложении'));
      await tester.pumpAndSettle();
      expect(find.textContaining('на устройстве'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  test('Size units and placeholders follow the locale', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ru = lookupAppLocalizations(const Locale('ru'));
    expect(formatFileSize(en, 1500000), '1.5 MB');
    expect(formatFileSize(ru, 1500000), '1,5 МБ');
    expect(formatFileSize(ru, 30500), '30,5 КБ');
    expect(en.fallbackMessage('VP9'), contains('VP9'));
    expect(ru.fallbackMessage('AV1'), contains('AV1'));
  });
}
