import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/features/hymnbook/application/hymnbook_controller.dart';
import 'package:cuesheet/features/hymnbook/data/sample_hymns.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_editor_screen.dart';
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

    await tester.enterText(searchField, '104');
    await tester.pumpAndSettle();
    expect(find.text('Be Thou My Vision'), findsOneWidget);
    expect(find.text('Amazing Grace'), findsNothing);

    await tester.enterText(searchField, 'wretch like me');
    await tester.pumpAndSettle();
    expect(find.text('Amazing Grace'), findsOneWidget);
    expect(find.text('Be Thou My Vision'), findsNothing);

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
    'Tapping a hymn opens HymnReaderScreen with Tempo/Beats/Counts and toggles chords',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      expect(find.byType(HymnReaderScreen), findsOneWidget);
      expect(find.text('Hymn #104'), findsOneWidget);
      expect(find.text('Key of G'), findsOneWidget);
      expect(find.text('3/4 Beats'), findsOneWidget);
      expect(find.text('76 BPM'), findsOneWidget);
      expect(find.text('3 counts'), findsOneWidget);

      // Chords visible by default.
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

      await tester.scrollUntilVisible(
        find.text('Reference Audios (2 / 5)'),
        300,
        scrollable: find.descendant(
          of: find.byType(HymnReaderScreen),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Reference Audios (2 / 5)'), findsOneWidget);
    },
  );

  testWidgets(
    'Admin Mode can manually add a hymn and see it immediately in the list',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_hymn_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('editor_number_field')),
        '105',
      );
      await tester.enterText(
        find.byKey(const Key('editor_title_field')),
        'Come, Thou Fount',
      );
      await tester.enterText(
        find.byKey(const Key('editor_author_field')),
        'Robert Robinson · NETTLETON',
      );
      await tester.enterText(find.byKey(const Key('editor_tempo_field')), '84');
      await tester.enterText(
        find.byKey(const Key('editor_beats_field')),
        '3/4',
      );
      await tester.enterText(
        find.byKey(const Key('editor_counts_field')),
        '3-beat count-in',
      );
      await tester.enterText(find.byKey(const Key('editor_key_field')), 'D');
      await tester.enterText(
        find.byKey(const Key('editor_verses_field')),
        'Verse 1:\n[D]Come, Thou [A]Fount of [Bm]every [G]blessing.',
      );

      final Finder saveButton = find.byKey(const Key('save_hymn_button'));
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsNothing);
      expect(find.text('Come, Thou Fount'), findsOneWidget);
      expect(find.text('Key of D'), findsWidgets);
    },
  );

  testWidgets(
    'Admin Mode can edit Tempo, Beats, Counts, and Chords on an existing hymn',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('edit_hymn_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsOneWidget);

      await tester.enterText(find.byKey(const Key('editor_tempo_field')), '88');
      await tester.enterText(
        find.byKey(const Key('editor_beats_field')),
        '6/8',
      );
      await tester.enterText(
        find.byKey(const Key('editor_counts_field')),
        '6-count intro',
      );
      await tester.enterText(find.byKey(const Key('editor_key_field')), 'A');
      await tester.enterText(
        find.byKey(const Key('editor_verses_field')),
        'Verse 1:\n[A]Be Thou my [E/G#]Vision, O [F#m7]Lord of my [Dmaj9]heart;',
      );

      final Finder saveButton = find.byKey(const Key('save_hymn_button'));
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.byType(HymnReaderScreen), findsOneWidget);
      expect(find.text('Key of A'), findsOneWidget);
      expect(find.text('6/8 Beats'), findsOneWidget);
      expect(find.text('88 BPM'), findsOneWidget);
      expect(find.text('6-count intro'), findsOneWidget);
      expect(find.text('E/G#'), findsWidgets);
      expect(find.text('Dmaj9'), findsWidgets);
    },
  );

  testWidgets(
    'Admin Mode enforces max 5 reference audio clips per hymn',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();

      // Hymn 104 starts with 2 sample tracks; add 3 more to reach 5 / 5.
      await tester.tap(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      final Finder addAudioButton = find.byKey(
        const Key('add_audio_track_button'),
      );
      final Finder readerScrollable = find.descendant(
        of: find.byType(HymnReaderScreen),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        addAudioButton,
        300,
        scrollable: readerScrollable,
      );

      for (int count = 2; count < Hymn.maxAudioTracks; count++) {
        await tester.scrollUntilVisible(
          addAudioButton,
          150,
          scrollable: readerScrollable,
        );
        await tester.ensureVisible(addAudioButton);
        await tester.pumpAndSettle();
        await tester.tap(addAudioButton);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('confirm_add_audio_button')));
        await tester.pumpAndSettle();
      }

      expect(find.text('Reference Audios (5 / 5)'), findsOneWidget);
      expect(find.text('Max 5 audio clips reached'), findsWidgets);

      final ElevatedButton disabledButton = tester.widget<ElevatedButton>(
        find.byKey(const Key('add_audio_track_button')),
      );
      expect(disabledButton.onPressed, isNull);
    },
  );

  testWidgets(
    'Search field dismisses focus on tap-outside and search submission',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      final Finder searchField = find.byKey(const Key('hymnbook_search_field'));

      // Focus search field, then tap outside on empty count text to dismiss.
      await tester.tap(searchField);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, isNotNull);

      await tester.tap(find.text('10 hymns'));
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.context?.widget,
        isNot(isA<EditableText>()),
      );
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse);

      // Focus again, enter query, and submit via iOS Search key.
      await tester.tap(searchField);
      await tester.enterText(searchField, '104');
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse);

      // Verify hymn list uses onDrag keyboard dismiss behavior.
      final ListView listView = tester.widget<ListView>(find.byType(ListView).last);
      expect(
        listView.keyboardDismissBehavior,
        ScrollViewKeyboardDismissBehavior.onDrag,
      );
    },
  );

  testWidgets(
    'HymnEditorScreen uses onDrag dismissal and unfocuses on tap outside',
    (WidgetTester tester) async {
      await tester.pumpWidget(const CueSheetApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add_hymn_button')));
      await tester.pumpAndSettle();

      final SingleChildScrollView scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(
        scrollView.keyboardDismissBehavior,
        ScrollViewKeyboardDismissBehavior.onDrag,
      );

      final Finder titleField = find.byKey(const Key('editor_title_field'));
      await tester.tap(titleField);
      await tester.pumpAndSettle();
      final EditableText titleEditable = tester.widget<EditableText>(
        find.descendant(of: titleField, matching: find.byType(EditableText)),
      );
      expect(titleEditable.focusNode.hasFocus, isTrue);

      await tester.tap(find.text('Hymn Metadata'));
      await tester.pumpAndSettle();
      expect(titleEditable.focusNode.hasFocus, isFalse);
    },
  );

  test('HymnbookController enforces max 5 audio tracks and stripInlineChords', () {
    final HymnbookController controller = HymnbookController();
    final Hymn target = controller.findById('hymn-102')!;
    expect(target.audioTracks, isEmpty);

    for (int i = 1; i <= Hymn.maxAudioTracks; i++) {
      final bool added = controller.addAudioTrack(
        target.id,
        HymnAudioTrack(
          id: 't-$i',
          label: 'Part $i',
          fileNameOrUrl: 'clip_$i.m4a',
          durationLabel: '2:30',
        ),
      );
      expect(added, isTrue);
    }

    final bool sixthAdded = controller.addAudioTrack(
      target.id,
      const HymnAudioTrack(
        id: 't-6',
        label: 'Extra',
        fileNameOrUrl: 'clip_6.m4a',
        durationLabel: '2:30',
      ),
    );
    expect(sixthAdded, isFalse);
    expect(controller.findById(target.id)!.audioTracks.length, 5);

    controller.removeAudioTrack(target.id, 't-1');
    expect(controller.findById(target.id)!.audioTracks.length, 4);

    const String raw =
        '[G]Be Thou my [D/F#]Vision, O [Em7]Lord of my [Cmaj9]heart;';
    expect(stripInlineChords(raw), 'Be Thou my Vision, O Lord of my heart;');
    expect(sampleHymns, isNotEmpty);
  });
}
