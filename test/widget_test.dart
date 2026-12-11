import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('CueSheetApp switches between Light and Dark editorial themes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CueSheetApp());
    await tester.pumpAndSettle();

    expect(find.text('CueSheet'), findsOneWidget);
    expect(find.text('Be Thou My Vision'), findsOneWidget);

    final BuildContext initialContext = tester.element(
      find.text('Be Thou My Vision'),
    );
    expect(Theme.of(initialContext).brightness, Brightness.light);

    await tester.tap(find.byKey(const Key('theme_toggle_button')));
    await tester.pumpAndSettle();

    final BuildContext darkContext = tester.element(
      find.text('Be Thou My Vision'),
    );
    expect(Theme.of(darkContext).brightness, Brightness.dark);
  });
}
