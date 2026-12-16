import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/core/services/pdf_export_service.dart';
import 'package:cuesheet/core/services/pdf_preview_action_service.dart';
import 'package:cuesheet/features/hymnbook/application/hymnbook_controller.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_reader_screen.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymnbook_screen.dart';
import 'package:cuesheet/features/setlists/application/setlist_controller.dart';
import 'package:cuesheet/features/setlists/data/setlist_repository.dart';
import 'package:cuesheet/features/setlists/domain/hymn_usage_history.dart';
import 'package:cuesheet/features/setlists/domain/setlist.dart';
import 'package:cuesheet/features/setlists/domain/setlist_pdf_generator.dart';
import 'package:cuesheet/features/setlists/presentation/setlist_detail_screen.dart';
import 'package:cuesheet/features/setlists/presentation/setlist_pdf_preview_screen.dart';
import 'package:cuesheet/features/setlists/presentation/setlists_screen.dart';
import 'package:cuesheet/features/setlists/presentation/widgets/setlist_entry_picker_sheet.dart';

import 'fixtures/sample_hymns.dart';
import 'fixtures/sample_setlists.dart';
import 'fixtures/test_app_harness.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Setlists tab displays sample setlists in read-only Member mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SeededCueSheetTestApp());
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
      await tester.pumpWidget(const SeededCueSheetTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_mode_toggle')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Setlists'));
      await tester.pumpAndSettle();

      // Create a new setlist using Setlist Title + calendar Service Date picker.
      await tester.tap(find.byKey(const Key('new_setlist_button')));
      await tester.pumpAndSettle();

      expect(find.text('Occasion or Choir Group (Optional)'), findsNothing);
      expect(find.byKey(const Key('new_setlist_subtitle_field')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('new_setlist_title_field')),
        'Christmas Vigil Mass',
      );

      final DateTime defaultDate = defaultNextServiceDate();
      final int targetDay = defaultDate.day == 15 ? 20 : 15;
      final String expectedPickedDate = formatSetlistServiceDate(
        DateTime(defaultDate.year, defaultDate.month, targetDay),
      );

      await tester.tap(find.byKey(const Key('setlist_date_picker_field')));
      await tester.pumpAndSettle();

      expect(find.byType(CalendarDatePicker), findsOneWidget);
      await tester.tap(find.text('$targetDay').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text(expectedPickedDate), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_create_setlist_button')));
      await tester.pumpAndSettle();

      expect(find.text('Christmas Vigil Mass'), findsOneWidget);
      expect(find.text(expectedPickedDate), findsOneWidget);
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
      await tester.pumpWidget(const SeededCueSheetTestApp());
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
      await tester.pumpWidget(const SeededCueSheetTestApp());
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
      final HymnbookController hymnbook = createSampleHymnbookController();
      final SetlistController setlists = createSampleSetlistController();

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
    final SetlistController controller = createSampleSetlistController();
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

  test(
    'SetlistEntry.transposeSemitones supports legacy JSON, clamping, reorder preservation, and LocalJsonSetlistRepository reload',
    () async {
      final Map<String, Object?> legacyEntryJson = <String, Object?>{
        'id': 'legacy-entry-1',
        'hymnId': 'hymn-101',
        'slot': 'entrance',
      };
      final SetlistEntry legacyEntry = SetlistEntry.fromJson(legacyEntryJson);
      expect(legacyEntry.transposeSemitones, 0);

      final SetlistEntry clampedLow = SetlistEntry.fromJson(<String, Object?>{
        ...legacyEntryJson,
        'transposeSemitones': -20,
      });
      final SetlistEntry clampedHigh = SetlistEntry.fromJson(<String, Object?>{
        ...legacyEntryJson,
        'transposeSemitones': 15,
      });
      expect(clampedLow.transposeSemitones, SetlistEntry.minTransposeSemitones);
      expect(
        clampedHigh.transposeSemitones,
        SetlistEntry.maxTransposeSemitones,
      );

      final Directory tempDir = await Directory.systemTemp.createTemp(
        'cuesheet_setlist_key_persist_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final SetlistController controller1 = SetlistController(
        repository: LocalJsonSetlistRepository(
          directoryProvider: () async => tempDir,
        ),
      );
      await controller1.load();
      final ServiceSetlist created = controller1.createSetlist(
        title: 'Sunday Vigil Mass',
        serviceDate: 'Sun, Dec 20, 2026',
        subtitle: '',
      );
      controller1.addEntry(
        created.id,
        const SetlistEntry(
          id: 'entry-sun-1',
          hymnId: 'book_58',
          slot: LiturgicalSlot.entrance,
        ),
      );
      controller1.addEntry(
        created.id,
        const SetlistEntry(
          id: 'entry-sun-2',
          hymnId: 'book_59',
          slot: LiturgicalSlot.offertory,
        ),
      );

      await controller1.updateEntryTranspose(
        created.id,
        'entry-sun-1',
        -2,
      );
      // Reordering entries must preserve saved transposeSemitones on each entry.
      controller1.reorderEntry(created.id, 0, 1);
      await controller1.flush();

      final SetlistController controller2 = SetlistController(
        repository: LocalJsonSetlistRepository(
          directoryProvider: () async => tempDir,
        ),
      );
      await controller2.load();

      final ServiceSetlist reloaded = controller2.findById(created.id)!;
      expect(reloaded.entries[1].id, 'entry-sun-1');
      expect(reloaded.entries[1].transposeSemitones, -2);
      expect(reloaded.entries[0].transposeSemitones, 0);
    },
  );

  test(
    'resolveEffectiveKeyLabel handles major, minor, zero offset, and keyless hymns',
    () {
      final Hymn majorD = sampleHymns.first; // Holy, Holy, Holy (D)
      final Hymn minorEm = majorD.copyWith(musicalKey: 'Em');
      final Hymn noKey = majorD.copyWith(musicalKey: '');

      expect(resolveEffectiveKeyLabel(majorD, 0), 'D');
      expect(resolveEffectiveKeyLabel(majorD, -2), 'C (-2)');
      expect(resolveEffectiveKeyLabel(majorD, 2), 'E (+2)');
      expect(resolveEffectiveKeyLabel(minorEm, 2), 'F#m (+2)');
      expect(resolveEffectiveKeyLabel(noKey, 0), '');
      expect(resolveEffectiveKeyLabel(noKey, -2), '-2 st');
      expect(resolveEffectiveKeyLabel(noKey, 2), '+2 st');
    },
  );

  testWidgets(
    'Per-setlist saved key opens transposed, updates on Save Key, leaves Hymnbook at 0, and stays independent per setlist',
    (WidgetTester tester) async {
      final HymnbookController hymnbook = createSampleHymnbookController();
      final SetlistController setlists = SetlistController(
        repository: InMemorySetlistRepository(),
        initialSetlists: <ServiceSetlist>[
          ServiceSetlist(
            id: 'setlist-a',
            title: 'Sunday 9:00 AM Mass',
            serviceDate: 'Sun, Dec 13',
            subtitle: 'Sanctuary Choir',
            entries: const <SetlistEntry>[
              SetlistEntry(
                id: 'entry-a-1',
                hymnId: 'hymn-101', // D
                slot: LiturgicalSlot.entrance,
              ),
            ],
          ),
          ServiceSetlist(
            id: 'setlist-b',
            title: 'Wednesday Evening Mass',
            serviceDate: 'Wed, Dec 16',
            subtitle: 'Youth Choir',
            entries: const <SetlistEntry>[
              SetlistEntry(
                id: 'entry-b-1',
                hymnId: 'hymn-101', // D
                slot: LiturgicalSlot.entrance,
                transposeSemitones: -2,
              ),
            ],
          ),
        ],
      );

      // 1. Open Setlist B (saved -2 -> C): opens directly in C (-2) with Saved badge.
      await tester.pumpWidget(
        MaterialApp(
          home: SetlistDetailScreen(
            setlistId: 'setlist-b',
            setlistController: setlists,
            hymnbookController: hymnbook,
            isAdminMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('setlist_entry_key_badge_0')),
        findsOneWidget,
      );
      expect(find.text('Key: C (-2)'), findsOneWidget);

      await tester.tap(find.text('Holy, Holy, Holy'));
      await tester.pumpAndSettle();

      expect(find.text('Chord C'), findsOneWidget);
      expect(find.text('Key: C (-2)'), findsOneWidget);
      expect(
        find.byKey(const Key('reader_saved_setlist_key_badge')),
        findsOneWidget,
      );
      expect(find.text('Saved for Setlist'), findsOneWidget);

      // 2. Open Setlist A (same hymn-101 starting at 0): save +2 -> E (+2).
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: SetlistDetailScreen(
            setlistId: 'setlist-a',
            setlistController: setlists,
            hymnbookController: hymnbook,
            isAdminMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setlist_entry_key_badge_0')), findsNothing);
      await tester.tap(find.text('Holy, Holy, Holy'));
      await tester.pumpAndSettle();

      expect(find.text('Chord D'), findsOneWidget);
      expect(
        find.byKey(const Key('reader_save_setlist_key_button')),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('transpose_up_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('transpose_up_button')));
      await tester.pumpAndSettle();

      expect(find.text('Key: E (+2)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('reader_save_setlist_key_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Saved key for Sunday 9:00 AM Mass.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('reader_saved_setlist_key_badge')),
        findsOneWidget,
      );
      expect(
        setlists.findById('setlist-a')!.entries.first.transposeSemitones,
        2,
      );
      // Setlist B remains completely independent at -2.
      expect(
        setlists.findById('setlist-b')!.entries.first.transposeSemitones,
        -2,
      );

      // Pop back to Setlist A detail -> badge reflects Key: E (+2).
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('setlist_entry_key_badge_0')),
        findsOneWidget,
      );
      expect(find.text('Key: E (+2)'), findsOneWidget);

      // Reopen from Setlist A -> loads E (+2) immediately; Reset + Save Key saves 0.
      await tester.tap(find.text('Holy, Holy, Holy'));
      await tester.pumpAndSettle();
      expect(find.text('Chord E'), findsOneWidget);
      expect(find.text('Key: E (+2)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('transpose_reset_button')));
      await tester.pumpAndSettle();
      final Finder saveKeyButton = find.byKey(
        const Key('reader_save_setlist_key_button'),
      );
      expect(saveKeyButton, findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(HymnReaderScreen)),
      ).hideCurrentSnackBar();
      await tester.ensureVisible(saveKeyButton);
      await tester.pumpAndSettle();
      await tester.tap(saveKeyButton);
      await tester.pumpAndSettle();
      expect(
        setlists.findById('setlist-a')!.entries.first.transposeSemitones,
        0,
      );

      // 3. Opening hymn-101 directly from Hymnbook still starts at 0 without Setlist controls.
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Scaffold(
            body: HymnbookScreen(controller: hymnbook, isAdminMode: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Holy, Holy, Holy'));
      await tester.pumpAndSettle();

      expect(find.text('Chord D'), findsOneWidget);
      expect(find.text('Key: D'), findsOneWidget);
      expect(
        find.byKey(const Key('reader_save_setlist_key_button')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('reader_saved_setlist_key_badge')),
        findsNothing,
      );
    },
  );

  test(
    'SetlistPdfGenerator and LocalPdfExportService generate valid PDFs for Chords & Lyrics and Lyrics Only',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'cuesheet_pdf_export_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      const SetlistPdfGenerator generator = SetlistPdfGenerator();
      final ServiceSetlist setlist = sampleSetlists.first.copyWith(
        title: 'Sunday 9:00 AM Mass!',
        entries: <SetlistEntry>[
          sampleSetlists.first.entries.first.copyWith(transposeSemitones: -2),
          ...sampleSetlists.first.entries.skip(1),
        ],
      );
      final Map<String, Hymn> hymnsById = <String, Hymn>{
        for (final Hymn hymn in sampleHymns) hymn.id: hymn,
      };

      expect(
        generator.buildPdfFileName(
          setlist,
          const SetlistPdfOptions(version: SetlistPdfVersion.chordsAndLyrics),
        ),
        'Sunday_9_00_AM_Mass_Chords.pdf',
      );
      expect(
        generator.buildPdfFileName(
          setlist,
          const SetlistPdfOptions(version: SetlistPdfVersion.lyricsOnly),
        ),
        'Sunday_9_00_AM_Mass_Lyrics.pdf',
      );
      expect(
        SetlistPdfGenerator.sanitizePdfText('B♭ Major · John’s — Hymn'),
        "Bb Major | John's - Hymn",
      );

      for (final SetlistPdfVersion version in SetlistPdfVersion.values) {
        for (final bool includeCues in <bool>[true, false]) {
          final Uint8List bytes = await generator.generate(
            setlist: setlist,
            hymnsById: hymnsById,
            options: SetlistPdfOptions(
              version: version,
              includeMusicalCues: includeCues,
            ),
          );
          expect(bytes.length, greaterThan(500));
          expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
        }
      }

      final Uint8List savedBytes = await generator.generate(
        setlist: setlist,
        hymnsById: hymnsById,
        options: const SetlistPdfOptions(
          version: SetlistPdfVersion.chordsAndLyrics,
          includeMusicalCues: true,
        ),
      );
      final LocalPdfExportService exporter = LocalPdfExportService(
        directoryProvider: () async => tempDir,
      );
      final PdfExportResult saved = await exporter.savePdf(
        fileName: 'Sunday_9_00_AM_Mass_Chords.pdf',
        bytes: savedBytes,
      );

      expect(saved.fileName, 'Sunday_9_00_AM_Mass_Chords.pdf');
      expect(saved.byteLength, savedBytes.length);
      expect(
        saved.filePath,
        contains('/${LocalPdfExportService.exportsFolderName}/'),
      );
      final File written = File(saved.filePath);
      expect(await written.exists(), isTrue);
      expect(await written.readAsBytes(), savedBytes);
    },
  );

  testWidgets(
    'Member and Admin modes can download Setlist PDF, preview in-app, Forward, and Print',
    (WidgetTester tester) async {
      final HymnbookController hymnbook = createSampleHymnbookController();
      final SetlistController setlists = SetlistController(
        repository: InMemorySetlistRepository(),
        initialSetlists: <ServiceSetlist>[
          ServiceSetlist(
            id: 'setlist-empty',
            title: 'Empty Service',
            serviceDate: 'Sun, Dec 20, 2026',
            subtitle: '',
            entries: const <SetlistEntry>[],
          ),
          sampleSetlists.first,
        ],
      );
      final _SpyPdfGenerator spyGenerator = _SpyPdfGenerator();
      final _FakePdfExportService fakeExporter = _FakePdfExportService();
      final _FakePdfPreviewActionService fakeActions =
          _FakePdfPreviewActionService();

      Widget buildTestPreview(
        BuildContext context,
        Uint8List bytes,
        String fileName,
      ) {
        return Center(
          key: const Key('fake_pdf_preview_body'),
          child: Text('Previewing $fileName (${bytes.length} bytes)'),
        );
      }

      // 1. Empty setlist in Member mode warns cleanly.
      await tester.pumpWidget(
        MaterialApp(
          home: SetlistDetailScreen(
            setlistId: 'setlist-empty',
            setlistController: setlists,
            hymnbookController: hymnbook,
            isAdminMode: false,
            pdfGenerator: spyGenerator,
            pdfExportService: fakeExporter,
            pdfPreviewActionService: fakeActions,
            pdfPreviewBuilder: buildTestPreview,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('setlist_export_pdf_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Add at least one hymn before downloading a PDF.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('setlist_pdf_export_sheet')), findsNothing);

      // 2. Populated setlist in Member mode (Admin OFF) opens export sheet,
      // saves locally, and pushes SetlistPdfPreviewScreen.
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: SetlistDetailScreen(
            setlistId: 'setlist-sunday-mass',
            setlistController: setlists,
            hymnbookController: hymnbook,
            isAdminMode: false,
            pdfGenerator: spyGenerator,
            pdfExportService: fakeExporter,
            pdfPreviewActionService: fakeActions,
            pdfPreviewBuilder: buildTestPreview,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('setlist_export_pdf_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setlist_pdf_export_sheet')), findsOneWidget);
      expect(find.text('Lyrics Only'), findsOneWidget);
      expect(find.text('Chords & Lyrics'), findsOneWidget);
      expect(find.text('Download & Preview PDF'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pdf_version_lyrics_only')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pdf_include_cues_switch')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pdf_download_confirm_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('setlist_pdf_export_sheet')), findsNothing);
      expect(
        find.byKey(const Key('setlist_pdf_preview_screen')),
        findsOneWidget,
      );
      expect(spyGenerator.lastOptions?.version, SetlistPdfVersion.lyricsOnly);
      expect(spyGenerator.lastOptions?.includeMusicalCues, isFalse);
      expect(fakeExporter.savedFileNames, <String>[
        'Sunday_9_00_AM_Mass_Lyrics.pdf',
      ]);

      final Finder savedBanner = find.byKey(
        const Key('pdf_preview_saved_banner'),
      );
      expect(savedBanner, findsOneWidget);
      expect(
        find.descendant(
          of: savedBanner,
          matching: find.textContaining('Saved Sunday_9_00_AM_Mass_Lyrics.pdf'),
        ),
        findsOneWidget,
      );
      expect(find.text('Lyrics Only'), findsOneWidget);
      expect(find.byKey(const Key('fake_pdf_preview_body')), findsOneWidget);

      // 3. Tapping Forward (Share) and Print invokes PdfPreviewActionService
      // with the exact generated bytes and saved filename.
      final Uint8List generatedBytes = spyGenerator.lastGeneratedBytes!;
      await tester.tap(find.byKey(const Key('pdf_preview_share_button')));
      await tester.pumpAndSettle();

      expect(fakeActions.sharedCalls, hasLength(1));
      expect(
        fakeActions.sharedCalls.single.fileName,
        'Sunday_9_00_AM_Mass_Lyrics.pdf',
      );
      expect(fakeActions.sharedCalls.single.bytes, generatedBytes);

      await tester.tap(find.byKey(const Key('pdf_preview_print_button')));
      await tester.pumpAndSettle();

      expect(fakeActions.printedCalls, hasLength(1));
      expect(
        fakeActions.printedCalls.single.fileName,
        'Sunday_9_00_AM_Mass_Lyrics.pdf',
      );
      expect(fakeActions.printedCalls.single.bytes, generatedBytes);
    },
  );

  testWidgets(
    'SetlistPdfPreviewScreen handles missing plugin or platform errors cleanly on Forward and Print',
    (WidgetTester tester) async {
      final _FakePdfPreviewActionService failingActions =
          _FakePdfPreviewActionService(
            errorToThrow: MissingPluginException('printing not wired'),
          );

      await tester.pumpWidget(
        MaterialApp(
          home: SetlistPdfPreviewScreen(
            setlistTitle: 'Sunday 9:00 AM Mass',
            exportResult: const PdfExportResult(
              fileName: 'Sunday_9_00_AM_Mass_Chords.pdf',
              filePath: '/docs/CueSheet_PDFs/Sunday_9_00_AM_Mass_Chords.pdf',
              byteLength: 2048,
            ),
            pdfBytes: Uint8List.fromList(<int>[37, 80, 68, 70, 45]),
            options: const SetlistPdfOptions(),
            actionService: failingActions,
            previewBuilder:
                (BuildContext context, Uint8List bytes, String fileName) =>
                    const Center(child: Text('Stub PDF Preview')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chords & Lyrics'), findsOneWidget);
      expect(
        find.textContaining('Saved Sunday_9_00_AM_Mass_Chords.pdf (2 KB)'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('pdf_preview_share_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Sharing PDFs is not available on this device.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('pdf_preview_print_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Printing is not available on this device.'),
        findsOneWidget,
      );
    },
  );

  test(
    'buildHymnUsageHistory filters setlists, groups duplicate entries, parses dates, and sorts newest first',
    () {
      expect(
        parseSetlistServiceDate('Sun, Dec 20, 2026'),
        DateTime(2026, 12, 20),
      );
      expect(
        parseSetlistServiceDate('Friday, December 11, 2026'),
        DateTime(2026, 12, 11),
      );
      expect(
        parseSetlistServiceDate('Sun, Dec 13', defaultYear: 2026),
        DateTime(2026, 12, 13),
      );
      expect(parseSetlistServiceDate('2026-12-24'), DateTime(2026, 12, 24));
      expect(parseSetlistServiceDate('Feb 30, 2026'), isNull);
      expect(parseSetlistServiceDate('Weekly Practice'), isNull);
      expect(parseSetlistServiceDate('   '), isNull);

      final List<ServiceSetlist> inputSetlists = <ServiceSetlist>[
        ServiceSetlist(
          id: 'undated-newest',
          title: 'Undated Latest',
          serviceDate: 'Weekly TBD',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'u-1',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.rehearsal,
            ),
          ],
        ),
        ServiceSetlist(
          id: 'dec-20-late',
          title: 'Sunday 11:00 AM Mass',
          serviceDate: 'Sun, Dec 20, 2026',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-1',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.entrance,
              transposeSemitones: -2,
            ),
            SetlistEntry(
              id: 'e-2',
              hymnId: 'hymn-204',
              slot: LiturgicalSlot.offertory,
            ),
            SetlistEntry(
              id: 'e-3',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.recessional,
              transposeSemitones: 1,
            ),
          ],
        ),
        ServiceSetlist(
          id: 'dec-20-early',
          title: 'Sunday 9:00 AM Mass',
          serviceDate: 'Sun, Dec 20, 2026',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-4',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.entrance,
            ),
          ],
        ),
        ServiceSetlist(
          id: 'unrelated',
          title: 'Evening Vespers',
          serviceDate: 'Wed, Dec 23, 2026',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-5',
              hymnId: 'hymn-305',
              slot: LiturgicalSlot.communion,
            ),
          ],
        ),
        ServiceSetlist(
          id: 'dec-24',
          title: 'Christmas Eve Midnight Mass',
          serviceDate: 'Thu, Dec 24, 2026',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-6',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.gloria,
            ),
          ],
        ),
        ServiceSetlist(
          id: 'dec-11-legacy',
          title: 'Friday Advent Practice',
          serviceDate: 'Fri, Dec 11',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-7',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.rehearsal,
            ),
          ],
        ),
        ServiceSetlist(
          id: 'undated-older',
          title: 'Undated Older',
          serviceDate: 'Unscheduled',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'u-2',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.rehearsal,
            ),
          ],
        ),
      ];

      final List<HymnUsageRecord> history = buildHymnUsageHistory(
        hymnId: 'hymn-101',
        setlists: inputSetlists,
        defaultYear: 2026,
      );

      expect(
        history.map((HymnUsageRecord r) => r.setlist.id).toList(),
        <String>[
          'dec-24',
          'dec-20-late',
          'dec-20-early',
          'dec-11-legacy',
          'undated-newest',
          'undated-older',
        ],
      );
      expect(history[0].parsedServiceDate, DateTime(2026, 12, 24));
      expect(history[1].matchingEntries, hasLength(2));
      expect(
        history[1].matchingEntries.map((SetlistEntry e) => e.slot),
        <LiturgicalSlot>[LiturgicalSlot.entrance, LiturgicalSlot.recessional],
      );
      expect(history[3].parsedServiceDate, DateTime(2026, 12, 11));
      expect(history[4].parsedServiceDate, isNull);

      expect(
        buildHymnUsageHistory(hymnId: '', setlists: inputSetlists),
        isEmpty,
      );
      expect(
        buildHymnUsageHistory(hymnId: 'missing-id', setlists: inputSetlists),
        isEmpty,
      );
    },
  );

  testWidgets(
    'HymnReaderScreen shows empty Setlist History state for unused hymn and updates badge live',
    (WidgetTester tester) async {
      final HymnbookController hymnbook = createSampleHymnbookController();
      final SetlistController setlists = SetlistController(
        repository: InMemorySetlistRepository(),
        initialSetlists: <ServiceSetlist>[
          ServiceSetlist(
            id: 'setlist-other',
            title: 'Other Service',
            serviceDate: 'Sun, Dec 20, 2026',
            subtitle: '',
            entries: const <SetlistEntry>[
              SetlistEntry(
                id: 'other-1',
                hymnId: 'hymn-204',
                slot: LiturgicalSlot.offertory,
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HymnReaderScreen(
            hymnId: 'hymn-101',
            controller: hymnbook,
            setlistController: setlists,
            isAdminMode: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('reader_setlist_history_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('reader_setlist_history_badge')),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('reader_setlist_history_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hymn_setlist_history_sheet')),
        findsOneWidget,
      );
      expect(find.text('Setlist History'), findsOneWidget);
      expect(find.textContaining('Not used in any setlist yet'), findsOneWidget);
      expect(
        find.text("This hymn hasn't been added to any setlist yet."),
        findsOneWidget,
      );

      // Dismiss empty sheet and add a setlist entry live to confirm badge updates.
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      setlists.addEntry(
        'setlist-other',
        const SetlistEntry(
          id: 'added-live',
          hymnId: 'hymn-101',
          slot: LiturgicalSlot.entrance,
        ),
      );
      await tester.pumpAndSettle();

      final Finder badgeFinder = find.byKey(
        const Key('reader_setlist_history_badge'),
      );
      expect(badgeFinder, findsOneWidget);
      expect(
        find.descendant(of: badgeFinder, matching: find.text('1')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'HymnReaderScreen shows sorted Setlist History badge/sheet with transposed keys and opens SetlistDetailScreen on tap',
    (WidgetTester tester) async {
      final HymnbookController hymnbook = createSampleHymnbookController();
      final SetlistController setlists = SetlistController(
        repository: InMemorySetlistRepository(),
        initialSetlists: <ServiceSetlist>[
          ServiceSetlist(
            id: 'setlist-older',
            title: 'Second Sunday of Advent',
            serviceDate: 'Sun, Dec 6, 2026',
            subtitle: '',
            entries: const <SetlistEntry>[
              SetlistEntry(
                id: 'old-1',
                hymnId: 'hymn-101',
                slot: LiturgicalSlot.entrance,
                transposeSemitones: 0,
              ),
              SetlistEntry(
                id: 'old-2',
                hymnId: 'hymn-101',
                slot: LiturgicalSlot.recessional,
                transposeSemitones: -2,
              ),
            ],
          ),
          ServiceSetlist(
            id: 'setlist-unrelated',
            title: 'Midweek Prayer Service',
            serviceDate: 'Wed, Dec 9, 2026',
            subtitle: '',
            entries: const <SetlistEntry>[
              SetlistEntry(
                id: 'unrel-1',
                hymnId: 'hymn-204',
                slot: LiturgicalSlot.communion,
              ),
            ],
          ),
          ServiceSetlist(
            id: 'setlist-newer',
            title: 'Christmas Midnight Mass',
            serviceDate: 'Thu, Dec 24, 2026',
            subtitle: '',
            entries: const <SetlistEntry>[
              SetlistEntry(
                id: 'new-1',
                hymnId: 'hymn-101',
                slot: LiturgicalSlot.offertory,
                transposeSemitones: 2,
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HymnbookScreen(
              controller: hymnbook,
              setlistController: setlists,
              isAdminMode: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Holy, Holy, Holy'));
      await tester.pumpAndSettle();

      final Finder badgeFinder = find.byKey(
        const Key('reader_setlist_history_badge'),
      );
      expect(badgeFinder, findsOneWidget);
      expect(
        find.descendant(of: badgeFinder, matching: find.text('2')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('reader_setlist_history_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hymn_setlist_history_sheet')),
        findsOneWidget,
      );
      expect(find.textContaining('Used in 2 setlists'), findsOneWidget);
      expect(
        find.byKey(const Key('hymn_history_item_setlist-unrelated')),
        findsNothing,
      );

      final Finder newerItem = find.byKey(
        const Key('hymn_history_item_setlist-newer'),
      );
      final Finder olderItem = find.byKey(
        const Key('hymn_history_item_setlist-older'),
      );
      expect(newerItem, findsOneWidget);
      expect(olderItem, findsOneWidget);

      // Newest service date must sort above older service date.
      expect(
        tester.getTopLeft(newerItem).dy,
        lessThan(tester.getTopLeft(olderItem).dy),
      );

      expect(find.text('Christmas Midnight Mass'), findsOneWidget);
      expect(find.text('Thu, Dec 24, 2026'), findsOneWidget);
      expect(find.text('Second Sunday of Advent'), findsOneWidget);
      expect(find.text('Sun, Dec 6, 2026'), findsOneWidget);
      expect(find.text('2x'), findsOneWidget);
      // Holy, Holy, Holy base key is D: +2 -> E (+2), -2 -> C (-2).
      expect(find.text('Key: E (+2)'), findsOneWidget);
      expect(find.text('Key: C (-2)'), findsOneWidget);

      await tester.tap(newerItem);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hymn_setlist_history_sheet')),
        findsNothing,
      );
      expect(find.byType(SetlistDetailScreen), findsOneWidget);
      expect(find.text('Christmas Midnight Mass'), findsOneWidget);
      expect(find.text('Holy, Holy, Holy'), findsOneWidget);
    },
  );
}

class _SpyPdfGenerator extends SetlistPdfGenerator {
  SetlistPdfOptions? lastOptions;
  Uint8List? lastGeneratedBytes;

  @override
  Future<Uint8List> generate({
    required ServiceSetlist setlist,
    required Map<String, Hymn> hymnsById,
    required SetlistPdfOptions options,
  }) async {
    lastOptions = options;
    final Uint8List bytes = await super.generate(
      setlist: setlist,
      hymnsById: hymnsById,
      options: options,
    );
    lastGeneratedBytes = bytes;
    return bytes;
  }
}

class _RecordedPdfAction {
  const _RecordedPdfAction({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}

class _FakePdfPreviewActionService implements PdfPreviewActionService {
  _FakePdfPreviewActionService({this.errorToThrow});

  final Object? errorToThrow;
  final List<_RecordedPdfAction> sharedCalls = <_RecordedPdfAction>[];
  final List<_RecordedPdfAction> printedCalls = <_RecordedPdfAction>[];

  @override
  Future<void> sharePdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    sharedCalls.add(_RecordedPdfAction(bytes: bytes, fileName: fileName));
  }

  @override
  Future<void> printPdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    printedCalls.add(_RecordedPdfAction(bytes: bytes, fileName: fileName));
  }
}

class _FakePdfExportService implements PdfExportService {
  final List<String> savedFileNames = <String>[];

  @override
  Future<PdfExportResult> savePdf({
    required String fileName,
    required Uint8List bytes,
  }) async {
    savedFileNames.add(fileName);
    return PdfExportResult(
      fileName: fileName,
      filePath: '/docs/CueSheet_PDFs/$fileName',
      byteLength: bytes.length,
    );
  }
}
