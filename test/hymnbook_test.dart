import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/features/hymnbook/data/sample_hymns.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_reader_screen.dart';
import 'package:cuesheet/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Search filters hymns by title, number, and lyrics', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CueSheetApp());
    await tester.pumpAndSettle();

    final Finder searchField = find.byKey(const Key('hymnbook_search_field'));

    // Filter by hymn number.
    await tester.enterText(searchField, '104');
    await tester.pumpAndSettle();
    expect(find.text('Be Thou My Vision'), findsOneWidget);
    expect(find.text('Amazing Grace'), findsNothing);

    // Filter by lyric phrase.
    await tester.enterText(searchField, 'wretch like me');
    await tester.pumpAndSettle();
    expect(find.text('Amazing Grace'), findsOneWidget);
    expect(find.text('Be Thou My Vision'), findsNothing);

    // Non-matching query displays empty state with Clear filters button.
    await tester.enterText(searchField, 'nonexistent hymn xyz');
    await tester.pumpAndSettle();
    expect(find.text('No matching hymns'), findsOneWidget);

    await tester.tap(find.byKey(const Key('empty_clear_filters_button')));
    await tester.pumpAndSettle();
    expect(find.text('Holy, Holy, Holy'), findsOneWidget);
    expect(find.text('Be Thou My Vision'), findsOneWidget);
  });

  testWidgets('Category filter chips filter the hymn catalog', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CueSheetApp());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Communion'));
    await tester.pumpAndSettle();

    expect(find.text('Bless the Lord, My Soul'), findsOneWidget);
    expect(find.text('One Bread, One Body'), findsOneWidget);
    expect(find.text('Holy, Holy, Holy'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pumpAndSettle();

    expect(find.text('Holy, Holy, Holy'), findsOneWidget);
  });

  testWidgets(
    'Tapping a hymn opens HymnReaderScreen and toggles chord visibility',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      expect(find.byType(HymnReaderScreen), findsOneWidget);
      expect(find.text('Hymn #104'), findsWidgets);
      expect(find.text('Key of G'), findsOneWidget);
      expect(find.text('3/4'), findsOneWidget);
      expect(find.text('76 BPM'), findsOneWidget);

      // Chords are visible by default.
      expect(find.text('D/F#'), findsWidgets);
      expect(find.text('Cmaj9'), findsWidgets);

      // Toggle Show Chords off for vocalist view.
      await tester.tap(find.byKey(const Key('show_chords_switch')));
      await tester.pumpAndSettle();

      expect(find.text('D/F#'), findsNothing);
      expect(find.text('Cmaj9'), findsNothing);
      expect(
        find.text('Be Thou my Vision, O Lord of my heart;'),
        findsOneWidget,
      );

      // Toggle Show Chords back on.
      await tester.tap(find.byKey(const Key('show_chords_switch')));
      await tester.pumpAndSettle();

      expect(find.text('D/F#'), findsWidgets);
    },
  );

  test('stripInlineChords removes bracketed chords cleanly', () {
    const String raw =
        '[G]Be Thou my [D/F#]Vision, O [Em7]Lord of my [Cmaj9]heart;';
    expect(
      stripInlineChords(raw),
      'Be Thou my Vision, O Lord of my heart;',
    );

    final Hymn sample = sampleHymns.first;
    expect(sample.verses, isNotEmpty);
  });
}
