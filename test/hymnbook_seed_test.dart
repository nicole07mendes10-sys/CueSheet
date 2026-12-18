import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/core/theme/app_theme.dart';
import 'package:cuesheet/features/hymnbook/application/hymnbook_controller.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_audio_service.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_repository.dart';
import 'package:cuesheet/features/hymnbook/data/hymnbook_seed_loader.dart';
import 'package:cuesheet/features/hymnbook/data/reader_preferences_repository.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_editor_screen.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_reader_screen.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymnbook_screen.dart';
import 'package:cuesheet/features/setlists/application/setlist_controller.dart';
import 'package:cuesheet/features/setlists/data/setlist_repository.dart';
import 'package:cuesheet/features/setlists/domain/setlist.dart';
import 'package:cuesheet/features/setlists/domain/setlist_pdf_generator.dart';
import 'package:cuesheet/features/setlists/presentation/setlist_detail_screen.dart';
import 'package:cuesheet/features/setlists/presentation/widgets/setlist_entry_picker_sheet.dart';

import 'fixtures/sample_hymns.dart';
import 'fixtures/sample_setlists.dart';

class _MutableFakeSeedLoader implements HymnbookSeedLoader {
  _MutableFakeSeedLoader(this.hymns);

  List<Hymn> hymns;

  @override
  Future<List<Hymn>> loadSeedHymns() async => List<Hymn>.unmodifiable(hymns);
}

class _NoOpAudioPickerService implements HymnAudioPickerService {
  @override
  Future<AudioPickResult?> pickAudioForHymn(String hymnId) async => null;

  @override
  Future<void> deleteLocalAudioFile(String localFilePath) async {}
}

class _NoOpAudioPlayerService extends HymnAudioPlayerService {
  @override
  String? get activeTrackId => null;

  @override
  bool get isPlaying => false;

  @override
  bool get isLoading => false;

  @override
  Duration get position => Duration.zero;

  @override
  Duration get duration => Duration.zero;

  @override
  String? get errorMessage => null;

  @override
  Future<void> togglePlayTrack(HymnAudioTrack track) async {}

  @override
  Future<void> seek(Duration target) async {}

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Bundled hymnbook seed asset & parser', () {
    test(
      'AssetHymnbookSeedLoader loads all 21 bundled hymns (#58-#78) from assets/data/hymnbook_seed.json',
      () async {
        const AssetHymnbookSeedLoader loader = AssetHymnbookSeedLoader();
        final List<Hymn> seeds = await loader.loadSeedHymns();

        expect(seeds.length, 21);

        final List<int> numbers = seeds
            .map((Hymn h) => h.number)
            .toList(growable: false);
        expect(numbers, List<int>.generate(21, (int i) => 58 + i));

        final List<String> ids = seeds
            .map((Hymn h) => h.id)
            .toList(growable: false);
        expect(ids.first, 'book_58');
        expect(ids.last, 'book_78');

        final Hymn first = seeds.first;
        expect(first.id, 'book_58');
        expect(first.number, 58);
        expect(first.title, 'People of God');
        expect(first.pageNumber, '36');
        expect(first.category, HymnCategory.entrance);
        expect(first.verses.length, 3);
        expect(first.tempoBpm, 0);
        expect(first.musicalKey, '');
        expect(first.beats, '');
        expect(first.counts, '');

        final Hymn rejoice = seeds.firstWhere(
          (Hymn h) => h.id == 'book_59',
        );
        expect(rejoice.title, 'Rejoice Evermore');
        expect(rejoice.pageNumber, '36');
        expect(
          rejoice.verses.any((HymnVerse verse) => verse.isChorus),
          isTrue,
        );

        final Hymn last = seeds.last;
        expect(last.id, 'book_78');
        expect(last.number, 78);
        expect(last.title, 'Your Light Oh Lord');
        expect(last.pageNumber, '46');
        expect(last.verses, isNotEmpty);

        for (final Hymn hymn in seeds) {
          expect(hymn.id.startsWith('book_'), isTrue);
          expect(hymn.title, isNotEmpty);
          expect(hymn.pageNumber, isNotEmpty);
          expect(hymn.verses, isNotEmpty);
        }
      },
    );

    test(
      'parseSeedHymnsJson supports optional cues, alphanumeric hymnNumber, flat array, and malformed JSON',
      () {
        final String richSeedJson = jsonEncode(<String, Object?>{
          'version': 2,
          'hymns': <Object?>[
            <String, Object?>{
              'id': 'book_78a',
              'hymnNumber': '78A',
              'title': 'Sample Rich Hymn',
              'category': 'Offertory',
              'pageNumber': '47',
              'authorOrTune': 'Choir Tune',
              'beat': '077',
              'tempo': 96,
              'count': '4',
              'musicalKey': 'D',
              'occasions': <String>['Advent & Christmas', 'DeprecatedTag'],
              'lyrics': 'Verse 1:\n[D]Sing praise to God',
            },
            <String, Object?>{
              'id': '',
              'title': 'Missing ID',
              'lyrics': 'Should skip',
            },
          ],
        });

        final List<Hymn> rich = AssetHymnbookSeedLoader.parseSeedHymnsJson(
          richSeedJson,
        );
        expect(rich.length, 1);
        final Hymn hymn = rich.first;
        expect(hymn.id, 'book_78a');
        expect(hymn.number, 78);
        expect(hymn.code, '78A');
        expect(hymn.pageNumber, '47');
        expect(hymn.authorOrTune, 'Choir Tune');
        expect(hymn.beats, '077');
        expect(hymn.tempoBpm, 96);
        expect(hymn.counts, '4 Count');
        expect(hymn.musicalKey, 'D');
        expect(hymn.category, HymnCategory.offertory);
        expect(hymn.occasions, const <String>['Advent & Christmas']);
        expect(hymn.verses.single.lines.single, '[D]Sing praise to God');

        // Flat array root is also supported cleanly.
        final String flatArrayJson = jsonEncode(<Object?>[
          <String, Object?>{
            'id': 'book_99',
            'hymnNumber': '99',
            'title': 'Flat Array Hymn',
            'category': 'Communion',
            'pageNumber': '88',
            'tempoBpm': '72',
            'beats': 'invalid-non-numeric',
            'counts': '6/8',
            'lyrics': 'Peace I leave with you.',
          },
        ]);
        final List<Hymn> flat = AssetHymnbookSeedLoader.parseSeedHymnsJson(
          flatArrayJson,
        );
        expect(flat.length, 1);
        expect(flat.first.tempoBpm, 72);
        expect(flat.first.beats, '');
        expect(flat.first.counts, '6/8');

        // Corrupted or non-matching JSON returns empty safely.
        expect(
          AssetHymnbookSeedLoader.parseSeedHymnsJson('{not valid json'),
          isEmpty,
        );
        expect(
          AssetHymnbookSeedLoader.parseSeedHymnsJson('{}'),
          isEmpty,
        );
      },
    );
  });

  group('Non-destructive startup merge & persistence', () {
    test(
      'Repository merges bundled seeds without duplicates, preserves Admin edits on reload/expansion, and keeps custom hymns',
      () async {
        final Directory tempDir = await Directory.systemTemp.createTemp(
          'cuesheet_seed_merge_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final List<Hymn> initialSeeds =
            await const AssetHymnbookSeedLoader().loadSeedHymns();
        final _MutableFakeSeedLoader seedLoader = _MutableFakeSeedLoader(
          initialSeeds,
        );

        // Fresh startup loads ONLY the 21 bundled seeds (zero legacy sample hymns).
        final HymnbookController controller1 = HymnbookController(
          repository: LocalJsonHymnRepository(
            directoryProvider: () async => tempDir,
            seedLoader: seedLoader,
          ),
        );
        await controller1.load();
        final int baselineCount = initialSeeds.length;
        expect(controller1.hymns.length, 21);
        expect(controller1.hymns.length, baselineCount);
        for (final String legacyId in legacySampleHymnIds) {
          expect(controller1.findById(legacyId), isNull);
        }

        // Verify an unedited bundled seed retains optional unset cues across disk save/reload.
        final Hymn? initial59 = controller1.findById('book_59');
        expect(initial59, isNotNull);
        expect(initial59!.tempoBpm, 0);
        expect(initial59.musicalKey, '');

        // Second launch with unchanged seed must not create duplicates.
        final HymnbookController controller2 = HymnbookController(
          repository: LocalJsonHymnRepository(
            directoryProvider: () async => tempDir,
            seedLoader: seedLoader,
          ),
        );
        await controller2.load();
        expect(controller2.hymns.length, baselineCount);

        // Admin edits bundled #58 and adds a custom non-book hymn.
        final Hymn edited58 = controller2.findById('book_58')!.copyWith(
          musicalKey: 'D',
          tempoBpm: 92,
          beats: '045',
          counts: '4 Count',
          verses: const <HymnVerse>[
            HymnVerse(
              label: 'Verse 1',
              lines: <String>['[D]People of God [A]ring out your joy (3)'],
            ),
          ],
        );
        controller2.updateHymn(edited58);

        final Hymn customHymn = Hymn(
          id: 'hymn-custom-901',
          number: 901,
          pageNumber: '412',
          title: 'Custom Parish Anthem',
          authorOrTune: 'Parish Choir',
          musicalKey: 'G',
          tempoBpm: 84,
          beats: '077',
          counts: '4/4',
          category: HymnCategory.recessional,
          verses: const <HymnVerse>[
            HymnVerse(
              label: 'Verse 1',
              lines: <String>['[G]Go forth in peace and joy.'],
            ),
          ],
        );
        controller2.addHymn(customHymn);
        await controller2.flush();

        // Simulate future seed catalog update: updated unedited book_58 + new book_79.
        final Hymn expandedSeed79 = Hymn(
          id: 'book_79',
          number: 79,
          pageNumber: '47',
          title: 'Holy Is His Name',
          authorOrTune: '',
          musicalKey: '',
          tempoBpm: 0,
          beats: '',
          counts: '',
          category: HymnCategory.entrance,
          verses: const <HymnVerse>[
            HymnVerse(
              label: 'Verse 1',
              lines: <String>['My soul proclaims the greatness of the Lord.'],
            ),
          ],
        );
        seedLoader.hymns = <Hymn>[...initialSeeds, expandedSeed79];

        // Third launch merges only book_79 while preserving Admin edits & custom hymn.
        final HymnbookController controller3 = HymnbookController(
          repository: LocalJsonHymnRepository(
            directoryProvider: () async => tempDir,
            seedLoader: seedLoader,
          ),
        );
        await controller3.load();

        expect(controller3.hymns.length, baselineCount + 2);

        final Hymn? reloaded58 = controller3.findById('book_58');
        expect(reloaded58, isNotNull);
        expect(reloaded58!.musicalKey, 'D');
        expect(reloaded58.tempoBpm, 92);
        expect(reloaded58.beats, '045');
        expect(reloaded58.counts, '4 Count');
        expect(
          reloaded58.verses.first.lines.first,
          '[D]People of God [A]ring out your joy (3)',
        );

        final Hymn? reloaded59 = controller3.findById('book_59');
        expect(reloaded59, isNotNull);
        expect(reloaded59!.tempoBpm, 0);
        expect(reloaded59.musicalKey, '');

        final Hymn? reloadedCustom = controller3.findById('hymn-custom-901');
        expect(reloadedCustom, isNotNull);
        expect(reloadedCustom!.title, 'Custom Parish Anthem');

        final Hymn? reloaded79 = controller3.findById('book_79');
        expect(reloaded79, isNotNull);
        expect(reloaded79!.title, 'Holy Is His Name');
        expect(reloaded79.pageNumber, '47');
      },
    );

    test(
      'LocalJsonHymnRepository removes stored legacy sample hymns while preserving edited book_* entries and custom UI hymns',
      () async {
        final Directory tempDir = await Directory.systemTemp.createTemp(
          'cuesheet_legacy_hymn_cleanup_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final List<Hymn> initialSeeds =
            await const AssetHymnbookSeedLoader().loadSeedHymns();
        final Hymn edited58 = initialSeeds.first.copyWith(
          musicalKey: 'E',
          tempoBpm: 94,
          beats: '045',
          counts: '4 Count',
          verses: const <HymnVerse>[
            HymnVerse(
              label: 'Verse 1',
              lines: <String>['[E]People of God [B]ring out your joy (3)'],
            ),
          ],
        );
        final Hymn customHymn = Hymn(
          id: 'hymn-custom-902',
          number: 902,
          pageNumber: '510',
          title: 'User Created Choir Hymn',
          authorOrTune: 'Local Organist',
          musicalKey: 'C',
          tempoBpm: 80,
          beats: '012',
          counts: '4/4',
          category: HymnCategory.communion,
          verses: const <HymnVerse>[
            HymnVerse(
              label: 'Verse 1',
              lines: <String>['[C]Taste and see the goodness of the Lord.'],
            ),
          ],
        );

        final File jsonFile = File('${tempDir.path}/cuesheet_hymns.json');
        await jsonFile.writeAsString(
          jsonEncode(<Map<String, Object?>>[
            for (final Hymn sample in sampleHymns) sample.toJson(),
            edited58.toJson(),
            customHymn.toJson(),
          ]),
        );

        final LocalJsonHymnRepository repo = LocalJsonHymnRepository(
          directoryProvider: () async => tempDir,
        );
        final List<Hymn> loaded = await repo.loadAll();

        // Only the 21 bundled seeds + 1 custom hymn remain (zero legacy samples).
        expect(loaded.length, initialSeeds.length + 1);
        for (final String legacyId in legacySampleHymnIds) {
          expect(loaded.any((Hymn h) => h.id == legacyId), isFalse);
        }

        final Hymn loaded58 = loaded.firstWhere((Hymn h) => h.id == 'book_58');
        expect(loaded58.musicalKey, 'E');
        expect(loaded58.tempoBpm, 94);
        expect(loaded58.beats, '045');
        expect(loaded58.counts, '4 Count');
        expect(
          loaded58.verses.first.lines.first,
          '[E]People of God [B]ring out your joy (3)',
        );

        final Hymn loadedCustom = loaded.firstWhere(
          (Hymn h) => h.id == 'hymn-custom-902',
        );
        expect(loadedCustom.title, 'User Created Choir Hymn');

        // Confirm cleaned catalog was persisted back to disk.
        final String persistedRaw = await jsonFile.readAsString();
        expect(persistedRaw, isNot(contains('hymn-101')));
        expect(persistedRaw, isNot(contains('hymn-104')));
        expect(persistedRaw, contains('hymn-custom-902'));
        expect(persistedRaw, contains('book_78'));
      },
    );

    test(
      'LocalJsonSetlistRepository cleans legacy sample setlists and broken sample hymn references while preserving user setlists',
      () async {
        final Directory tempDir = await Directory.systemTemp.createTemp(
          'cuesheet_legacy_setlist_cleanup_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final ServiceSetlist userMixedSetlist = ServiceSetlist(
          id: 'setlist-user-1',
          title: 'Parish Easter Mass',
          serviceDate: 'Sun, Apr 12, 2026',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-ghost',
              hymnId: 'hymn-101',
              slot: LiturgicalSlot.entrance,
            ),
            SetlistEntry(
              id: 'e-valid',
              hymnId: 'book_58',
              slot: LiturgicalSlot.offertory,
            ),
          ],
        );
        final ServiceSetlist userOnlyLegacyEntriesSetlist = ServiceSetlist(
          id: 'setlist-user-2',
          title: 'Custom Youth Lineup',
          serviceDate: 'Wed, Apr 15, 2026',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-ghost-only',
              hymnId: 'hymn-104',
              slot: LiturgicalSlot.entrance,
            ),
          ],
        );

        final File setlistFile = File('${tempDir.path}/cuesheet_setlists.json');
        await setlistFile.writeAsString(
          jsonEncode(<Map<String, Object?>>[
            for (final ServiceSetlist legacy in sampleSetlists) legacy.toJson(),
            userMixedSetlist.toJson(),
            userOnlyLegacyEntriesSetlist.toJson(),
          ]),
        );

        final LocalJsonSetlistRepository setlistRepo =
            LocalJsonSetlistRepository(directoryProvider: () async => tempDir);
        final List<ServiceSetlist> loaded = await setlistRepo.loadAll();

        expect(loaded.length, 2);
        expect(
          loaded.any((ServiceSetlist s) => s.id == 'setlist-sunday-mass'),
          isFalse,
        );
        expect(
          loaded.any((ServiceSetlist s) => s.id == 'setlist-friday-rehearsal'),
          isFalse,
        );

        final ServiceSetlist keptMixed = loaded.firstWhere(
          (ServiceSetlist s) => s.id == 'setlist-user-1',
        );
        expect(keptMixed.entries.length, 1);
        expect(keptMixed.entries.single.hymnId, 'book_58');

        final ServiceSetlist keptCustomEmpty = loaded.firstWhere(
          (ServiceSetlist s) => s.id == 'setlist-user-2',
        );
        expect(keptCustomEmpty.title, 'Custom Youth Lineup');
        expect(keptCustomEmpty.entries, isEmpty);

        final String persistedRaw = await setlistFile.readAsString();
        expect(persistedRaw, isNot(contains('setlist-sunday-mass')));
        expect(persistedRaw, isNot(contains('hymn-101')));
        expect(persistedRaw, isNot(contains('hymn-104')));
      },
    );
  });

  group('Bundled seed UI rendering, search, edit & custom add', () {
    testWidgets(
      'HymnbookScreen displays and searches bundled seeds cleanly and allows optional-cue editing and adding custom hymns',
      (WidgetTester tester) async {
        final List<Hymn> bundledSeeds =
            await tester.runAsync(
              () => const AssetHymnbookSeedLoader().loadSeedHymns(),
            ) ??
            const <Hymn>[];
        expect(bundledSeeds.length, 21);

        final HymnbookController controller = HymnbookController(
          initialHymns: bundledSeeds,
          repository: InMemoryHymnRepository(initialHymns: bundledSeeds),
        );
        await controller.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: HymnbookScreen(
                controller: controller,
                isAdminMode: true,
                audioPickerService: _NoOpAudioPickerService(),
                audioPlayerService: _NoOpAudioPlayerService(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Seed #58 appears cleanly at top of list with no "0 BPM" or empty "Chord " pill.
        expect(find.text('People of God'), findsOneWidget);
        expect(find.textContaining('#58 · p. 36'), findsOneWidget);
        expect(find.textContaining('0 BPM'), findsNothing);
        expect(find.text('Chord '), findsNothing);

        // Search works by page number, lyrics, and bottom-of-list seed title.
        final Finder searchField = find.byKey(const Key('hymnbook_search_field'));
        await tester.enterText(searchField, '36');
        await tester.pumpAndSettle();
        expect(find.text('People of God'), findsOneWidget);
        expect(find.text('Rejoice Evermore'), findsOneWidget);

        await tester.enterText(searchField, 'light oh lord');
        await tester.pumpAndSettle();
        expect(find.text('Your Light Oh Lord'), findsOneWidget);

        // Open #58 and verify HymnReaderScreen hides unset Tempo/Chord pills cleanly.
        await tester.enterText(searchField, '58');
        await tester.pumpAndSettle();
        await tester.tap(find.text('People of God'));
        await tester.pumpAndSettle();

        expect(find.byType(HymnReaderScreen), findsOneWidget);
        expect(find.textContaining('0 BPM'), findsNothing);

        // Open Admin Editor on #58 and confirm unset optional Tempo/Chord fields start blank.
        await tester.tap(find.byKey(const Key('edit_hymn_button')));
        await tester.pumpAndSettle();
        expect(find.byType(HymnEditorScreen), findsOneWidget);

        final TextFormField tempoField = tester.widget<TextFormField>(
          find.byKey(const Key('editor_tempo_field')),
        );
        final TextFormField keyField = tester.widget<TextFormField>(
          find.byKey(const Key('editor_key_field')),
        );
        expect(tempoField.controller?.text, '');
        expect(keyField.controller?.text, '');

        // Save #58 without adding Tempo or Chord -> optional cues must not block saving.
        final Finder editSaveButton = find.byKey(const Key('save_hymn_button'));
        await tester.ensureVisible(editSaveButton);
        await tester.pumpAndSettle();
        await tester.tap(editSaveButton);
        await tester.pumpAndSettle();
        expect(find.byType(HymnReaderScreen), findsOneWidget);

        // Return to HymnbookScreen, clear search, and add a custom non-book hymn.
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.enterText(searchField, '');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_hymn_button')));
        await tester.pumpAndSettle();
        expect(find.byType(HymnEditorScreen), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('editor_number_field')),
          '801',
        );
        await tester.enterText(
          find.byKey(const Key('editor_page_number_field')),
          '500',
        );
        await tester.enterText(
          find.byKey(const Key('editor_title_field')),
          'Custom Fellowship Hymn',
        );
        await tester.enterText(
          find.byKey(const Key('editor_verses_field')),
          'Verse 1:\nWalk in the light of the Lord.',
        );

        final Finder createSaveButton = find.byKey(
          const Key('save_hymn_button'),
        );
        await tester.ensureVisible(createSaveButton);
        await tester.pumpAndSettle();
        await tester.tap(createSaveButton);
        await tester.pumpAndSettle();
        expect(find.byType(HymnEditorScreen), findsNothing);

        await tester.enterText(searchField, '801');
        await tester.pumpAndSettle();
        expect(find.text('Custom Fellowship Hymn'), findsOneWidget);
        expect(
          controller.hymns.any(
            (Hymn h) => !h.id.startsWith('book_') && h.number == 801,
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'HymnReaderScreen starts in Key: Not set cleanly when seed hymn has no musicalKey',
      (WidgetTester tester) async {
        final List<Hymn> seeds =
            await tester.runAsync(
              () => const AssetHymnbookSeedLoader().loadSeedHymns(),
            ) ??
            const <Hymn>[];
        expect(seeds, isNotEmpty);
        final HymnbookController controller = HymnbookController(
          initialHymns: seeds,
          repository: InMemoryHymnRepository(initialHymns: seeds),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: HymnReaderScreen(
              hymnId: 'book_58',
              controller: controller,
              isAdminMode: true,
              preferencesRepository: InMemoryReaderPreferencesRepository(),
              audioPickerService: _NoOpAudioPickerService(),
              audioPlayerService: _NoOpAudioPlayerService(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Key: Not set'), findsOneWidget);
        expect(find.textContaining('0 BPM'), findsNothing);
      },
    );

    testWidgets(
      'Lyrics-only seed hymns render cleanly at 360px phone width across SetlistEntryPickerSheet, SetlistDetailScreen, Transpose bar, and SetlistPdfGenerator',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final List<Hymn> seeds =
            await tester.runAsync(
              () => const AssetHymnbookSeedLoader().loadSeedHymns(),
            ) ??
            const <Hymn>[];
        expect(seeds.length, 21);

        final HymnbookController hymnbook = HymnbookController(
          initialHymns: seeds,
          repository: InMemoryHymnRepository(initialHymns: seeds),
        );
        final ServiceSetlist lyricsOnlySetlist = ServiceSetlist(
          id: 'setlist-lyrics-only',
          title: 'Sunday Entrance Service',
          serviceDate: 'Sun, Dec 20, 2026',
          subtitle: '',
          entries: const <SetlistEntry>[
            SetlistEntry(
              id: 'e-58',
              hymnId: 'book_58',
              slot: LiturgicalSlot.entrance,
            ),
          ],
        );
        final SetlistController setlists = SetlistController(
          initialSetlists: <ServiceSetlist>[lyricsOnlySetlist],
          repository: InMemorySetlistRepository(
            initialSetlists: <ServiceSetlist>[lyricsOnlySetlist],
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: HymnbookScreen(
                controller: hymnbook,
                isAdminMode: true,
                audioPickerService: _NoOpAudioPickerService(),
                audioPlayerService: _NoOpAudioPlayerService(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('People of God'), findsOneWidget);
        expect(find.textContaining('0 BPM'), findsNothing);
        expect(find.text('Chord '), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: HymnEditorScreen(
              controller: hymnbook,
              existingHymn: hymnbook.findById('book_58'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('save_hymn_button')), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: SetlistDetailScreen(
              setlistId: lyricsOnlySetlist.id,
              setlistController: setlists,
              hymnbookController: hymnbook,
              isAdminMode: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('People of God'), findsOneWidget);
        expect(find.text('#58 · p. 36'), findsOneWidget);
        expect(find.textContaining('0 BPM'), findsNothing);
        expect(find.text('Chord '), findsNothing);
        expect(find.text(''), findsNothing);

        // Open SetlistEntryPickerSheet at 360px and pick another lyrics-only seed.
        await tester.tap(find.byKey(const Key('setlist_add_hymn_button')));
        await tester.pumpAndSettle();
        expect(find.byType(SetlistEntryPickerSheet), findsOneWidget);
        expect(find.textContaining('0 BPM'), findsNothing);
        await tester.tap(find.byKey(const Key('pick_hymn_book_59')));
        await tester.pumpAndSettle();
        expect(find.text('Rejoice Evermore'), findsOneWidget);

        // Open #58 inside HymnReaderScreen at 360px and shift transpose without overflow.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: HymnReaderScreen(
              hymnId: 'book_58',
              controller: hymnbook,
              setlistController: setlists,
              setlistId: lyricsOnlySetlist.id,
              initialEntryIndex: 0,
              isAdminMode: true,
              preferencesRepository: InMemoryReaderPreferencesRepository(),
              audioPickerService: _NoOpAudioPickerService(),
              audioPlayerService: _NoOpAudioPlayerService(),
              onSaveSetlistTranspose: (int semitones) => setlists
                  .updateEntryTranspose(lyricsOnlySetlist.id, 'e-58', semitones),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('transpose_up_button')));
        await tester.pumpAndSettle();
        expect(find.text('Key: +1 st'), findsOneWidget);

        // Verify SetlistPdfGenerator generates valid non-empty PDFs without throwing.
        final SetlistPdfGenerator generator = SetlistPdfGenerator();
        final Map<String, Hymn> hymnsById = <String, Hymn>{
          for (final Hymn hymn in hymnbook.hymns) hymn.id: hymn,
        };
        final Uint8List lyricsPdf = await generator.generate(
          setlist: setlists.findById(lyricsOnlySetlist.id)!,
          hymnsById: hymnsById,
          options: const SetlistPdfOptions(
            version: SetlistPdfVersion.lyricsOnly,
            includeMusicalCues: true,
          ),
        );
        final Uint8List chordsPdf = await generator.generate(
          setlist: setlists.findById(lyricsOnlySetlist.id)!,
          hymnsById: hymnsById,
          options: const SetlistPdfOptions(
            version: SetlistPdfVersion.chordsAndLyrics,
            includeMusicalCues: true,
          ),
        );
        expect(lyricsPdf.length, greaterThan(500));
        expect(chordsPdf.length, greaterThan(500));
      },
    );
  });
}
