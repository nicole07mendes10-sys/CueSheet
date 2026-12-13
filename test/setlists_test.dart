import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/features/hymnbook/application/hymnbook_controller.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_reader_screen.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymnbook_screen.dart';
import 'package:cuesheet/features/setlists/application/setlist_controller.dart';
import 'package:cuesheet/features/setlists/domain/setlist.dart';
import 'package:cuesheet/features/setlists/presentation/setlist_detail_screen.dart';
import 'package:cuesheet/features/setlists/presentation/widgets/setlist_entry_picker_sheet.dart';
import 'package:cuesheet/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Setlists tab displays sample setlists in read-only Member mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CueSheetApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Setlists'));
    await tester.pumpAndSettle();

    expect(find.text('Sunday 9:00 AM Mass'), findsOneWidget);
    expect(find.text('Friday Evening Rehearsal'), findsOneWidget);
    expect(find.text('4 hymns'), findsOneWidget);
    expect(find.text('3 hymns'), findsOneWidget);

    // Member read-only mode hides Admin create/delete actions.
    expect(find.byKey(const Key('new_setlist_button')), findsNothing);
    expect(
      find.byKey(const Key('delete_setlist_setlist-sunday-mass')),
      findsNothing,
    );

    // Open Sunday Mass setlist and verify Member view hides Add Hymn & remove controls.
    await tester.tap(find.text('Sunday 9:00 AM Mass'));
    await tester.pumpAndSettle();

    expect(find.byType(SetlistDetailScreen), findsOneWidget);
    expect(find.text('Holy, Holy, Holy'), findsOneWidget);
    expect(find.text('Here I Am, Lord'), findsOneWidget);
    expect(find.byKey(const Key('setlist_add_hymn_button')), findsNothing);
    expect(find.byKey(const Key('remove_entry_entry-sun-1')), findsNothing);
  });

  testWidgets(
    'Admin Mode can create a setlist, add a hymn via picker, and delete a setlist',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Setlists'));
      await tester.pumpAndSettle();

      // Create a new setlist.
      await tester.tap(find.byKey(const Key('new_setlist_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('new_setlist_title_field')),
        'Christmas Vigil Mass',
      );
      await tester.enterText(
        find.byKey(const Key('new_setlist_date_field')),
        'Thu, Dec 24',
      );
      await tester.enterText(
        find.byKey(const Key('new_setlist_subtitle_field')),
        'Youth & Adult Choir',
      );
      await tester.tap(find.byKey(const Key('confirm_create_setlist_button')));
      await tester.pumpAndSettle();

      expect(find.text('Christmas Vigil Mass'), findsOneWidget);
      expect(find.text('0 hymns'), findsOneWidget);

      // Open empty setlist and verify empty state + Add Hymn picker.
      await tester.tap(find.text('Christmas Vigil Mass'));
      await tester.pumpAndSettle();

      expect(find.text('No hymns in this setlist yet'), findsOneWidget);

      await tester.tap(find.byKey(const Key('setlist_add_hymn_button')));
      await tester.pumpAndSettle();

      final Finder communionChip = find.widgetWithText(FilterChip, 'Communion');
      await tester.scrollUntilVisible(
        communionChip,
        150,
        scrollable: find
            .descendant(
              of: find.byType(SetlistEntryPickerSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(communionChip);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('picker_choir_note_field')),
        'Soft organ underscore',
      );
      await tester.enterText(
        find.byKey(const Key('picker_search_field')),
        'Vision',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pick_hymn_hymn-104')));
      await tester.pumpAndSettle();

      expect(find.text('Be Thou My Vision'), findsOneWidget);
      expect(find.text('Communion'), findsOneWidget);
      expect(find.text('Soft organ underscore'), findsOneWidget);

      // Go back and delete the seeded Friday rehearsal setlist.
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('delete_setlist_setlist-friday-rehearsal')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_setlist_button')));
      await tester.pumpAndSettle();

      expect(find.text('Friday Evening Rehearsal'), findsNothing);
    },
  );

  testWidgets(
    'Admin can add a hymn to a setlist directly from HymnReaderScreen',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();

      // Open Amazing Grace from Hymnbook.
      await tester.scrollUntilVisible(
        find.text('Amazing Grace'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(HymnbookScreen),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.tap(find.text('Amazing Grace'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_to_setlist_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('add_to_setlist_note_field')),
        'A cappella Verse 1',
      );
      await tester.tap(find.byKey(const Key('confirm_add_to_setlist_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Added "Amazing Grace" to Sunday 9:00 AM Mass'),
        findsOneWidget,
      );

      // Navigate back to Setlists and verify Amazing Grace appears in Sunday Mass.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Setlists'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sunday 9:00 AM Mass'));
      await tester.pumpAndSettle();

      expect(find.text('5 hymns'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Amazing Grace'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Amazing Grace'), findsOneWidget);
      expect(find.text('A cappella Verse 1'), findsOneWidget);
    },
  );

  testWidgets(
    'Choir member can step Next and Previous through a setlist in HymnReaderScreen',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Setlists'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sunday 9:00 AM Mass'));
      await tester.pumpAndSettle();

      // Tap first hymn (Entrance: Holy, Holy, Holy).
      await tester.tap(find.text('Holy, Holy, Holy'));
      await tester.pumpAndSettle();

      expect(find.byType(HymnReaderScreen), findsOneWidget);
      expect(find.text('1 of 4 · Entrance'), findsOneWidget);
      expect(find.text('#101 · p. 14'), findsOneWidget);

      // Prev is disabled at index 0.
      final TextButton prevAtStart = tester.widget<TextButton>(
        find.byKey(const Key('cue_prev_button')),
      );
      expect(prevAtStart.onPressed, isNull);

      // Step Next -> Offertory: Here I Am, Lord.
      await tester.tap(find.byKey(const Key('cue_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('2 of 4 · Offertory'), findsOneWidget);
      expect(find.text('#204 · p. 86'), findsOneWidget);
      expect(find.text('Here I Am, Lord'), findsOneWidget);

      // Step Prev -> back to Entrance.
      await tester.tap(find.byKey(const Key('cue_prev_button')));
      await tester.pumpAndSettle();

      expect(find.text('1 of 4 · Entrance'), findsOneWidget);
      expect(find.text('Holy, Holy, Holy'), findsOneWidget);
    },
  );

  testWidgets(
    'Editing a hymn in Hymnbook updates its metadata live in SetlistDetailScreen',
    (WidgetTester tester) async {
      final HymnbookController hymnbook = HymnbookController();
      final SetlistController setlists = SetlistController();

      await tester.pumpWidget(
        MaterialApp(
          home: SetlistDetailScreen(
            setlistId: 'setlist-sunday-mass',
            setlistController: setlists,
            hymnbookController: hymnbook,
            isAdminMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('#101 · p. 14'), findsOneWidget);
      expect(
        find.text('Beat 045 · 72 BPM · 4/4 · Chord D'),
        findsOneWidget,
      );

      final Hymn original = hymnbook.findById('hymn-101')!;
      hymnbook.updateHymn(
        original.copyWith(musicalKey: 'Eb', tempoBpm: 78, counts: '2 Count'),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Beat 045 · 78 BPM · 2 Count · Chord Eb'),
        findsOneWidget,
      );
    },
  );

  test('SetlistController supports create, add, reorder, remove, and delete', () {
    final SetlistController controller = SetlistController();
    expect(controller.setlists.length, 2);

    final ServiceSetlist created = controller.createSetlist(
      title: 'Easter Vigil',
      serviceDate: 'Sat, Apr 3',
      subtitle: 'Festival Choir',
    );
    expect(controller.setlists.length, 3);
    expect(created.entries, isEmpty);

    controller.addEntry(
      created.id,
      const SetlistEntry(
        id: 'e-1',
        hymnId: 'hymn-101',
        slot: LiturgicalSlot.entrance,
      ),
    );
    controller.addEntry(
      created.id,
      const SetlistEntry(
        id: 'e-2',
        hymnId: 'hymn-401',
        slot: LiturgicalSlot.recessional,
      ),
    );
    expect(controller.findById(created.id)!.entries.length, 2);

    // Reorder first item to second position (onReorderItem adjusted index = 1).
    controller.reorderEntry(created.id, 0, 1);
    final List<SetlistEntry> reordered = controller.findById(created.id)!.entries;
    expect(reordered[0].id, 'e-2');
    expect(reordered[1].id, 'e-1');

    controller.removeEntry(created.id, 'e-2');
    expect(controller.findById(created.id)!.entries.length, 1);

    controller.deleteSetlist(created.id);
    expect(controller.findById(created.id), isNull);
  });
}
