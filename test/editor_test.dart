import 'package:black_bar_creator/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [const Size(360, 780), const Size(1140, 760)]) {
    testWidgets('Switch aspect and validate dimensions at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const BlackBarCreator());
      await tester.pumpAndSettle();
      expect(find.text('Выбрать видео'), findsOneWidget);
      expect(find.text('Только добавить поля'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
      expect(find.textContaining('1926 × 3424'), findsOneWidget);
      await tester.tap(find.text('16:9'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1920 × 1080  ·'), findsOneWidget);
      await tester.ensureVisible(find.text('Свой'));
      await tester.tap(find.text('Свой'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '721');
      await tester.pump();
      expect(find.textContaining('чётные размеры'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '720');
      await tester.pump();
      expect(find.textContaining('720 × 1080  ·'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
