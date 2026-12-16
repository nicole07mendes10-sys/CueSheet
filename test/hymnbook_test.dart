import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/core/services/screen_wake_service.dart';
import 'package:cuesheet/features/hymnbook/application/chord_word_editor.dart';
import 'package:cuesheet/features/hymnbook/application/hymn_ocr_formatter.dart';
import 'package:cuesheet/features/hymnbook/application/hymnbook_controller.dart';
import 'package:cuesheet/features/hymnbook/application/hymnbook_page_parser.dart';
import 'package:cuesheet/features/hymnbook/data/count_options_repository.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_audio_service.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_ocr_service.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_repository.dart';
import 'package:cuesheet/features/hymnbook/data/reader_preferences_repository.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn_ocr_result.dart';
import 'package:cuesheet/features/hymnbook/presentation/chord_editor_screen.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_editor_screen.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_reader_screen.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymnbook_screen.dart';

import 'fixtures/sample_hymns.dart';
import 'fixtures/test_app_harness.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Search filters hymns by title, number, and lyrics', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SeededCueSheetTestApp());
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

  testWidgets('Unified Filter button filters by Proper and clears cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SeededCueSheetTestApp());
    await tester.pumpAndSettle();

    expect(find.widgetWithText(OutlinedButton, 'Filter'), findsOneWidget);

    await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hymnbook_filter_sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter_proper_Communion')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
    await tester.pumpAndSettle();

    expect(find.text('Filter (1)'), findsOneWidget);
    expect(find.byKey(const Key('active_proper_filter_chip')), findsOneWidget);
    expect(find.text('Bless the Lord, My Soul'), findsOneWidget);
    expect(find.text('One Bread, One Body'), findsOneWidget);
    expect(find.text('Holy, Holy, Holy'), findsNothing);

    await tester.tap(find.byKey(const Key('active_filters_clear_button')));
    await tester.pumpAndSettle();

    expect(find.text('Filter'), findsOneWidget);
    expect(find.text('Holy, Holy, Holy'), findsOneWidget);
  });

  testWidgets(
    'Tapping a hymn opens HymnReaderScreen with Tempo/Beats/Counts and toggles chords',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SeededCueSheetTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      expect(find.byType(HymnReaderScreen), findsOneWidget);
      expect(find.text('#104 · p. 42'), findsOneWidget);
      expect(find.text('Beat 112'), findsOneWidget);
      expect(find.text('76 BPM'), findsOneWidget);
      expect(find.text('3/4'), findsOneWidget);
      expect(find.text('Chord G'), findsOneWidget);

      // User mode (Admin OFF) starts in Lyrics mode with chords & Transpose hidden.
      expect(find.text('D/F#'), findsNothing);
      expect(find.text('Cmaj9'), findsNothing);
      expect(find.byKey(const Key('transpose_up_button')), findsNothing);
      expect(find.byKey(const Key('transpose_down_button')), findsNothing);
      expect(
        find.text('Be Thou my Vision, O Lord of my heart;'),
        findsOneWidget,
      );

      // Toggle Show Chords ON -> reveals inline chords and Transpose bar.
      await tester.tap(find.byKey(const Key('show_chords_switch')));
      await tester.pumpAndSettle();

      expect(find.text('D/F#'), findsWidgets);
      expect(find.text('Cmaj9'), findsWidgets);
      expect(find.byKey(const Key('transpose_up_button')), findsOneWidget);
      expect(find.byKey(const Key('transpose_down_button')), findsOneWidget);

      // Toggle Show Chords OFF -> hides chords and Transpose bar again.
      await tester.tap(find.byKey(const Key('show_chords_switch')));
      await tester.pumpAndSettle();

      expect(find.text('D/F#'), findsNothing);
      expect(find.text('Cmaj9'), findsNothing);
      expect(find.byKey(const Key('transpose_up_button')), findsNothing);
      expect(find.byKey(const Key('transpose_down_button')), findsNothing);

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
      await tester.pumpWidget(const SeededCueSheetTestApp());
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
        find.byKey(const Key('editor_page_number_field')),
        '222',
      );
      await tester.enterText(
        find.byKey(const Key('editor_title_field')),
        'Come, Thou Fount',
      );
      await tester.enterText(
        find.byKey(const Key('editor_author_field')),
        'Robert Robinson · NETTLETON',
      );
      await tester.enterText(
        find.byKey(const Key('editor_beats_field')),
        '045',
      );
      await tester.enterText(find.byKey(const Key('editor_tempo_field')), '84');
      final Finder countDropdown = find.byKey(
        const Key('editor_counts_dropdown'),
      );
      await tester.ensureVisible(countDropdown);
      await tester.pumpAndSettle();
      await tester.tap(countDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('3/4').last);
      await tester.pumpAndSettle();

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
      expect(find.textContaining('#105 · p. 222'), findsOneWidget);
      expect(find.text('Chord D'), findsWidgets);

      // Search matches pageNumber cleanly too.
      await tester.enterText(
        find.byKey(const Key('hymnbook_search_field')),
        '222',
      );
      await tester.pumpAndSettle();
      expect(find.text('Come, Thou Fount'), findsOneWidget);
    },
  );

  testWidgets(
    'Admin Mode can edit Tempo, Beats, Counts, and Chords on an existing hymn',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SeededCueSheetTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('edit_hymn_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('editor_beats_field')),
        '088',
      );
      await tester.enterText(find.byKey(const Key('editor_tempo_field')), '88');
      final Finder countDropdown = find.byKey(
        const Key('editor_counts_dropdown'),
      );
      await tester.ensureVisible(countDropdown);
      await tester.pumpAndSettle();
      await tester.tap(countDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('6/8').last);
      await tester.pumpAndSettle();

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
      expect(find.text('Beat 088'), findsOneWidget);
      expect(find.text('88 BPM'), findsOneWidget);
      expect(find.text('6/8'), findsOneWidget);
      expect(find.text('Chord A'), findsOneWidget);
      expect(find.text('E/G#'), findsWidgets);
      expect(find.text('Dmaj9'), findsWidgets);
    },
  );

  testWidgets(
    'Admin Mode enforces max 5 reference audio clips per hymn',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();
      final _TestAudioPickerService fakePicker = _TestAudioPickerService();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HymnbookScreen(
              controller: controller,
              isAdminMode: true,
              audioPickerService: fakePicker,
            ),
          ),
        ),
      );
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

        await tester.ensureVisible(find.byKey(const Key('scope_local_only')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scope_local_only')));
        await tester.pumpAndSettle();

        final Finder chooseFile = find.byKey(
          const Key('choose_audio_file_button'),
        );
        await tester.ensureVisible(chooseFile);
        await tester.pumpAndSettle();
        await tester.tap(chooseFile);
        await tester.pumpAndSettle();

        final Finder confirmAudio = find.byKey(
          const Key('confirm_add_audio_button'),
        );
        await tester.ensureVisible(confirmAudio);
        await tester.pumpAndSettle();
        await tester.tap(confirmAudio);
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
      await tester.pumpWidget(const SeededCueSheetTestApp());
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
      await tester.pumpWidget(const SeededCueSheetTestApp());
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
    final HymnbookController controller = createSampleHymnbookController();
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

  test('formatRecognizedHymnText cleans artifacts, extracts title, and formats verses', () {
    const String rawOcr = '''
104. Be Thou My Vision

|
1. Be Thou my   Vision, O Lord of my heart;
Naught be all else to me, save that Thou art.

Chorus
Thou my best Thought, by day or by night,
Waking or sleeping, Thy presence my light.
42
''';

    final HymnOcrResult result = formatRecognizedHymnText(rawOcr);
    expect(result.hasLyrics, isTrue);
    expect(result.suggestedNumber, '104');
    expect(result.suggestedPageNumber, '42');
    expect(result.suggestedTitle, 'Be Thou My Vision');
    expect(result.suggestedAuthorOrTune, isEmpty);
    expect(
      result.formattedVersesText,
      'Verse 1:\n'
      'Be Thou my Vision, O Lord of my heart;\n'
      'Naught be all else to me, save that Thou art.\n\n'
      'Chorus:\n'
      'Thou my best Thought, by day or by night,\n'
      'Waking or sleeping, Thy presence my light.',
    );

    final List<HymnVerse> parsed = parseHymnVerses(result.formattedVersesText);
    expect(parsed.length, 2);
    expect(parsed[0].label, 'Verse 1');
    expect(parsed[1].label, 'Chorus');
    expect(parsed[1].isChorus, isTrue);

    final HymnOcrResult empty = formatRecognizedHymnText('   \n | \n 12 \n ');
    expect(empty.hasLyrics, isFalse);
    expect(empty.status, HymnOcrStatus.emptyText);
  });

  test('reconstructTextWithLayoutBreaks preserves visual paragraph and block gaps', () {
    const List<OcrLayoutLine> layoutLines = <OcrLayoutLine>[
      OcrLayoutLine(
        text: 'Line one of first stanza',
        boundingBox: Rect.fromLTWH(40, 20, 220, 20),
        blockIndex: 0,
      ),
      // Deliberately out of order vertically + margin label on same row as line 2.
      OcrLayoutLine(
        text: 'First verse begins here',
        boundingBox: Rect.fromLTWH(76, 100, 200, 20),
        blockIndex: 0,
      ),
      OcrLayoutLine(
        text: '(a)',
        boundingBox: Rect.fromLTWH(32, 100, 28, 20),
        blockIndex: 0,
      ),
      OcrLayoutLine(
        text: 'Line two of first stanza',
        boundingBox: Rect.fromLTWH(40, 44, 220, 20),
        blockIndex: 0,
      ),
      // New block separated below.
      OcrLayoutLine(
        text: 'Ch: Sing praise to the Lord',
        boundingBox: Rect.fromLTWH(40, 168, 220, 20),
        blockIndex: 1,
      ),
      OcrLayoutLine(
        text: 'Forevermore amen',
        boundingBox: Rect.fromLTWH(40, 192, 180, 20),
        blockIndex: 1,
      ),
    ];

    final String reconstructed = reconstructTextWithLayoutBreaks(layoutLines);
    expect(
      reconstructed,
      'Line one of first stanza\n'
      'Line two of first stanza\n\n'
      '(a) First verse begins here\n\n'
      'Ch: Sing praise to the Lord\n'
      'Forevermore amen',
    );
  });

  test('formatRecognizedHymnText and parseHymnVerses split Ch:, (a)/(b)/(c), (bridge), and unlabeled stanzas', () {
    // 1. Hymn starting with Ch: before (a)/(b)/(c) and (bridge), both inline and standalone.
    const String shorthandHymn = '''
Ch: Here I am, Lord, is it I, Lord?
I have heard You calling in the night.

(a) I, the Lord of sea and sky,
I have heard my people cry.

(b)
I, the Lord of snow and rain,
I have borne my people's pain.

(bridge) You are holy, worthy is Your name
Forever You will reign.

(c) I, the Lord of wind and flame,
I will tend the poor and lame.
''';

    final HymnOcrResult shorthandResult = formatRecognizedHymnText(shorthandHymn);
    expect(shorthandResult.suggestedTitle, isEmpty);
    expect(
      shorthandResult.formattedVersesText,
      'Chorus:\n'
      'Here I am, Lord, is it I, Lord?\n'
      'I have heard You calling in the night.\n\n'
      'Verse 1:\n'
      'I, the Lord of sea and sky,\n'
      'I have heard my people cry.\n\n'
      'Verse 2:\n'
      'I, the Lord of snow and rain,\n'
      "I have borne my people's pain.\n\n"
      'Bridge:\n'
      'You are holy, worthy is Your name\n'
      'Forever You will reign.\n\n'
      'Verse 3:\n'
      'I, the Lord of wind and flame,\n'
      'I will tend the poor and lame.',
    );

    final List<HymnVerse> roundTrip = parseHymnVerses(
      shorthandResult.formattedVersesText,
    );
    expect(roundTrip.length, 5);
    expect(roundTrip[0].label, 'Chorus');
    expect(roundTrip[0].isChorus, isTrue);
    expect(roundTrip[1].label, 'Verse 1');
    expect(roundTrip[1].isChorus, isFalse);
    expect(roundTrip[2].label, 'Verse 2');
    expect(roundTrip[3].label, 'Bridge');
    expect(roundTrip[3].isChorus, isFalse);
    expect(roundTrip[4].label, 'Verse 3');

    // Also parse manual shorthand directly without running OCR formatter first.
    final List<HymnVerse> directShorthand = parseHymnVerses('''
(Ch) Praise Him in the morning
a) Let every heart rejoice
Pre-Chorus: Lift your voice
Coda: Amen and amen
Ending: Peace be with you
''');
    expect(directShorthand.map((HymnVerse v) => v.label).toList(), <String>[
      'Chorus',
      'Verse 1',
      'Pre-Chorus',
      'Coda',
      'Ending',
    ]);
    expect(directShorthand[0].isChorus, isTrue);
    expect(directShorthand[2].isChorus, isFalse);

    // 2. Single-line markers like Ch:, (a), or (bridge) must not become suggestedTitle.
    final HymnOcrResult markerFirst = formatRecognizedHymnText('''
Ch:

Sing a new song unto the Lord
Let your song be sung from mountains high

(a)

Yahweh's people dance for joy
O come before the Lord
''');
    expect(markerFirst.suggestedTitle, isEmpty);
    final List<HymnVerse> markerVerses = parseHymnVerses(
      markerFirst.formattedVersesText,
    );
    expect(markerVerses.length, 2);
    expect(markerVerses[0].label, 'Chorus');
    expect(markerVerses[0].isChorus, isTrue);
    expect(markerVerses[1].label, 'Verse 1');
    expect(markerVerses[1].isChorus, isFalse);

    // 3. Unlabeled paragraphs separated only by blank lines become Verse 1, Verse 2, Verse 3.
    const String unlabeled = '''
Amazing grace how sweet the sound
That saved a wretch like me

Twas grace that taught my heart to fear
And grace my fears relieved

Through many dangers toils and snares
I have already come
''';
    final HymnOcrResult unlabeledResult = formatRecognizedHymnText(unlabeled);
    expect(unlabeledResult.suggestedTitle, isEmpty);
    final List<HymnVerse> unlabeledVerses = parseHymnVerses(
      unlabeledResult.formattedVersesText,
    );
    expect(unlabeledVerses.length, 3);
    expect(unlabeledVerses[0].label, 'Verse 1');
    expect(unlabeledVerses[1].label, 'Verse 2');
    expect(unlabeledVerses[2].label, 'Verse 3');
  });

  test('reconstructTextWithLayoutBreaks ignores TextBlock boundaries and keeps multi-line stanzas together', () {
    // Replicate ML Kit wrapping every single line in its own TextBlock, with
    // normal line leading (~7px on 20px height, plus minor height/jitter variance)
    // inside stanzas and wider blank gaps only between Verse 1, Chorus, and Verse 2.
    final List<OcrLayoutLine> singleLineBlocks = <OcrLayoutLine>[
      // Verse 1 (4 lines, blocks 0..3)
      const OcrLayoutLine(
        text: 'Verse 1:',
        boundingBox: Rect.fromLTWH(40, 20, 90, 20),
        blockIndex: 0,
      ),
      const OcrLayoutLine(
        text: 'Be Thou my Vision O Lord of my heart',
        boundingBox: Rect.fromLTWH(40, 47, 260, 20),
        blockIndex: 1,
      ),
      const OcrLayoutLine(
        text: 'Naught be all else to me save that Thou art',
        boundingBox: Rect.fromLTWH(40, 75, 250, 19),
        blockIndex: 2,
      ),
      const OcrLayoutLine(
        text: 'Thou my best Thought by day or by night',
        boundingBox: Rect.fromLTWH(40, 101, 240, 21),
        blockIndex: 3,
      ),
      // Chorus (6 lines, blocks 4..9) separated by wider stanza gap (top 122 -> 152)
      const OcrLayoutLine(
        text: 'Chorus:',
        boundingBox: Rect.fromLTWH(40, 152, 85, 20),
        blockIndex: 4,
      ),
      const OcrLayoutLine(
        text: 'Waking or sleeping Thy presence my light',
        boundingBox: Rect.fromLTWH(40, 179, 255, 20),
        blockIndex: 5,
      ),
      const OcrLayoutLine(
        text: 'Riches I heed not nor vain empty praise',
        boundingBox: Rect.fromLTWH(40, 206, 250, 20),
        blockIndex: 6,
      ),
      const OcrLayoutLine(
        text: 'Thou mine Inheritance now and always',
        boundingBox: Rect.fromLTWH(40, 234, 245, 20),
        blockIndex: 7,
      ),
      const OcrLayoutLine(
        text: 'Thou and Thou only first in my heart',
        boundingBox: Rect.fromLTWH(40, 261, 235, 20),
        blockIndex: 8,
      ),
      const OcrLayoutLine(
        text: 'High King of Heaven my Treasure Thou art',
        boundingBox: Rect.fromLTWH(40, 288, 260, 20),
        blockIndex: 9,
      ),
      // Verse 2 (4 lines, blocks 10..13) separated by wider stanza gap (top 308 -> 338)
      const OcrLayoutLine(
        text: 'Verse 2:',
        boundingBox: Rect.fromLTWH(40, 338, 90, 20),
        blockIndex: 10,
      ),
      const OcrLayoutLine(
        text: 'High King of Heaven my victory won',
        boundingBox: Rect.fromLTWH(40, 365, 240, 20),
        blockIndex: 11,
      ),
      const OcrLayoutLine(
        text: 'May I reach Heavens joys O bright Heavens Sun',
        boundingBox: Rect.fromLTWH(40, 392, 265, 20),
        blockIndex: 12,
      ),
      const OcrLayoutLine(
        text: 'Heart of my own heart whatever befall',
        boundingBox: Rect.fromLTWH(40, 420, 235, 20),
        blockIndex: 13,
      ),
    ];

    final String reconstructed = reconstructTextWithLayoutBreaks(
      singleLineBlocks,
    );
    final HymnOcrResult formatted = formatRecognizedHymnText(reconstructed);
    expect(formatted.hasLyrics, isTrue);

    final List<HymnVerse> cards = parseHymnVerses(formatted.formattedVersesText);
    expect(cards.length, 3);

    expect(cards[0].label, 'Verse 1');
    expect(cards[0].isChorus, isFalse);
    expect(cards[0].lines, <String>[
      'Be Thou my Vision O Lord of my heart',
      'Naught be all else to me save that Thou art',
      'Thou my best Thought by day or by night',
    ]);

    expect(cards[1].label, 'Chorus');
    expect(cards[1].isChorus, isTrue);
    expect(cards[1].lines, <String>[
      'Waking or sleeping Thy presence my light',
      'Riches I heed not nor vain empty praise',
      'Thou mine Inheritance now and always',
      'Thou and Thou only first in my heart',
      'High King of Heaven my Treasure Thou art',
    ]);

    expect(cards[2].label, 'Verse 2');
    expect(cards[2].isChorus, isFalse);
    expect(cards[2].lines, <String>[
      'High King of Heaven my victory won',
      'May I reach Heavens joys O bright Heavens Sun',
      'Heart of my own heart whatever befall',
    ]);
  });

  testWidgets(
    'HymnEditorScreen scans lyrics into empty fields and supports append/replace/errors',
    (WidgetTester tester) async {
      final HymnbookController controller = HymnbookController();
      final _FakeHymnOcrService fakeOcr = _FakeHymnOcrService();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnEditorScreen(
            controller: controller,
            ocrService: fakeOcr,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder scanButton = find.byKey(const Key('scan_lyrics_button'));
      await tester.ensureVisible(scanButton);

      // 1. Scan into empty editor -> populates lyrics + suggestedTitle.
      fakeOcr.nextResult = const HymnOcrResult.success(
        rawText: 'Come Thou Fount\n\nCome Thou Fount of every blessing',
        formattedVersesText: 'Verse 1:\nCome Thou Fount of every blessing',
        suggestedTitle: 'Come Thou Fount',
      );
      await tester.tap(scanButton);
      await tester.pumpAndSettle();

      expect(find.text('Take Photo (Camera)'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);

      await tester.tap(find.byKey(const Key('scan_source_gallery')));
      await tester.pumpAndSettle();

      expect(fakeOcr.lastSource, HymnScanSource.gallery);
      final TextFormField titleField = tester.widget<TextFormField>(
        find.byKey(const Key('editor_title_field')),
      );
      final TextFormField versesField = tester.widget<TextFormField>(
        find.byKey(const Key('editor_verses_field')),
      );
      expect(titleField.controller!.text, 'Come Thou Fount');
      expect(
        versesField.controller!.text,
        'Verse 1:\nCome Thou Fount of every blessing',
      );

      // 2. Scan page 2 -> prompts Append vs Replace, and keeps existing Title.
      fakeOcr.nextResult = const HymnOcrResult.success(
        rawText: 'Here I raise my Ebenezer',
        formattedVersesText: 'Verse 2:\nHere I raise my Ebenezer',
        suggestedTitle: 'Different Heading',
      );
      await tester.ensureVisible(scanButton);
      await tester.tap(scanButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_source_camera')));
      await tester.pumpAndSettle();

      expect(find.text('Existing Lyrics Found'), findsOneWidget);
      await tester.tap(find.byKey(const Key('ocr_append_button')));
      await tester.pumpAndSettle();

      expect(titleField.controller!.text, 'Come Thou Fount');
      expect(
        versesField.controller!.text,
        'Verse 1:\nCome Thou Fount of every blessing\n\n'
        'Verse 2:\nHere I raise my Ebenezer',
      );

      // 3. Scan with Replace Lyrics.
      fakeOcr.nextResult = const HymnOcrResult.success(
        rawText: 'Replaced text',
        formattedVersesText: 'Verse 1:\nReplaced text',
      );
      await tester.ensureVisible(scanButton);
      await tester.tap(scanButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_source_gallery')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ocr_replace_button')));
      await tester.pumpAndSettle();

      expect(versesField.controller!.text, 'Verse 1:\nReplaced text');

      // 4. Cancelled picker (null) -> silent no-op.
      fakeOcr.nextResult = null;
      await tester.ensureVisible(scanButton);
      await tester.tap(scanButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_source_camera')));
      await tester.pumpAndSettle();
      expect(versesField.controller!.text, 'Verse 1:\nReplaced text');

      // 5. Empty OCR error -> displays SnackBar error message.
      fakeOcr.nextResult = const HymnOcrResult.error(
        status: HymnOcrStatus.emptyText,
        errorMessage: 'No readable lyrics were detected in that image.',
      );
      await tester.ensureVisible(scanButton);
      await tester.tap(scanButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_source_gallery')));
      await tester.pumpAndSettle();

      expect(
        find.text('No readable lyrics were detected in that image.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Number field accepts numeric & alphanumeric codes and saves cleanly',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HymnbookScreen(
              controller: controller,
              isAdminMode: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Numeric input ('42')
      await tester.tap(find.byKey(const Key('add_hymn_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('editor_number_field')),
        '42',
      );
      await tester.enterText(
        find.byKey(const Key('editor_title_field')),
        'Numeric Code Hymn',
      );
      await tester.enterText(
        find.byKey(const Key('editor_verses_field')),
        'Verse 1:\n[G]Sing praise to God.',
      );
      await tester.tap(find.byKey(const Key('appbar_save_hymn_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsNothing);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Numeric Code Hymn'), findsOneWidget);

      // 2. Alphanumeric input ('105A')
      await tester.tap(find.byKey(const Key('add_hymn_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('editor_number_field')),
        '105A',
      );
      await tester.enterText(
        find.byKey(const Key('editor_title_field')),
        'Supplement Chorus',
      );
      await tester.enterText(
        find.byKey(const Key('editor_verses_field')),
        'Verse 1:\n[D]Alphanumeric code test.',
      );
      final Finder saveBottom = find.byKey(const Key('save_hymn_button'));
      await tester.ensureVisible(saveBottom);
      await tester.pumpAndSettle();
      await tester.tap(saveBottom);
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsNothing);
      expect(find.text('105A'), findsOneWidget);
      expect(find.text('Supplement Chorus'), findsOneWidget);
    },
  );

  testWidgets(
    'Saving with missing Hymn Title scrolls to error and displays validation SnackBar',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();
      final _FakeHymnOcrService fakeOcr = _FakeHymnOcrService()
        ..nextResult = const HymnOcrResult.success(
          rawText: 'Praise the Lord all nations',
          formattedVersesText: 'Verse 1:\nPraise the Lord all nations',
        );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext _) => HymnEditorScreen(
                          controller: controller,
                          ocrService: fakeOcr,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Editor'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Editor'));
      await tester.pumpAndSettle();

      // Scan OCR text with no suggestedTitle.
      final Finder scanButton = find.byKey(const Key('scan_lyrics_button'));
      await tester.ensureVisible(scanButton);
      await tester.pumpAndSettle();
      await tester.tap(scanButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_source_gallery')));
      await tester.pumpAndSettle();

      // Scroll down to bottom Add Hymn button and tap without a Title.
      final Finder saveBottom = find.byKey(const Key('save_hymn_button'));
      await tester.ensureVisible(saveBottom);
      await tester.pumpAndSettle();
      await tester.tap(saveBottom);
      await tester.pumpAndSettle();

      // Shows clear SnackBar and scrolls back up to show Title error.
      expect(find.byType(HymnEditorScreen), findsOneWidget);
      expect(
        find.text('Please enter a Hymn Title before saving'),
        findsOneWidget,
      );
      expect(find.text('Hymn Title is required'), findsOneWidget);

      // Enter only Hymn Title (leaving Number and Author blank) and save!
      await tester.enterText(
        find.byKey(const Key('editor_title_field')),
        'Scanned Praise Hymn',
      );
      await tester.ensureVisible(saveBottom);
      await tester.pumpAndSettle();
      await tester.tap(saveBottom);
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsNothing);
      expect(
        controller.hymns.any(
          (Hymn item) =>
              item.title == 'Scanned Praise Hymn' && item.number > 510,
        ),
        isTrue,
      );
    },
  );

  test(
    'buildChordSymbol, parseChordSymbol, and diatonicQuickPicksForKey handle qualities, accidentals, and slash chords',
    () {
      const List<(String, String, String, String?)> cases =
          <(String, String, String, String?)>[
            ('G', 'G', '', null),
            ('Am', 'A', 'm', null),
            ('C#7', 'C#', '7', null),
            ('Dbmaj7', 'Db', 'maj7', null),
            ('Bbm7', 'Bb', 'm7', null),
            ('Ebsus2', 'Eb', 'sus2', null),
            ('Fsus4', 'F', 'sus4', null),
            ('Gaug', 'G', 'aug', null),
            ('F#dim', 'F#', 'dim', null),
            ('D/F#', 'D', '', 'F#'),
            ('Cm7/Bb', 'C', 'm7', 'Bb'),
          ];

      for (final (String symbol, String root, String quality, String? bass)
          in cases) {
        final ParsedChord? parsed = parseChordSymbol(symbol);
        expect(parsed, isNotNull, reason: 'Expected $symbol to parse');
        expect(parsed!.root, root);
        expect(parsed.qualitySuffix, quality);
        expect(parsed.bassNote, bass);
        expect(
          buildChordSymbol(
            root: parsed.root,
            qualitySuffix: parsed.qualitySuffix,
            bassNote: parsed.bassNote,
          ),
          symbol,
        );
      }

      expect(
        diatonicQuickPicksForKey('G'),
        <String>['G', 'Am', 'Bm', 'C', 'D', 'Em', 'D7', 'D/F#'],
      );
    },
  );

  test(
    'parseChordDocument tokenizes plain lyrics, preserves internal syllable chords, and round-trips sections',
    () {
      const String plainLyrics = '''
Verse 1:
Come, Thou Fount of every blessing,
Tune my heart to sing Thy grace.

Chorus:
Here I raise my Ebenezer;

Bridge:
Prone to wander, Lord I feel it.
''';

      final ChordDocument plainDoc = parseChordDocument(plainLyrics);
      expect(plainDoc.sections.length, 3);
      expect(plainDoc.sections[0].label, 'Verse 1');
      expect(plainDoc.sections[1].label, 'Chorus');
      expect(plainDoc.sections[1].isChorus, isTrue);
      expect(plainDoc.sections[2].label, 'Bridge');
      expect(plainDoc.sections[2].isChorus, isFalse);

      // Add chord on "Come,", replace on "heart", add on "Here".
      ChordDocument edited = plainDoc
          .withTokenChord(
            sectionIndex: 0,
            lineIndex: 0,
            tokenIndex: 0,
            chord: 'G',
          )
          .withTokenChord(
            sectionIndex: 0,
            lineIndex: 1,
            tokenIndex: 2,
            chord: 'Em7',
          )
          .withTokenChord(
            sectionIndex: 1,
            lineIndex: 0,
            tokenIndex: 0,
            chord: 'D/F#',
          );

      // Replace [Em7] with [C], then remove [D/F#].
      edited = edited
          .withTokenChord(
            sectionIndex: 0,
            lineIndex: 1,
            tokenIndex: 2,
            chord: 'C',
          )
          .withTokenChord(
            sectionIndex: 1,
            lineIndex: 0,
            tokenIndex: 0,
            chord: null,
          );

      expect(
        edited.serialize(),
        'Verse 1:\n'
        '[G]Come, Thou Fount of every blessing,\n'
        'Tune my [C]heart to sing Thy grace.\n\n'
        'Chorus:\n'
        'Here I raise my Ebenezer;\n\n'
        'Bridge:\n'
        'Prone to wander, Lord I feel it.',
      );

      // Internal syllable chords stay intact without spaces on round-trip.
      final ChordDocument midWordDoc = parseChordDocument(
        'Verse 1:\n[A]Lord God Al[D]mighty!\nwon[D]derful',
      );
      expect(
        midWordDoc.serialize(),
        'Verse 1:\n[A]Lord God Al[D]mighty!\nwon[D]derful',
      );
    },
  );

  test(
    'Editing a built-in hymn chord persists cleanly across LocalJsonHymnRepository reload',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'cuesheet_chord_persist_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final LocalJsonHymnRepository repo = LocalJsonHymnRepository(
        directoryProvider: () async => tempDir,
      );
      final HymnbookController controller = HymnbookController(
        repository: repo,
      );
      await controller.load();
      controller.addHymn(
        sampleHymns
            .firstWhere((Hymn h) => h.id == 'hymn-104')
            .copyWith(id: 'hymn-custom-104'),
      );

      final Hymn original = controller.findById('hymn-custom-104')!;
      final ChordDocument doc = parseChordDocument(
        formatHymnVerses(original.verses),
      );
      // Change "Vision," ([D/F#]) in Verse 1 line 0 token 3 to [D7].
      final ChordDocument updatedDoc = doc.withTokenChord(
        sectionIndex: 0,
        lineIndex: 0,
        tokenIndex: 3,
        chord: 'D7',
      );
      final List<HymnVerse> updatedVerses = parseHymnVerses(
        updatedDoc.serialize(),
      );
      controller.updateHymn(original.copyWith(verses: updatedVerses));
      await controller.flush();

      // Reload into a fresh controller backed by the same JSON file.
      final HymnbookController reloaded = HymnbookController(
        repository: LocalJsonHymnRepository(
          directoryProvider: () async => tempDir,
        ),
      );
      await reloaded.load();

      final Hymn persisted = reloaded.findById('hymn-custom-104')!;
      expect(
        persisted.verses.first.lines.first,
        '[G]Be Thou my [D7]Vision, O [Em7]Lord of my [Cmaj9]heart;',
      );
      // Verify adjacent mid-word chords in Verse 1 line 3 were preserved intact.
      expect(
        persisted.verses.first.lines[3],
        '[G]Waking or [Em]sleeping, Thy [C]pres[D]ence my [G]light.',
      );
    },
  );

  testWidgets(
    'Admin uses interactive Edit Chords dropdown flow on a default hymn and sees updated chord in HymnReaderScreen',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnReaderScreen(
            hymnId: 'hymn-104',
            controller: controller,
            isAdminMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open HymnEditorScreen for built-in hymn 104 ("Be Thou My Vision").
      await tester.tap(find.byKey(const Key('edit_hymn_button')));
      await tester.pumpAndSettle();

      // Open interactive ChordEditorScreen via "Edit Chords".
      final Finder editChordsBtn = find.byKey(const Key('edit_chords_button'));
      await tester.ensureVisible(editChordsBtn);
      await tester.pumpAndSettle();
      await tester.tap(editChordsBtn);
      await tester.pumpAndSettle();

      expect(find.byType(ChordEditorScreen), findsOneWidget);

      // Tap the word "Vision," in Verse 1 line 0 (token index 3).
      await tester.tap(find.byKey(const Key('chord_word_0_0_3')));
      await tester.pumpAndSettle();

      // Pre-populated from existing [D/F#] chord.
      expect(find.byKey(const Key('remove_chord_button')), findsOneWidget);
      expect(find.text('D/F#'), findsWidgets);

      // Clear Bass Note to None, choose Root "F#", and Chord Type "Minor (m)".
      final Finder bassDropdown = find.byKey(const Key('chord_bass_dropdown'));
      await tester.ensureVisible(bassDropdown);
      await tester.pumpAndSettle();
      await tester.tap(bassDropdown);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('None'),
        -120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('None').last);
      await tester.pumpAndSettle();

      final Finder rootDropdown = find.byKey(const Key('chord_root_dropdown'));
      await tester.ensureVisible(rootDropdown);
      await tester.pumpAndSettle();
      await tester.tap(rootDropdown);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('F#'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('F#').last);
      await tester.pumpAndSettle();

      final Finder qualityDropdown = find.byKey(
        const Key('chord_quality_dropdown'),
      );
      await tester.ensureVisible(qualityDropdown);
      await tester.pumpAndSettle();
      await tester.tap(qualityDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Minor (m)').last);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('chord_preview_pill')),
          matching: find.text('F#m'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('apply_chord_button')));
      await tester.pumpAndSettle();

      // Apply Chords back to HymnEditorScreen.
      await tester.tap(find.byKey(const Key('chord_editor_done_button')));
      await tester.pumpAndSettle();

      expect(find.byType(ChordEditorScreen), findsNothing);
      expect(find.byType(HymnEditorScreen), findsOneWidget);

      // Save changes and confirm HymnReaderScreen renders F#m live.
      await tester.tap(find.byKey(const Key('appbar_save_hymn_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsNothing);
      expect(find.byType(HymnReaderScreen), findsOneWidget);
      expect(
        controller.findById('hymn-104')!.verses.first.lines.first,
        '[G]Be Thou my [F#m]Vision, O [Em7]Lord of my [Cmaj9]heart;',
      );
      expect(find.text('F#m'), findsWidgets);
    },
  );

  test(
    'Transpose engine shifts major/minor keys, slash chords, mid-word chords, and complex qualities cleanly',
    () {
      // 1. Key F progression up +2 -> G (sharp spelling: D/F#, not D/Gb).
      const String fLyrics =
          'Verse 1:\n[F]Praise the [Bb]Lord, [C7]O my [Dm]soul; [Gm]sing [C/E]now.';
      expect(transposeKeyName('F', 2), 'G');
      expect(
        transposeInlineLyrics(fLyrics, 2, sourceKey: 'F'),
        'Verse 1:\n[G]Praise the [C]Lord, [D7]O my [Em]soul; [Am]sing [D/F#]now.',
      );

      // 2. Key G progression down -2 -> F, and down -4 -> Eb (flat spellings).
      const String gLyrics =
          'Verse 1:\n[G]Be Thou my [D/F#]Vision, O [Em]Lord, my [C]rock.';
      expect(transposeKeyName('G', -2), 'F');
      expect(
        transposeInlineLyrics(gLyrics, -2, sourceKey: 'G'),
        'Verse 1:\n[F]Be Thou my [C/E]Vision, O [Dm]Lord, my [Bb]rock.',
      );
      expect(transposeKeyName('G', -4), 'Eb');
      expect(
        transposeInlineLyrics(gLyrics, -4, sourceKey: 'G'),
        'Verse 1:\n[Eb]Be Thou my [Bb/D]Vision, O [Cm]Lord, my [Ab]rock.',
      );

      // 3. Mid-word syllable chords and extended/altered qualities.
      expect(
        transposeInlineLyrics(
          'Al[D]mighty! [F#m7]Rock [Bbsus4]and [Caug]light [Cmaj9]shine',
          2,
          sourceKey: 'D',
        ),
        'Al[E]mighty! [G#m7]Rock [Csus4]and [Daug]light [Dmaj9]shine',
      );

      // 4. Minor and formatted key labels.
      expect(transposeKeyName('Dm', 2), 'Em');
      expect(transposeKeyName('Em', 2), 'F#m');
      expect(transposeKeyName('F#m', -1), 'Fm');
      expect(transposeKeyName('F Major', 2), 'G Major');
      expect(transposeKeyName('D Minor', -2), 'C Minor');
      expect(transposeKeyName('Bb', 2), 'C');
    },
  );

  testWidgets(
    'HymnReaderScreen live-transposes chords up, down, and resets non-destructively',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnReaderScreen(
            hymnId: 'hymn-104',
            controller: controller,
            isAdminMode: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // User mode hides Transpose until Chords mode is turned ON.
      expect(find.byKey(const Key('transpose_key_pill')), findsNothing);
      await tester.tap(find.byKey(const Key('show_chords_switch')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('transpose_key_pill')),
          matching: find.text('Key: G'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('transpose_reset_button')), findsNothing);
      expect(find.text('D/F#'), findsWidgets);

      // Transpose up +2 -> Key: A (+2).
      await tester.tap(find.byKey(const Key('transpose_up_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('transpose_up_button')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('transpose_key_pill')),
          matching: find.text('Key: A (+2)'),
        ),
        findsOneWidget,
      );
      expect(find.text('Chord A'), findsOneWidget);
      expect(find.text('E/G#'), findsWidgets);
      expect(find.byKey(const Key('transpose_reset_button')), findsOneWidget);

      // Reset snaps back to original Key: G.
      await tester.tap(find.byKey(const Key('transpose_reset_button')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('transpose_key_pill')),
          matching: find.text('Key: G'),
        ),
        findsOneWidget,
      );
      expect(find.text('D/F#'), findsWidgets);
      expect(find.byKey(const Key('transpose_reset_button')), findsNothing);

      // Transpose down -2 -> Key: F (-2).
      await tester.tap(find.byKey(const Key('transpose_down_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('transpose_down_button')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('transpose_key_pill')),
          matching: find.text('Key: F (-2)'),
        ),
        findsOneWidget,
      );
      expect(find.text('Chord F'), findsOneWidget);
      expect(find.text('C/E'), findsWidgets);
      expect(find.text('Bbmaj9'), findsWidgets);

      // Reader transposition does not mutate stored hymn.
      expect(controller.findById('hymn-104')!.musicalKey, 'G');
    },
  );

  testWidgets(
    'ChordEditorScreen permanent transpose updates Quick Picks, lyrics, and Musical Key in HymnEditorScreen',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnEditorScreen(
            controller: controller,
            existingHymn: controller.findById('hymn-104'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder editChordsBtn = find.byKey(const Key('edit_chords_button'));
      await tester.ensureVisible(editChordsBtn);
      await tester.pumpAndSettle();
      await tester.tap(editChordsBtn);
      await tester.pumpAndSettle();

      // Transpose permanently down -2 (G -> F).
      await tester.tap(find.byKey(const Key('editor_transpose_down_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('editor_transpose_down_button')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('editor_transpose_key_pill')),
          matching: find.text('Key: F (-2)'),
        ),
        findsOneWidget,
      );
      expect(find.text('C/E'), findsWidgets);

      // Confirm Quick Picks updated to Key of F.
      await tester.tap(find.byKey(const Key('chord_word_0_0_0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quick_pick_Bb')), findsOneWidget);
      await tester.tap(find.byKey(const Key('apply_chord_button')));
      await tester.pumpAndSettle();

      // Apply Chords back to HymnEditorScreen.
      await tester.tap(find.byKey(const Key('chord_editor_done_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HymnEditorScreen), findsOneWidget);
      final TextFormField keyField = tester.widget<TextFormField>(
        find.byKey(const Key('editor_key_field')),
      );
      expect(keyField.controller!.text, 'F');

      await tester.tap(find.byKey(const Key('appbar_save_hymn_button')));
      await tester.pumpAndSettle();

      final Hymn saved = controller.findById('hymn-104')!;
      expect(saved.musicalKey, 'F');
      expect(
        saved.verses.first.lines.first,
        '[F]Be Thou my [C/E]Vision, O [Dm7]Lord of my [Bbmaj9]heart;',
      );
    },
  );

  test(
    'Hymn displayReference formats #number, pageNumber, and both cleanly',
    () {
      final Hymn both = sampleHymns.first;
      expect(both.displayReference, '#101 · p. 14');

      final Hymn onlyNumber = both.copyWith(pageNumber: '');
      expect(onlyNumber.displayReference, '#101');

      final Hymn onlyPage = both.copyWith(number: 0, clearCode: true, pageNumber: '222');
      expect(onlyPage.displayReference, 'p. 222');
      expect(onlyPage.matchesQuery('222'), isTrue);
      expect(onlyPage.matchesQuery('p. 222'), isTrue);
    },
  );

  test(
    'LocalJsonCountOptionsRepository persists custom counts across reloads and recovers on corruption',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'cuesheet_counts_repo_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final LocalJsonCountOptionsRepository repo1 =
          LocalJsonCountOptionsRepository(directoryProvider: () async => tempDir);
      expect(await repo1.loadCustomCounts(), isEmpty);

      await repo1.saveCustomCounts(const <String>['6 Count', '12/8']);

      final LocalJsonCountOptionsRepository repo2 =
          LocalJsonCountOptionsRepository(directoryProvider: () async => tempDir);
      expect(await repo2.loadCustomCounts(), const <String>['6 Count', '12/8']);
    },
  );

  testWidgets(
    'Addable Count dropdown persists custom counts, handles legacy counts, and allows optional Page No. only',
    (WidgetTester tester) async {
      final InMemoryCountOptionsRepository countRepo =
          InMemoryCountOptionsRepository();
      final HymnbookController controller = createSampleHymnbookController();

      // 1. Create a hymn with ONLY Page No. (no Hymn No., no Beats) + custom Count '12/8'.
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: HymnEditorScreen(
            key: const ValueKey<String>('editor-create-page-only'),
            controller: controller,
            countOptionsRepository: countRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('editor_page_number_field')),
        '222',
      );
      await tester.enterText(
        find.byKey(const Key('editor_title_field')),
        'Page Only Choir Song',
      );

      final Finder countDropdown = find.byKey(
        const Key('editor_counts_dropdown'),
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(countDropdown);
      await tester.pumpAndSettle();
      await tester.tap(countDropdown);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('+ Add Custom Count...'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('+ Add Custom Count...').last);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('custom_count_dialog')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('custom_count_input')),
        '12/8',
      );
      await tester.tap(find.byKey(const Key('confirm_custom_count_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('editor_verses_field')),
        'Verse 1:\n[G]Lift up your voices.',
      );
      await tester.tap(find.byKey(const Key('appbar_save_hymn_button')));
      await tester.pumpAndSettle();

      final Hymn savedPageOnly = controller.hymns.firstWhere(
        (Hymn h) => h.title == 'Page Only Choir Song',
      );
      expect(savedPageOnly.displayReference, 'p. 222');
      expect(savedPageOnly.beats, isEmpty);
      expect(savedPageOnly.counts, '12/8');
      expect(await countRepo.loadCustomCounts(), const <String>['12/8']);

      // 2. Verify '12/8' reloads into a fresh HymnEditorScreen, and a legacy
      // count value ('4-beat count-in') opens safely without assertion error.
      final Hymn legacyHymn = sampleHymns.first.copyWith(
        id: 'hymn-legacy',
        counts: '4-beat count-in',
      );
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: HymnEditorScreen(
            key: const ValueKey<String>('editor-edit-legacy'),
            controller: controller,
            existingHymn: legacyHymn,
            countOptionsRepository: countRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('4-beat count-in'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('editor_counts_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('editor_counts_dropdown')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('12/8'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('12/8').last, findsOneWidget);
    },
  );

  testWidgets(
    'Beats and Tempo use single numeric hints and preserve leading zeros like 077',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnEditorScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      final TextField beatsTextField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_beats_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField tempoTextField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_tempo_field')),
          matching: find.byType(TextField),
        ),
      );
      expect(beatsTextField.controller?.text, isEmpty);
      expect(beatsTextField.decoration?.hintText, 'e.g. 077');
      expect(beatsTextField.decoration?.hintText, isNot(contains(',')));
      expect(tempoTextField.decoration?.hintText, 'e.g. 101');
      expect(tempoTextField.decoration?.hintText, isNot(contains(',')));

      await tester.enterText(
        find.byKey(const Key('editor_title_field')),
        'Leading Zero Beats Song',
      );
      await tester.enterText(
        find.byKey(const Key('editor_beats_field')),
        '077',
      );
      await tester.enterText(
        find.byKey(const Key('editor_tempo_field')),
        '101',
      );
      await tester.enterText(
        find.byKey(const Key('editor_verses_field')),
        'Verse 1:\n[G]Sing praise.',
      );

      await tester.tap(find.byKey(const Key('appbar_save_hymn_button')));
      await tester.pumpAndSettle();

      final Hymn saved = controller.hymns.firstWhere(
        (Hymn h) => h.title == 'Leading Zero Beats Song',
      );
      expect(saved.beats, '077');
      expect(saved.tempoBpm, 101);
    },
  );

  testWidgets(
    'Admin mode starts with Chords and Transpose visible and hides both when switched to Lyrics or User mode',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnReaderScreen(
            hymnId: 'hymn-104',
            controller: controller,
            isAdminMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Admin starts with Chords ON and Transpose bar visible.
      expect(find.text('D/F#'), findsWidgets);
      expect(find.byKey(const Key('transpose_up_button')), findsOneWidget);

      // Toggling Lyrics mode hides Transpose.
      await tester.tap(find.byKey(const Key('show_chords_switch')));
      await tester.pumpAndSettle();
      expect(find.text('D/F#'), findsNothing);
      expect(find.byKey(const Key('transpose_up_button')), findsNothing);

      // Turn Chords back ON, then switch Admin OFF -> resets cleanly to Lyrics mode.
      await tester.tap(find.byKey(const Key('show_chords_switch')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('transpose_up_button')), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: HymnReaderScreen(
            hymnId: 'hymn-104',
            controller: controller,
            isAdminMode: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('D/F#'), findsNothing);
      expect(find.byKey(const Key('transpose_up_button')), findsNothing);
    },
  );

  test(
    'Hymn.fromJson and LocalJsonHymnRepository migrate legacy non-numeric beats cleanly',
    () async {
      // 1. Direct Hymn.fromJson strips non-numeric beats (`4/4`) and promotes it to `counts` if legacy.
      final Map<String, Object?> legacyUserJson = <String, Object?>{
        'id': 'hymn-user-legacy',
        'number': 701,
        'title': 'Legacy User Hymn',
        'authorOrTune': '',
        'musicalKey': 'G',
        'tempoBpm': 80,
        'beats': '4/4',
        'counts': '4-beat count-in',
        'category': 'general',
        'verses': <Map<String, Object?>>[
          <String, Object?>{
            'label': 'Verse 1',
            'lines': <String>['[G]Praise God'],
            'isChorus': false,
          },
        ],
      };
      final Hymn decodedUser = Hymn.fromJson(legacyUserJson);
      expect(decodedUser.beats, '');
      expect(decodedUser.hasBeats, isFalse);
      expect(decodedUser.counts, '4/4');

      // 2. LocalJsonHymnRepository strips legacy sample hymns while migrating
      // non-numeric `beats` cleanly on bundled seed and custom user hymns.
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'cuesheet_legacy_beats_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final Map<String, Object?> legacySampleJson = Map<String, Object?>.of(
        sampleHymns.first.toJson(),
      )
        ..remove('pageNumber')
        ..['beats'] = '4/4'
        ..['counts'] = '4-beat count-in';

      final Map<String, Object?> legacyBookHymnJson = <String, Object?>{
        ...legacyUserJson,
        'id': 'book_58',
        'number': 58,
        'pageNumber': '36',
        'title': 'People of God',
        'beats': '4/4',
        'counts': '4-beat count-in',
      };

      final Map<String, Object?> legacyUserCustomCounts = <String, Object?>{
        ...legacyUserJson,
        'id': 'hymn-user-2',
        'beats': '3/4',
        'counts': '6 Count',
      };

      final File jsonFile = File('${tempDir.path}/cuesheet_hymns.json');
      await jsonFile.writeAsString(
        jsonEncode(<Map<String, Object?>>[
          legacySampleJson,
          legacyBookHymnJson,
          legacyUserCustomCounts,
        ]),
      );

      final LocalJsonHymnRepository repo = LocalJsonHymnRepository(
        directoryProvider: () async => tempDir,
      );
      final List<Hymn> loaded = await repo.loadAll();
      expect(loaded.any((Hymn h) => h.id == 'hymn-101'), isFalse);
      final Hymn migratedBook = loaded.firstWhere(
        (Hymn h) => h.id == 'book_58',
      );
      final Hymn migratedUser = loaded.firstWhere(
        (Hymn h) => h.id == 'hymn-user-2',
      );

      expect(migratedBook.beats, '');
      expect(migratedBook.counts, '4/4');
      expect(migratedUser.beats, '');
      expect(migratedUser.counts, '6 Count');

      // Intentionally clearing beats (`''`) on a custom hymn stays `''` on reload.
      await repo.saveAll(<Hymn>[migratedUser.copyWith(beats: '')]);
      final List<Hymn> reloadedAfterClear = await repo.loadAll();
      final Hymn reloadedUser = reloadedAfterClear.firstWhere(
        (Hymn h) => h.id == 'hymn-user-2',
      );
      expect(reloadedUser.beats, '');
    },
  );

  testWidgets(
    'Legacy in-memory hymn with non-numeric beats never renders 4/4 in HymnReaderScreen or HymnEditorScreen',
    (WidgetTester tester) async {
      final Hymn legacyInMemory = sampleHymns.first.copyWith(
        id: 'hymn-legacy-mem',
        beats: '4/4',
      );
      final HymnbookController controller = HymnbookController(
        initialHymns: <Hymn>[legacyInMemory],
        repository: InMemoryHymnRepository(
          initialHymns: <Hymn>[legacyInMemory],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HymnReaderScreen(
            hymnId: 'hymn-legacy-mem',
            controller: controller,
            isAdminMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Beat 4/4'), findsNothing);

      await tester.tap(find.byKey(const Key('edit_hymn_button')));
      await tester.pumpAndSettle();

      final TextField beatsField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_beats_field')),
          matching: find.byType(TextField),
        ),
      );
      expect(beatsField.controller?.text, isEmpty);
    },
  );

  test(
    'Hymn.fromJson splits legacy comma-separated number and code values safely',
    () {
      final Map<String, Object?> legacyStringNumber = <String, Object?>{
        'id': 'hymn-comma-1',
        'number': '101, 222',
        'title': 'Comma Number Hymn',
        'authorOrTune': '',
        'musicalKey': 'G',
        'tempoBpm': 76,
        'beats': '045',
        'counts': '4 Count',
        'category': 'general',
        'verses': <Map<String, Object?>>[
          <String, Object?>{
            'label': 'Verse 1',
            'lines': <String>['[G]Sing praise'],
            'isChorus': false,
          },
        ],
      };

      final Hymn splitFromStringNumber = Hymn.fromJson(legacyStringNumber);
      expect(splitFromStringNumber.number, 101);
      expect(splitFromStringNumber.displayNumber, '101');
      expect(splitFromStringNumber.pageNumber, '222');

      // When pageNumber is already populated, keep only the first trimmed segment.
      final Hymn populatedPage = Hymn.fromJson(<String, Object?>{
        ...legacyStringNumber,
        'pageNumber': '42',
      });
      expect(populatedPage.displayNumber, '101');
      expect(populatedPage.pageNumber, '42');

      // Legacy saved `code: "105A, 222"` with blank pageNumber also splits cleanly.
      final Hymn splitFromCode = Hymn.fromJson(<String, Object?>{
        ...legacyStringNumber,
        'number': 105,
        'code': '105A, 222',
      });
      expect(splitFromCode.number, 105);
      expect(splitFromCode.displayNumber, '105A');
      expect(splitFromCode.pageNumber, '222');
    },
  );

  testWidgets(
    'Hymn No. and Page No. hints are single values with no commas and reject comma input',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnEditorScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      final TextField numberField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_number_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField pageField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_page_number_field')),
          matching: find.byType(TextField),
        ),
      );

      expect(numberField.controller?.text, isEmpty);
      expect(pageField.controller?.text, isEmpty);
      expect(numberField.decoration?.hintText, 'e.g. 101');
      expect(numberField.decoration?.hintText, isNot(contains(',')));
      expect(pageField.decoration?.hintText, 'e.g. 222');
      expect(pageField.decoration?.hintText, isNot(contains(',')));

      await tester.enterText(
        find.byKey(const Key('editor_number_field')),
        '101, 222',
      );
      await tester.enterText(
        find.byKey(const Key('editor_page_number_field')),
        '222, 14A',
      );
      await tester.pumpAndSettle();

      expect(numberField.controller?.text, isNot(contains(',')));
      expect(pageField.controller?.text, isNot(contains(',')));
    },
  );

  test(
    'formatRecognizedHymnText extracts numbered all-caps title, subtitle, bottom page number, and (a)/Ch:/(b) cards',
    () {
      const String christmasHymnOcr = '''
26. SO THIS IS CHRISTMAS
War is over if you want it (2)

(a) And so this is Christmas
And what have you done
Another year over
And a new one just begun
And so this is Christmas
I hope you have fun
The near and the dear ones
The old and the young

Ch: A very Merry Christmas
And a happy New Year

(b) And so this is Christmas
For weak and for strong
For rich and the poor ones
The world is so wrong
And so happy Christmas
For black and for white
For yellow and red ones
Let's stop all the fight

304
''';

      final OcrRecognitionResult result = formatRecognizedHymnText(
        christmasHymnOcr,
      );
      expect(result.hasLyrics, isTrue);
      expect(result.suggestedNumber, '26');
      expect(result.suggestedPageNumber, '304');
      expect(result.suggestedTitle, 'So This Is Christmas');
      expect(result.suggestedAuthorOrTune, 'War is over if you want it (2)');

      final List<HymnVerse> cards = parseHymnVerses(result.formattedLyrics);
      expect(cards.length, 3);
      expect(cards[0].label, 'Verse 1');
      expect(cards[0].lines.length, 8);
      expect(cards[0].isChorus, isFalse);
      expect(cards[1].label, 'Chorus');
      expect(cards[1].lines.length, 2);
      expect(cards[1].isChorus, isTrue);
      expect(cards[2].label, 'Verse 2');
      expect(cards[2].lines.length, 8);
      expect(cards[2].isChorus, isFalse);

      // Split header (`26.` on line 1, `SO THIS IS CHRISTMAS` on line 2) and tilted margin merge.
      const List<OcrLayoutLine> tiltedLines = <OcrLayoutLine>[
        OcrLayoutLine(
          text: '26.',
          boundingBox: Rect.fromLTWH(16, 20, 30, 22),
        ),
        OcrLayoutLine(
          text: 'SO THIS IS CHRISTMAS',
          boundingBox: Rect.fromLTWH(56, 30, 210, 22),
        ),
        OcrLayoutLine(
          text: '(a)',
          boundingBox: Rect.fromLTWH(16, 80, 28, 20),
        ),
        OcrLayoutLine(
          text: 'And so this is Christmas',
          boundingBox: Rect.fromLTWH(54, 90, 200, 20),
        ),
        OcrLayoutLine(
          text: 'And what have you done',
          boundingBox: Rect.fromLTWH(54, 115, 195, 20),
        ),
      ];
      final String reconstructed = reconstructTextWithLayoutBreaks(tiltedLines);
      final OcrRecognitionResult splitHeaderResult = formatRecognizedHymnText(
        reconstructed,
      );
      expect(splitHeaderResult.suggestedNumber, '26');
      expect(splitHeaderResult.suggestedTitle, 'So This Is Christmas');
      final List<HymnVerse> splitCards = parseHymnVerses(
        splitHeaderResult.formattedLyrics,
      );
      expect(splitCards.length, 1);
      expect(splitCards[0].label, 'Verse 1');
      expect(splitCards[0].lines, <String>[
        'And so this is Christmas',
        'And what have you done',
      ]);
    },
  );

  testWidgets(
    'HymnEditorScreen auto-fills Hymn No., Page No., Title, Author/Tune, and Lyrics after OCR scan',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();
      final _FakeHymnOcrService fakeOcr = _FakeHymnOcrService()
        ..nextResult = const OcrRecognitionResult.success(
          rawText: '26. SO THIS IS CHRISTMAS\nWar is over if you want it (2)\n304',
          formattedVersesText:
              'Verse 1:\nAnd so this is Christmas\n\nChorus:\nA very Merry Christmas',
          suggestedNumber: '26',
          suggestedPageNumber: '304',
          suggestedTitle: 'So This Is Christmas',
          suggestedAuthorOrTune: 'War is over if you want it (2)',
        );

      await tester.pumpWidget(
        MaterialApp(
          home: HymnEditorScreen(
            controller: controller,
            ocrService: fakeOcr,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder scanBtn = find.byKey(const Key('scan_lyrics_button'));
      await tester.ensureVisible(scanBtn);
      await tester.pumpAndSettle();
      await tester.tap(scanBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('scan_source_camera')));
      await tester.pumpAndSettle();

      final TextField numberField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_number_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField pageField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_page_number_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField titleField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_title_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField authorField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_author_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField versesField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_verses_field')),
          matching: find.byType(TextField),
        ),
      );

      expect(numberField.controller?.text, '26');
      expect(pageField.controller?.text, '304');
      expect(titleField.controller?.text, 'So This Is Christmas');
      expect(authorField.controller?.text, 'War is over if you want it (2)');
      expect(
        versesField.controller?.text,
        'Verse 1:\nAnd so this is Christmas\n\nChorus:\nA very Merry Christmas',
      );
    },
  );

  test(
    'parseMultiPageHymnbook keeps spanning hymns together, merges split verses, and splits mid-page new hymns',
    () {
      // 1. Single hymn spanning 2 pages: page 304 ((a), Ch:, (b)) + page 305 ((c), footer 305).
      final List<ParsedHymnDraft> spanningDrafts = parseMultiPageHymnbook(
        const <RawHymnbookPage>[
          RawHymnbookPage(
            rawText: '''
26. SO THIS IS CHRISTMAS
War is over if you want it (2)

(a) And so this is Christmas
And what have you done

Ch: A very Merry Christmas
And a happy New Year

(b) And so this is Christmas
For weak and for strong

304
''',
          ),
          RawHymnbookPage(
            rawText: '''
(c) And so this is Christmas
For black and for white

305
''',
          ),
        ],
      );

      expect(spanningDrafts.length, 1);
      final ParsedHymnDraft hymn26 = spanningDrafts.first;
      expect(hymn26.number, '26');
      expect(hymn26.pageNumber, '304');
      expect(hymn26.title, 'So This Is Christmas');
      expect(hymn26.authorOrTune, 'War is over if you want it (2)');

      final List<HymnVerse> spanningCards = parseHymnVerses(
        hymn26.formattedLyrics,
      );
      expect(
        spanningCards.map((HymnVerse v) => v.label).toList(),
        <String>['Verse 1', 'Chorus', 'Verse 2', 'Verse 3'],
      );
      expect(spanningCards[3].lines, <String>[
        'And so this is Christmas',
        'For black and for white',
      ]);

      // 2. Split verse across page break + mid-page new hymn on page 305.
      final List<ParsedHymnDraft> splitAndMidPage = parseMultiPageHymnbook(
        const <RawHymnbookPage>[
          RawHymnbookPage(
            rawText: '''
26. SO THIS IS CHRISTMAS

(a) Line 1 of verse a
Line 2 of verse a

Ch: Chorus line 1
Chorus line 2

(b) Line 1 of verse b
Line 2 of verse b

304
''',
          ),
          RawHymnbookPage(
            rawText: '''
Line 3 of verse b
Line 4 of verse b

27. JOY TO THE WORLD
(a) Joy to the world, the Lord is come
Let earth receive her King

305
''',
          ),
        ],
      );

      expect(splitAndMidPage.length, 2);
      final ParsedHymnDraft first = splitAndMidPage[0];
      final ParsedHymnDraft second = splitAndMidPage[1];

      expect(first.number, '26');
      expect(first.pageNumber, '304');
      final List<HymnVerse> firstCards = parseHymnVerses(first.formattedLyrics);
      expect(firstCards.length, 3);
      expect(firstCards[2].label, 'Verse 2');
      expect(firstCards[2].lines, <String>[
        'Line 1 of verse b',
        'Line 2 of verse b',
        'Line 3 of verse b',
        'Line 4 of verse b',
      ]);

      expect(second.number, '27');
      expect(second.pageNumber, '305');
      expect(second.title, 'Joy To The World');
      final List<HymnVerse> secondCards = parseHymnVerses(
        second.formattedLyrics,
      );
      expect(secondCards.length, 1);
      expect(secondCards[0].label, 'Verse 1');
      expect(secondCards[0].lines, <String>[
        'Joy to the world, the Lord is come',
        'Let earth receive her King',
      ]);
    },
  );

  test(
    'appendContinuationPageLyrics preserves existing verse numbering and appends (c) as Verse 3',
    () {
      const String existing = '''
Verse 1:
And so this is Christmas
And what have you done

Chorus:
A very Merry Christmas

Verse 2:
For weak and for strong
For rich and the poor ones''';

      const String page2Raw = '''
(c) For black and for white
For yellow and red ones

305
''';

      final String combined = appendContinuationPageLyrics(
        existingLyrics: existing,
        nextPageRawText: page2Raw,
      );
      final List<HymnVerse> sections = parseHymnVerses(combined);
      expect(
        sections.map((HymnVerse v) => v.label).toList(),
        <String>['Verse 1', 'Chorus', 'Verse 2', 'Verse 3'],
      );
      expect(sections[3].lines, <String>[
        'For black and for white',
        'For yellow and red ones',
      ]);
    },
  );

  testWidgets(
    'Scan Next Page appends page 2 lyrics cleanly without overwriting page 1 metadata',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();
      final _FakeHymnOcrService fakeOcr = _FakeHymnOcrService();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnEditorScreen(
            controller: controller,
            ocrService: fakeOcr,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially Scan Next Page is hidden while lyrics are empty.
      expect(find.byKey(const Key('scan_next_page_button')), findsNothing);

      // Scan Page 1.
      fakeOcr.nextResult = const OcrRecognitionResult.success(
        rawText: '26. SO THIS IS CHRISTMAS\n304',
        formattedVersesText:
            'Verse 1:\nAnd so this is Christmas\n\nVerse 2:\nFor weak and for strong',
        suggestedNumber: '26',
        suggestedPageNumber: '304',
        suggestedTitle: 'So This Is Christmas',
        suggestedAuthorOrTune: 'War is over if you want it (2)',
      );
      final Finder scanBtn = find.byKey(const Key('scan_lyrics_button'));
      await tester.ensureVisible(scanBtn);
      await tester.pumpAndSettle();
      await tester.tap(scanBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_source_gallery')));
      await tester.pumpAndSettle();

      // Now Scan Next Page button appears.
      final Finder nextPageBtn = find.byKey(
        const Key('scan_next_page_button'),
      );
      expect(nextPageBtn, findsOneWidget);

      // Scan Page 2 (which has a different footer 305 and continuation (c)).
      fakeOcr.nextResult = const OcrRecognitionResult.success(
        rawText: '(c) For black and for white\n\n305',
        formattedVersesText: 'Verse 1:\nFor black and for white',
        suggestedNumber: '99',
        suggestedPageNumber: '305',
        suggestedTitle: 'Wrong Overwrite Title',
        suggestedAuthorOrTune: 'Wrong Subtitle',
      );
      await tester.ensureVisible(nextPageBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextPageBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_source_camera')));
      await tester.pumpAndSettle();

      final TextField numberField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_number_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField pageField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_page_number_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField titleField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_title_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField authorField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_author_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField versesField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('editor_verses_field')),
          matching: find.byType(TextField),
        ),
      );

      // Page 1 metadata preserved; page 2 continuation numbered Verse 3 with footer 305 stripped.
      expect(numberField.controller?.text, '26');
      expect(pageField.controller?.text, '304');
      expect(titleField.controller?.text, 'So This Is Christmas');
      expect(authorField.controller?.text, 'War is over if you want it (2)');
      expect(
        versesField.controller?.text,
        'Verse 1:\nAnd so this is Christmas\n\n'
        'Verse 2:\nFor weak and for strong\n\n'
        'Verse 3:\nFor black and for white',
      );
    },
  );

  test(
    'Hymn.fromJson strips deprecated occasions, normalizes valid ones, and falls back legacy categories safely',
    () {
      final Map<String, Object?> legacyJson = <String, Object?>{
        'id': 'legacy-1',
        'number': 42,
        'title': 'Legacy Hymn',
        'musicalKey': 'G',
        'tempoBpm': 80,
        'beats': '045',
        'counts': '4/4',
        'category': 'general',
        'occasions': <String>[
          'Christmas',
          'Lent',
          'Good Friday',
          'Novena',
          'Maundy Thursday',
          'Holy Saturday',
          'lent',
          'Advent & Christmas',
        ],
        'verses': <Map<String, Object?>>[
          <String, Object?>{
            'label': 'Verse 1',
            'lines': <String>['Sing to the Lord'],
            'isChorus': false,
          },
        ],
      };

      final Hymn legacyHymn = Hymn.fromJson(legacyJson);
      expect(legacyHymn.category, HymnCategory.entrance);
      expect(
        legacyHymn.occasions,
        const <String>['Lent', 'Advent & Christmas'],
      );
      expect(legacyHymn.matchesQuery('advent'), isTrue);
      expect(legacyHymn.matchesQuery('christmas'), isTrue);
      expect(legacyHymn.matchesQuery('Good Friday'), isFalse);

      final Hymn missingOccasions = Hymn.fromJson(
        <String, Object?>{...legacyJson}..remove('occasions'),
      );
      expect(missingOccasions.occasions, isEmpty);

      final Hymn roundTripped = Hymn.fromJson(legacyHymn.toJson());
      expect(
        roundTripped.occasions,
        const <String>['Lent', 'Advent & Christmas'],
      );
      expect(kHymnOccasions, hasLength(9));
      expect(HymnCategory.values, hasLength(9));
    },
  );

  testWidgets(
    'Unified Filter sheet supports Propers only, Occasions only, common intersection, and Clear/Reset',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SeededCueSheetTestApp());
      await tester.pumpAndSettle();

      // 1. Open Filter sheet -> verify both sections (Propers & Occasions).
      await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hymnbook_filter_sheet')), findsOneWidget);
      expect(find.text('Filter Hymns'), findsOneWidget);
      expect(find.text('Propers'), findsOneWidget);
      expect(find.text('Occasions'), findsOneWidget);

      // Select Proper = Communion -> live button shows 2 Hymns.
      final Finder communionProper = find.byKey(
        const Key('filter_proper_Communion'),
      );
      await tester.ensureVisible(communionProper);
      await tester.tap(communionProper);
      await tester.pumpAndSettle();
      expect(find.text('Show 2 Hymns'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
      await tester.pumpAndSettle();

      expect(find.text('Filter (1)'), findsOneWidget);
      expect(find.text('Bless the Lord, My Soul'), findsOneWidget);
      expect(find.text('One Bread, One Body'), findsOneWidget);
      expect(find.text('Amazing Grace'), findsNothing);

      // 2. Open Filter sheet -> Reset Proper, select Occasion = Lent only.
      await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('filter_sheet_reset_button')));
      await tester.pumpAndSettle();

      final Finder lentOccasion = find.byKey(const Key('filter_occasion_Lent'));
      await tester.ensureVisible(lentOccasion);
      await tester.tap(lentOccasion);
      await tester.pumpAndSettle();
      expect(find.text('Show 2 Hymns'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
      await tester.pumpAndSettle();

      expect(find.text('Filter (1)'), findsOneWidget);
      expect(find.byKey(const Key('active_occasion_filter_chip')), findsOneWidget);
      expect(find.text('Bless the Lord, My Soul'), findsOneWidget);
      expect(find.text('Amazing Grace'), findsOneWidget);
      expect(find.text('One Bread, One Body'), findsNothing);

      // 3. Add Proper = Communion alongside Occasion = Lent -> ONLY common hymn!
      await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(communionProper);
      await tester.tap(communionProper);
      await tester.pumpAndSettle();
      expect(find.text('Show 1 Hymn'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
      await tester.pumpAndSettle();

      expect(find.text('Filter (2)'), findsOneWidget);
      expect(find.byKey(const Key('active_proper_filter_chip')), findsOneWidget);
      expect(find.byKey(const Key('active_occasion_filter_chip')), findsOneWidget);
      expect(find.text('Bless the Lord, My Soul'), findsOneWidget);
      expect(find.text('One Bread, One Body'), findsNothing);
      expect(find.text('Amazing Grace'), findsNothing);

      // 4. Empty intersection -> empty state + Clear Filters restores list.
      await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
      await tester.pumpAndSettle();

      final Finder entranceProper = find.byKey(
        const Key('filter_proper_Entrance'),
      );
      await tester.ensureVisible(entranceProper);
      await tester.tap(entranceProper);
      await tester.pumpAndSettle();
      expect(find.text('Show 0 Hymns'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
      await tester.pumpAndSettle();
      expect(find.text('No matching hymns'), findsOneWidget);

      await tester.tap(find.byKey(const Key('empty_clear_filters_button')));
      await tester.pumpAndSettle();
      expect(find.text('Filter'), findsOneWidget);
      expect(find.text('Holy, Holy, Holy'), findsOneWidget);

      // 5. Filter sheet Clear Filters button clears active filters immediately.
      await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(communionProper);
      await tester.tap(communionProper);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
      await tester.pumpAndSettle();
      expect(find.text('Filter (1)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter_sheet_clear_button')));
      await tester.pumpAndSettle();
      expect(find.text('Filter'), findsOneWidget);
      expect(find.text('Holy, Holy, Holy'), findsOneWidget);
    },
  );

  test(
    'Updating hymn Proper and Occasions persists cleanly across LocalJsonHymnRepository reload',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'cuesheet_occasions_persist_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final HymnbookController controller = HymnbookController(
        repository: LocalJsonHymnRepository(
          directoryProvider: () async => tempDir,
        ),
      );
      await controller.load();

      final Hymn original = controller.findById('book_58')!;
      controller.updateHymn(
        original.copyWith(
          category: HymnCategory.glory,
          occasions: const <String>['Lent', 'Easter'],
        ),
      );
      await controller.flush();

      final HymnbookController reloaded = HymnbookController(
        repository: LocalJsonHymnRepository(
          directoryProvider: () async => tempDir,
        ),
      );
      await reloaded.load();
      final Hymn persisted = reloaded.findById('book_58')!;
      expect(persisted.category, HymnCategory.glory);
      expect(persisted.occasions, const <String>['Lent', 'Easter']);
    },
  );

  testWidgets(
    'Long-press quick classify requires Admin mode and updates Proper and Occasions live',
    (WidgetTester tester) async {
      final HymnbookController controller = createSampleHymnbookController();

      bool isAdmin = false;
      StateSetter? outerSetState;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              outerSetState = setState;
              return Scaffold(
                body: HymnbookScreen(
                  controller: controller,
                  isAdminMode: isAdmin,
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Member mode (Admin OFF): long-press warns and does not open sheet.
      await tester.longPress(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      expect(
        find.text('Turn on Admin mode to classify hymn events.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('occasion_picker_sheet')), findsNothing);
      expect(controller.findById('hymn-104')?.occasions, isEmpty);

      // Dismiss SnackBar and switch to Admin ON.
      ScaffoldMessenger.of(
        tester.element(find.byType(HymnbookScreen)),
      ).hideCurrentSnackBar();
      outerSetState?.call(() {
        isAdmin = true;
      });
      await tester.pumpAndSettle();

      // 2. Admin mode (Admin ON): long-press opens sheet and updates Proper + Occasions.
      await tester.longPress(find.text('Be Thou My Vision'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('occasion_picker_sheet')), findsOneWidget);

      final Finder massProper = find.byKey(const Key('classify_proper_Mass'));
      await tester.ensureVisible(massProper);
      await tester.tap(massProper);
      await tester.pumpAndSettle();

      final Finder lentChip = find.byKey(const Key('occasion_chip_Lent'));
      await tester.ensureVisible(lentChip);
      await tester.tap(lentChip);
      await tester.pumpAndSettle();

      final Finder easterChip = find.byKey(const Key('occasion_chip_Easter'));
      await tester.ensureVisible(easterChip);
      await tester.tap(easterChip);
      await tester.pumpAndSettle();

      final Finder saveSheetButton = find.byKey(
        const Key('save_occasions_button'),
      );
      await tester.ensureVisible(saveSheetButton);
      await tester.tap(saveSheetButton);
      await tester.pumpAndSettle();

      final Hymn updated = controller.findById('hymn-104')!;
      expect(updated.category, HymnCategory.mass);
      expect(updated.occasions, const <String>['Lent', 'Easter']);

      // Verify the updated hymn is returned when filtering by Mass + Easter.
      await tester.tap(find.byKey(const Key('hymnbook_filter_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('filter_proper_Mass')));
      await tester.tap(find.byKey(const Key('filter_occasion_Easter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
      await tester.pumpAndSettle();

      expect(find.text('Be Thou My Vision'), findsOneWidget);
    },
  );

  testWidgets('HymnEditorScreen uses Proper label and saves new Occasion tags', (
    WidgetTester tester,
  ) async {
    final HymnbookController controller = createSampleHymnbookController();

    await tester.pumpWidget(
      MaterialApp(
        home: HymnEditorScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Proper'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('editor_title_field')),
      'O Come, All Ye Faithful',
    );
    await tester.enterText(
      find.byKey(const Key('editor_verses_field')),
      'Verse 1:\nO come, all ye faithful, joyful and triumphant',
    );

    final Finder adventChip = find.byKey(
      const Key('editor_occasion_Advent & Christmas'),
    );
    await tester.ensureVisible(adventChip);
    await tester.tap(adventChip);
    await tester.pumpAndSettle();

    final Finder saveButton = find.byKey(const Key('save_hymn_button'));
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final Hymn saved = controller.hymns.firstWhere(
      (Hymn h) => h.title == 'O Come, All Ye Faithful',
    );
    expect(saved.occasions, const <String>['Advent & Christmas']);
  });

  test(
    'ReaderPreferences clamps bounds cleanly and LocalJsonReaderPreferencesRepository persists across reloads',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'cuesheet_reader_prefs_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final ReaderPreferences defaults = ReaderPreferences();
      expect(defaults.fontScale, 1.0);
      expect(defaults.autoScrollSpeedLevel, 1);
      expect(defaults.speedPreset.label, 'Medium');

      ReaderPreferences stepped = defaults;
      for (int i = 0; i < 10; i++) {
        stepped = stepped.stepFontScale(1);
      }
      expect(stepped.fontScale, ReaderPreferences.maxFontScale);
      expect(stepped.canIncreaseFont, isFalse);

      for (int i = 0; i < 12; i++) {
        stepped = stepped.stepFontScale(-1);
      }
      expect(stepped.fontScale, ReaderPreferences.minFontScale);
      expect(stepped.canDecreaseFont, isFalse);

      final ReaderPreferences cycled = defaults
          .cycleSpeedLevel()
          .cycleSpeedLevel()
          .cycleSpeedLevel()
          .cycleSpeedLevel();
      expect(cycled.autoScrollSpeedLevel, 1);

      final LocalJsonReaderPreferencesRepository repo1 =
          LocalJsonReaderPreferencesRepository(
            directoryProvider: () async => tempDir,
          );
      expect(await repo1.load(), defaults);

      final ReaderPreferences custom = ReaderPreferences(
        fontScale: 1.30,
        autoScrollSpeedLevel: 3,
      );
      await repo1.save(custom);

      final LocalJsonReaderPreferencesRepository repo2 =
          LocalJsonReaderPreferencesRepository(
            directoryProvider: () async => tempDir,
          );
      expect(await repo2.load(), custom);

      // Corrupted JSON falls back cleanly to defaults.
      await File(
        '${tempDir.path}/cuesheet_reader_prefs.json',
      ).writeAsString('{broken json');
      expect(await repo2.load(), defaults);
    },
  );

  testWidgets(
    'HymnReaderScreen enables wakelock on open, toggles it, and always disables on dispose',
    (WidgetTester tester) async {
      final _FakeScreenWakeService fakeWake = _FakeScreenWakeService();
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => HymnReaderScreen(
                        hymnId: 'hymn-104',
                        controller: controller,
                        isAdminMode: false,
                        screenWakeService: fakeWake,
                        preferencesRepository:
                            InMemoryReaderPreferencesRepository(),
                      ),
                    ),
                  );
                },
                child: const Text('Open Reader'),
              ),
            ),
          ),
        ),
      );

      expect(fakeWake.enableCalls, 0);
      await tester.tap(find.text('Open Reader'));
      await tester.pumpAndSettle();

      expect(fakeWake.enableCalls, 1);
      expect(fakeWake.disableCalls, 0);
      expect(fakeWake.isEnabled, isTrue);

      final Finder wakeButton = find.byKey(
        const Key('reader_wakelock_toggle_button'),
      );
      expect(
        tester.widget<IconButton>(wakeButton).tooltip,
        'Screen Awake On',
      );

      await tester.tap(wakeButton);
      await tester.pumpAndSettle();
      expect(fakeWake.disableCalls, 1);
      expect(fakeWake.isEnabled, isFalse);
      expect(
        tester.widget<IconButton>(wakeButton).tooltip,
        'Screen Awake Off',
      );

      await tester.tap(wakeButton);
      await tester.pumpAndSettle();
      expect(fakeWake.enableCalls, 2);
      expect(fakeWake.isEnabled, isTrue);

      Navigator.of(tester.element(find.byType(HymnReaderScreen))).pop();
      await tester.pumpAndSettle();
      expect(fakeWake.disableCalls, 2);
      expect(fakeWake.isEnabled, isFalse);
    },
  );

  testWidgets(
    'HymnReaderScreen A-/A+ scales lyrics and chords proportionally, clamps bounds, and persists',
    (WidgetTester tester) async {
      final InMemoryReaderPreferencesRepository prefsRepo =
          InMemoryReaderPreferencesRepository();
      final HymnbookController controller = createSampleHymnbookController();

      await tester.pumpWidget(
        MaterialApp(
          home: HymnReaderScreen(
            hymnId: 'hymn-104',
            controller: controller,
            isAdminMode: false,
            initialShowChords: true,
            screenWakeService: _FakeScreenWakeService(),
            preferencesRepository: prefsRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('reader_font_scale_label')),
          matching: find.text('100%'),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('reader_font_scale_label')))
            .data,
        '100%',
      );

      final double baseChordFont = tester
          .widget<Text>(find.text('D/F#').first)
          .style!
          .fontSize!;
      final double baseLyricFont = tester
          .widget<Text>(find.text('Be ').first)
          .style!
          .fontSize!;

      final Finder increaseButton = find.byKey(
        const Key('reader_font_increase_button'),
      );
      final Finder decreaseButton = find.byKey(
        const Key('reader_font_decrease_button'),
      );

      // Step up twice -> 120%.
      await tester.tap(increaseButton);
      await tester.pumpAndSettle();
      await tester.tap(increaseButton);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(find.byKey(const Key('reader_font_scale_label')))
            .data,
        '120%',
      );
      final double scaledChordFont = tester
          .widget<Text>(find.text('D/F#').first)
          .style!
          .fontSize!;
      final double scaledLyricFont = tester
          .widget<Text>(find.text('Be ').first)
          .style!
          .fontSize!;
      expect(scaledChordFont, closeTo(baseChordFont * 1.2, 0.01));
      expect(scaledLyricFont, closeTo(baseLyricFont * 1.2, 0.01));

      // Clamp at 150%.
      for (int i = 0; i < 6; i++) {
        await tester.tap(increaseButton);
        await tester.pumpAndSettle();
      }
      expect(
        tester
            .widget<Text>(find.byKey(const Key('reader_font_scale_label')))
            .data,
        '150%',
      );
      final OutlinedButton maxBtn = tester.widget<OutlinedButton>(
        find.descendant(
          of: increaseButton,
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(maxBtn.onPressed, isNull);

      // Clamp at 85%.
      for (int i = 0; i < 10; i++) {
        await tester.tap(decreaseButton);
        await tester.pumpAndSettle();
      }
      expect(
        tester
            .widget<Text>(find.byKey(const Key('reader_font_scale_label')))
            .data,
        '85%',
      );
      final OutlinedButton minBtn = tester.widget<OutlinedButton>(
        find.descendant(
          of: decreaseButton,
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(minBtn.onPressed, isNull);

      // Step back to 95% and confirm persistence on reopen.
      await tester.tap(increaseButton);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('reader_font_scale_label')))
            .data,
        '95%',
      );

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: HymnReaderScreen(
            hymnId: 'hymn-101',
            controller: controller,
            isAdminMode: false,
            screenWakeService: _FakeScreenWakeService(),
            preferencesRepository: prefsRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(find.byKey(const Key('reader_font_scale_label')))
            .data,
        '95%',
      );
    },
  );

  testWidgets(
    'HymnReaderScreen Auto-Scroll advances offset, cycles and persists speed, stops at bottom, and disposes cleanly',
    (WidgetTester tester) async {
      final InMemoryReaderPreferencesRepository prefsRepo =
          InMemoryReaderPreferencesRepository();
      final _FakeScreenWakeService fakeWake = _FakeScreenWakeService();
      final Hymn longHymn = sampleHymns.first.copyWith(
        id: 'hymn-long',
        verses: <HymnVerse>[
          for (int i = 1; i <= 5; i++)
            HymnVerse(
              label: 'Verse $i',
              lines: const <String>[
                '[D]Holy, holy, [Bm7]holy! [A]Lord God Al[D]mighty!',
                '[G]Early in the [D]morn[Bm]ing our [E7]song shall rise to [A]Thee.',
                '[D]Holy, holy, [Bm7]holy! [A]Merciful and [D]mighty!',
                '[G]God in three [Bm]Per[G]sons, [A7]blessed Trini[D]ty!',
              ],
            ),
        ],
      );
      final HymnbookController controller = HymnbookController(
        initialHymns: <Hymn>[longHymn],
        repository: InMemoryHymnRepository(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => HymnReaderScreen(
                        hymnId: 'hymn-long',
                        controller: controller,
                        isAdminMode: false,
                        screenWakeService: fakeWake,
                        preferencesRepository: prefsRepo,
                      ),
                    ),
                  );
                },
                child: const Text('Launch Reader'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Launch Reader'));
      await tester.pumpAndSettle();

      // Menu is initially collapsed; tapping top-right circular button slides it open.
      final Finder menuButton = find.byKey(
        const Key('reader_autoscroll_menu_button'),
      );
      expect(menuButton, findsOneWidget);
      expect(
        find.byKey(const Key('reader_autoscroll_menu_panel')),
        findsNothing,
      );

      await tester.tap(menuButton);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reader_autoscroll_menu_panel')),
        findsOneWidget,
      );

      // Select Fast (2) inside slide-out panel and verify persistence.
      await tester.tap(find.byKey(const Key('reader_autoscroll_speed_2')));
      await tester.pumpAndSettle();
      expect((await prefsRepo.load()).autoScrollSpeedLevel, 2);

      // Start Auto-Scroll and close the slide-out panel while continuing to scroll.
      final Finder toggleButton = find.byKey(
        const Key('reader_autoscroll_toggle_button'),
      );
      await tester.tap(toggleButton);
      await tester.pump();
      expect(find.text('Pause Scroll'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reader_autoscroll_close_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const Key('reader_autoscroll_menu_panel')),
        findsNothing,
      );

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      final ScrollPosition position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      expect(position.pixels, greaterThan(10.0));
      expect(position.pixels, lessThan(position.maxScrollExtent));

      // Floating circular button stays visible at any scroll offset without scrolling up.
      expect(menuButton, findsOneWidget);
      expect(tester.getTopRight(menuButton).dy, lessThan(120.0));

      // Open menu partway down, switch speed live to Slow (0), and verify scrolling continues.
      await tester.tap(menuButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const Key('reader_autoscroll_menu_panel')),
        findsOneWidget,
      );

      final double offsetBeforeSlow = position.pixels;
      await tester.tap(find.byKey(const Key('reader_autoscroll_speed_0')));
      await tester.pump();
      expect((await prefsRepo.load()).autoScrollSpeedLevel, 0);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(position.pixels, greaterThan(offsetBeforeSlow));

      // Mid-hymn manual drag yields cleanly during drag and resumes downward after release.
      position.jumpTo(400.0);
      await tester.pump();
      expect(find.text('Pause Scroll'), findsOneWidget);

      final TestGesture dragGesture = await tester.startGesture(
        const Offset(200, 300),
      );
      await dragGesture.moveBy(const Offset(0, 120));
      await tester.pump();
      final double offsetWhileHolding = position.pixels;
      expect(offsetWhileHolding, lessThan(400.0));
      await tester.pump(const Duration(milliseconds: 400));
      // Yields while held: offset does not fight finger downward.
      expect(position.pixels, closeTo(offsetWhileHolding, 0.5));
      await dragGesture.up();
      await tester.pump(const Duration(milliseconds: 600));
      final double offsetAfterRelease = position.pixels;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(position.pixels, greaterThan(offsetAfterRelease));
      expect(find.text('Pause Scroll'), findsOneWidget);

      // Reaching the bottom parks cleanly with Auto-Scroll STILL ON (Pause Scroll shown).
      position.jumpTo(position.maxScrollExtent - 5.0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(position.pixels, closeTo(position.maxScrollExtent, 0.5));
      expect(find.text('Pause Scroll'), findsOneWidget);

      // Scrolling up after reaching the bottom automatically resumes Auto-Scroll downward.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 220),
      );
      await tester.pump(const Duration(milliseconds: 800));
      final double resumedBaseline = position.pixels;
      expect(resumedBaseline, lessThan(position.maxScrollExtent - 100.0));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(position.pixels, greaterThan(resumedBaseline));

      // Tapping Pause Scroll turns Auto-Scroll OFF and keeps it OFF on subsequent manual drags.
      await tester.tap(toggleButton);
      await tester.pump();
      expect(find.text('Start Scroll'), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 120),
      );
      await tester.pumpAndSettle();
      final double pausedOffset = position.pixels;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(position.pixels, closeTo(pausedOffset, 0.5));
      expect(find.text('Start Scroll'), findsOneWidget);

      // Turn back ON from top and pop mid-scroll to verify clean ticker & wake disposal.
      position.jumpTo(0.0);
      await tester.pump();
      await tester.tap(toggleButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Pause Scroll'), findsOneWidget);

      Navigator.of(tester.element(find.byType(HymnReaderScreen))).pop();
      await tester.pumpAndSettle();
      expect(fakeWake.disableCalls, 1);
    },
  );
}

class _FakeScreenWakeService implements ScreenWakeService {
  int enableCalls = 0;
  int disableCalls = 0;
  bool isEnabled = false;

  @override
  Future<void> enable() async {
    enableCalls++;
    isEnabled = true;
  }

  @override
  Future<void> disable() async {
    disableCalls++;
    isEnabled = false;
  }
}

class _FakeHymnOcrService implements HymnOcrService {
  HymnOcrResult? nextResult;
  HymnScanSource? lastSource;

  @override
  Future<HymnOcrResult?> scanFromSource(HymnScanSource source) async {
    lastSource = source;
    return nextResult;
  }
}

class _TestAudioPickerService implements HymnAudioPickerService {
  int _counter = 0;

  @override
  Future<AudioPickResult?> pickAudioForHymn(String hymnId) async {
    _counter++;
    return AudioPickResult.success(
      PickedAudioClip(
        fileName: 'clip_$_counter.m4a',
        localFilePath: '/app/audio/clip_$_counter.m4a',
        fileSizeBytes: 1024 * 512,
        durationLabel: '2:15',
      ),
    );
  }

  @override
  Future<void> deleteLocalAudioFile(String localFilePath) async {}
}
