import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'CueSheetApp launches AppShell with tabs and toggles Light/Dark themes',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      expect(find.text('Hymnbook'), findsWidgets);
      expect(find.text('Setlists'), findsOneWidget);
      expect(find.text('Audio'), findsOneWidget);
      expect(find.text('Holy, Holy, Holy'), findsOneWidget);

      final BuildContext initialContext = tester.element(
        find.text('Holy, Holy, Holy'),
      );
      expect(Theme.of(initialContext).brightness, Brightness.light);

      await tester.tap(find.byKey(const Key('theme_toggle_button')));
      await tester.pumpAndSettle();

      final BuildContext darkContext = tester.element(
        find.text('Holy, Holy, Holy'),
      );
      expect(Theme.of(darkContext).brightness, Brightness.dark);
    },
  );
}
