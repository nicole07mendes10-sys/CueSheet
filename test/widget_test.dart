import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures/test_app_harness.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'AppShell uses 2 tabs (no Audio tab) and toggles Theme and Admin Mode',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SeededCueSheetTestApp());
      await tester.pumpAndSettle();

      // Verify 2-tab NavigationBar: Hymnbook and Setlists, with no Audio tab.
      final Finder navBar = find.byType(NavigationBar);
      expect(navBar, findsOneWidget);
      expect(
        find.descendant(of: navBar, matching: find.text('Hymnbook')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Setlists')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Audio')),
        findsNothing,
      );

      // Admin Mode starts off, hiding Add Hymn button.
      expect(find.byKey(const Key('add_hymn_button')), findsNothing);
      expect(find.text('Admin'), findsOneWidget);

      // Toggling Admin Mode reveals Admin ON indicator and Add Hymn button.
      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Admin ON'), findsOneWidget);
      expect(find.byKey(const Key('add_hymn_button')), findsOneWidget);

      // Theme toggle switches between Light and Dark brightness.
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
