import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/features/hymnbook/application/hymnbook_controller.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_audio_service.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_repository.dart';
import 'package:cuesheet/features/hymnbook/data/hymnbook_seed_loader.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/hymnbook/presentation/hymn_reader_screen.dart';
import 'package:cuesheet/features/setlists/application/setlist_controller.dart';
import 'package:cuesheet/features/setlists/data/setlist_repository.dart';
import 'package:cuesheet/features/setlists/domain/setlist.dart';

import 'fixtures/sample_hymns.dart';
import 'fixtures/sample_setlists.dart';
import 'fixtures/test_app_harness.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('JSON serialization & offline persistence', () {
    test('Hymn and ServiceSetlist round-trip via toJson/fromJson', () {
      const HymnAudioTrack track = HymnAudioTrack(
        id: 't-choir',
        label: 'Soprano',
        fileNameOrUrl: 'soprano.m4a',
        durationLabel: '2:45',
        scope: AudioTrackScope.choirShared,
        syncStatus: AudioSyncStatus.pendingSync,
        localFilePath: '/tmp/audio/soprano.m4a',
        fileSizeBytes: 2457600,
      );

      final Hymn originalHymn = sampleHymns.first.copyWith(
        pageNumber: '222',
        audioTracks: const <HymnAudioTrack>[track],
      );
      final Hymn decodedHymn = Hymn.fromJson(originalHymn.toJson());

      expect(decodedHymn.id, originalHymn.id);
      expect(decodedHymn.pageNumber, '222');
      expect(decodedHymn.title, originalHymn.title);
      expect(decodedHymn.tempoBpm, originalHymn.tempoBpm);
      expect(decodedHymn.beats, originalHymn.beats);
      expect(decodedHymn.counts, originalHymn.counts);

      // Backward compatibility: older JSON without `pageNumber` defaults to `''`.
      final Map<String, Object?> legacyJson = Map<String, Object?>.of(
        originalHymn.toJson(),
      )..remove('pageNumber');
      expect(Hymn.fromJson(legacyJson).pageNumber, '');
      expect(decodedHymn.audioTracks.length, 1);
      final HymnAudioTrack decodedTrack = decodedHymn.audioTracks.first;
      expect(decodedTrack.scope, AudioTrackScope.choirShared);
      expect(decodedTrack.syncStatus, AudioSyncStatus.pendingSync);
      expect(decodedTrack.localFilePath, '/tmp/audio/soprano.m4a');
      expect(decodedTrack.fileSizeBytes, 2457600);
      expect(decodedTrack.isPlayable, isTrue);

      final ServiceSetlist originalSetlist = sampleSetlists.first;
      final ServiceSetlist decodedSetlist = ServiceSetlist.fromJson(
        originalSetlist.toJson(),
      );
      expect(decodedSetlist.id, originalSetlist.id);
      expect(decodedSetlist.title, originalSetlist.title);
      expect(decodedSetlist.entries.length, originalSetlist.entries.length);
      expect(
        decodedSetlist.entries.first.choirNote,
        originalSetlist.entries.first.choirNote,
      );
    });

    test(
      'Controllers persist across reloads and fall back cleanly on corrupted JSON',
      () async {
        final Directory tempDir = await Directory.systemTemp.createTemp(
          'cuesheet_persist_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final LocalJsonHymnRepository hymnRepo1 = LocalJsonHymnRepository(
          directoryProvider: () async => tempDir,
        );
        final LocalJsonSetlistRepository setlistRepo1 =
            LocalJsonSetlistRepository(directoryProvider: () async => tempDir);

        final HymnbookController hymnController1 = HymnbookController(
          repository: hymnRepo1,
        );
        await hymnController1.load();

        final Hymn addedHymn = Hymn(
          id: 'hymn-999',
          number: 999,
          title: 'Persisted Choir Hymn',
          authorOrTune: 'Test Composer',
          musicalKey: 'F',
          tempoBpm: 82,
          beats: '4/4',
          counts: '4 counts',
          category: HymnCategory.proclamation,
          verses: const <HymnVerse>[
            HymnVerse(label: 'Verse 1', lines: <String>['[F]Sing a new song']),
          ],
        );
        hymnController1.addHymn(addedHymn);
        await hymnController1.flush();

        final SetlistController setlistController1 = SetlistController(
          repository: setlistRepo1,
        );
        await setlistController1.load();
        final ServiceSetlist createdSetlist = setlistController1.createSetlist(
          title: 'Persisted Vigil Mass',
          serviceDate: 'Sat, Dec 26',
          subtitle: 'Evening Choir',
        );
        setlistController1.addEntry(
          createdSetlist.id,
          const SetlistEntry(
            id: 'e-persisted',
            hymnId: 'hymn-999',
            slot: LiturgicalSlot.entrance,
            choirNote: 'Saved offline',
          ),
        );
        await setlistController1.flush();

        // Reload into completely fresh controller instances.
        final HymnbookController hymnController2 = HymnbookController(
          repository: LocalJsonHymnRepository(
            directoryProvider: () async => tempDir,
          ),
        );
        await hymnController2.load();
        expect(hymnController2.findById('hymn-999')?.title, 'Persisted Choir Hymn');

        final SetlistController setlistController2 = SetlistController(
          repository: LocalJsonSetlistRepository(
            directoryProvider: () async => tempDir,
          ),
        );
        await setlistController2.load();
        final ServiceSetlist? reloadedSetlist = setlistController2.findById(
          createdSetlist.id,
        );
        expect(reloadedSetlist?.title, 'Persisted Vigil Mass');
        expect(reloadedSetlist?.entries.first.choirNote, 'Saved offline');

        // Corrupt both JSON files and verify graceful fallback to seed catalogs.
        await File('${tempDir.path}/cuesheet_hymns.json').writeAsString(
          '{not valid json',
        );
        await File('${tempDir.path}/cuesheet_setlists.json').writeAsString(
          '{"unexpected":"object"}',
        );

        final HymnbookController corruptedHymns = HymnbookController(
          repository: LocalJsonHymnRepository(
            directoryProvider: () async => tempDir,
          ),
        );
        await corruptedHymns.load();
        final List<Hymn> bundledSeeds =
            await const AssetHymnbookSeedLoader().loadSeedHymns();
        expect(corruptedHymns.hymns.length, bundledSeeds.length);
        for (final String legacyId in legacySampleHymnIds) {
          expect(corruptedHymns.findById(legacyId), isNull);
        }
        if (bundledSeeds.isNotEmpty) {
          expect(corruptedHymns.findById(bundledSeeds.first.id), isNotNull);
        }

        final SetlistController corruptedSetlists = SetlistController(
          repository: LocalJsonSetlistRepository(
            directoryProvider: () async => tempDir,
          ),
        );
        await corruptedSetlists.load();
        expect(corruptedSetlists.setlists, isEmpty);
      },
    );
  });

  group('Audio storage hygiene & picker', () {
    test(
      'LocalHymnAudioPickerService rejects >10 MB, copies valid clips, and removeAudioTrack cleans disk',
      () async {
        final Directory tempDir = await Directory.systemTemp.createTemp(
          'cuesheet_audio_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final File tinyAudio = File('${tempDir.path}/soprano_source.m4a');
        await tinyAudio.writeAsBytes(List<int>.filled(2048, 1));

        // 1. Over 10 MB is rejected cleanly.
        final LocalHymnAudioPickerService oversizedPicker =
            LocalHymnAudioPickerService(
              directoryProvider: () async => tempDir,
              fileChooser: () async => SelectedAudioFile(
                name: 'huge_recording.wav',
                sizeBytes: HymnAudioTrack.maxFileSizeBytes + 512,
                path: tinyAudio.path,
              ),
              durationProber: (String _) async => const Duration(minutes: 2),
            );
        final AudioPickResult? rejected = await oversizedPicker
            .pickAudioForHymn('hymn-102');
        expect(rejected, isNotNull);
        expect(rejected!.isSuccess, isFalse);
        expect(rejected.isTooLarge, isTrue);
        expect(rejected.errorMessage, contains('10 MB limit'));

        // 2. Cancelled picker returns null silently.
        final LocalHymnAudioPickerService cancelledPicker =
            LocalHymnAudioPickerService(
              directoryProvider: () async => tempDir,
              fileChooser: () async => null,
            );
        expect(await cancelledPicker.pickAudioForHymn('hymn-102'), isNull);

        // 3. Valid <=10 MB file is copied into <dir>/audio/, stores portable relative
        // path, preserves lowercase .m4a extension, and cleans disk on remove.
        final LocalHymnAudioPickerService validPicker =
            LocalHymnAudioPickerService(
              directoryProvider: () async => tempDir,
              fileChooser: () async => SelectedAudioFile(
                name: 'My Soprano (Live)!.M4A',
                sizeBytes: 2048,
                path: tinyAudio.path,
              ),
              durationProber: (String _) async =>
                  const Duration(minutes: 3, seconds: 5),
            );
        final AudioPickResult? accepted = await validPicker.pickAudioForHymn(
          'hymn-102',
        );
        expect(accepted?.isSuccess, isTrue);
        final PickedAudioClip clip = accepted!.clip!;
        expect(clip.durationLabel, '3:05');
        expect(clip.fileSizeBytes, 2048);
        expect(clip.localFilePath, startsWith('audio/'));
        expect(clip.localFilePath, endsWith('.m4a'));
        expect(clip.localFilePath, contains('My_Soprano_Live'));
        final String resolvedPickedPath = await resolveAudioFilePath(
          clip.localFilePath,
          directoryProvider: () async => tempDir,
        );
        expect(await File(resolvedPickedPath).exists(), isTrue);

        final HymnbookController controller = HymnbookController(
          initialHymns: sampleHymns,
          repository: InMemoryHymnRepository(initialHymns: sampleHymns),
          onDeleteLocalAudioFile: validPicker.deleteLocalAudioFile,
        );
        const String trackId = 'track-disk-test';
        controller.addAudioTrack(
          'hymn-102',
          HymnAudioTrack(
            id: trackId,
            label: 'Soprano',
            fileNameOrUrl: clip.fileName,
            durationLabel: clip.durationLabel,
            scope: AudioTrackScope.localOnly,
            syncStatus: AudioSyncStatus.localOnly,
            localFilePath: clip.localFilePath,
            fileSizeBytes: clip.fileSizeBytes,
          ),
        );

        controller.removeAudioTrack('hymn-102', trackId);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(await File(resolvedPickedPath).exists(), isFalse);
      },
    );

    test(
      'resolveAudioFilePath handles iOS sandbox UUID rotation for relative and legacy absolute paths',
      () async {
        final Directory oldDocs = await Directory.systemTemp.createTemp(
          'cuesheet_old_uuid_',
        );
        final Directory newDocs = await Directory.systemTemp.createTemp(
          'cuesheet_new_uuid_',
        );
        addTearDown(() async {
          if (await oldDocs.exists()) {
            await oldDocs.delete(recursive: true);
          }
          if (await newDocs.exists()) {
            await newDocs.delete(recursive: true);
          }
        });

        final File sourceFile = File('${oldDocs.path}/picked_source.M4A');
        await sourceFile.writeAsBytes(List<int>.filled(1024, 7));

        final LocalHymnAudioPickerService picker = LocalHymnAudioPickerService(
          directoryProvider: () async => oldDocs,
          fileChooser: () async => SelectedAudioFile(
            name: 'Choir Rehearsal.M4A',
            path: sourceFile.path,
          ),
          durationProber: (String _) async => const Duration(seconds: 42),
        );

        final AudioPickResult? picked = await picker.pickAudioForHymn('hymn-101');
        expect(picked?.isSuccess, isTrue);
        final String relativePath = picked!.clip!.localFilePath;
        expect(relativePath, startsWith('audio/'));
        expect(relativePath, endsWith('.m4a'));

        // Simulate iOS rotating the container UUID: copy contents into newDocs/audio/
        // and remove oldDocs completely.
        final String oldResolved = await resolveAudioFilePath(
          relativePath,
          directoryProvider: () async => oldDocs,
        );
        final Directory newAudioDir = Directory('${newDocs.path}/audio');
        await newAudioDir.create(recursive: true);
        final String fileNameOnly = relativePath.substring('audio/'.length);
        await File(oldResolved).copy('${newAudioDir.path}/$fileNameOnly');
        await oldDocs.delete(recursive: true);

        // 1. Relative path resolves cleanly against the new container directory.
        final String rotatedRelative = await resolveAudioFilePath(
          relativePath,
          directoryProvider: () async => newDocs,
        );
        expect(rotatedRelative, '${newDocs.path}/$relativePath');
        expect(await File(rotatedRelative).exists(), isTrue);

        // 2. Legacy persisted absolute path recovers cleanly against newDocs/audio/.
        final String legacyAbsolutePath =
            '/var/mobile/Containers/Data/Application/OLD-UUID-1234/Documents/audio/$fileNameOnly';
        final String recoveredLegacy = await resolveAudioFilePath(
          legacyAbsolutePath,
          directoryProvider: () async => newDocs,
        );
        expect(recoveredLegacy, '${newDocs.path}/audio/$fileNameOnly');
        expect(await File(recoveredLegacy).exists(), isTrue);

        // 3. Missing local audio file surfaces a clear error and resets active track state.
        final JustAudioPlayerService playerService = JustAudioPlayerService(
          directoryProvider: () async => newDocs,
        );
        addTearDown(playerService.dispose);
        await playerService.togglePlayTrack(
          const HymnAudioTrack(
            id: 'missing-track',
            label: 'Alto',
            fileNameOrUrl: 'missing_alto.m4a',
            durationLabel: '1:10',
            localFilePath: 'audio/does_not_exist.m4a',
          ),
        );
        expect(playerService.activeTrackId, isNull);
        expect(playerService.isPlaying, isFalse);
        expect(playerService.duration, Duration.zero);
        expect(playerService.errorMessage, contains('missing_alto.m4a'));
      },
    );
  });

  group('Reference Audios upload scope & playback UI', () {
    testWidgets(
      'Admin chooses This Device Only vs Everyone in Choir, sees storage & badges, enforces 5 limit, and plays/pauses',
      (WidgetTester tester) async {
        final HymnbookController controller = createSampleHymnbookController();
        final _FakeHymnAudioPickerService fakePicker =
            _FakeHymnAudioPickerService();
        final _FakeHymnAudioPlayerService fakePlayer =
            _FakeHymnAudioPlayerService();
        addTearDown(fakePlayer.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: HymnReaderScreen(
              hymnId: 'hymn-102',
              controller: controller,
              isAdminMode: true,
              audioPickerService: fakePicker,
              audioPlayerService: fakePlayer,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder readerScrollable = find.descendant(
          of: find.byType(HymnReaderScreen),
          matching: find.byType(Scrollable),
        );
        final Finder addButton = find.byKey(
          const Key('add_audio_track_button'),
        );
        await tester.scrollUntilVisible(
          addButton,
          300,
          scrollable: readerScrollable,
        );
        await tester.ensureVisible(addButton);
        await tester.pumpAndSettle();

        // 1. Attach a "This Device Only" track.
        fakePicker.nextResult = const AudioPickResult.success(
          PickedAudioClip(
            fileName: 'full_choir.m4a',
            localFilePath: '/app/audio/full_choir.m4a',
            fileSizeBytes: 2 * 1024 * 1024,
            durationLabel: '2:30',
          ),
        );
        await tester.tap(addButton);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('scope_local_only')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('choose_audio_file_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('choose_audio_file_button')));
        await tester.pumpAndSettle();
        expect(find.textContaining('full_choir.m4a · 2.0 MB'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const Key('confirm_add_audio_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_add_audio_button')));
        await tester.pumpAndSettle();

        expect(find.text('Reference Audios (1 / 5)'), findsOneWidget);
        expect(find.text('On Device'), findsOneWidget);
        expect(find.text('2.0 MB on device'), findsOneWidget);

        // Toggle play -> pause on the newly attached playable track.
        final String firstTrackId =
            controller.findById('hymn-102')!.audioTracks.first.id;
        await tester.tap(find.byKey(Key('play_audio_$firstTrackId')));
        await tester.pumpAndSettle();
        expect(fakePlayer.activeTrackId, firstTrackId);
        expect(fakePlayer.isPlaying, isTrue);

        await tester.tap(find.byKey(Key('play_audio_$firstTrackId')));
        await tester.pumpAndSettle();
        expect(fakePlayer.isPlaying, isFalse);

        // 2. Attach an "Everyone in Choir" track and verify Pending sync badge.
        fakePicker.nextResult = const AudioPickResult.success(
          PickedAudioClip(
            fileName: 'soprano.mp3',
            localFilePath: '/app/audio/soprano.mp3',
            fileSizeBytes: 1024 * 1024,
            durationLabel: '2:30',
          ),
        );
        await tester.scrollUntilVisible(
          addButton,
          150,
          scrollable: readerScrollable,
        );
        await tester.ensureVisible(addButton);
        await tester.pumpAndSettle();
        await tester.tap(addButton);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('scope_choir_shared')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('choose_audio_file_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('choose_audio_file_button')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('confirm_add_audio_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_add_audio_button')));
        await tester.pumpAndSettle();

        expect(find.text('Reference Audios (2 / 5)'), findsOneWidget);
        expect(find.text('Choir · Pending sync'), findsOneWidget);
        expect(find.text('3.0 MB on device'), findsOneWidget);

        // 3. Attach 3 more tracks to verify 5-clip cap disables Add button.
        for (int i = 2; i < Hymn.maxAudioTracks; i++) {
          fakePicker.nextResult = AudioPickResult.success(
            PickedAudioClip(
              fileName: 'part_$i.m4a',
              localFilePath: '/app/audio/part_$i.m4a',
              fileSizeBytes: 512 * 1024,
              durationLabel: '2:00',
            ),
          );
          await tester.scrollUntilVisible(
            addButton,
            150,
            scrollable: readerScrollable,
          );
          await tester.ensureVisible(addButton);
          await tester.pumpAndSettle();
          await tester.tap(addButton);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('scope_local_only')));
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(const Key('choose_audio_file_button')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('choose_audio_file_button')));
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(const Key('confirm_add_audio_button')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('confirm_add_audio_button')));
          await tester.pumpAndSettle();
        }

        expect(find.text('Reference Audios (5 / 5)'), findsOneWidget);
        expect(find.text('Max 5 audio clips reached'), findsWidgets);
        final ElevatedButton disabled = tester.widget<ElevatedButton>(addButton);
        expect(disabled.onPressed, isNull);
      },
    );

    testWidgets(
      'Tapping play on a sample placeholder track shows a gentle notice instead of crashing',
      (WidgetTester tester) async {
        final HymnbookController controller = createSampleHymnbookController();
        final _FakeHymnAudioPlayerService fakePlayer =
            _FakeHymnAudioPlayerService();
        addTearDown(fakePlayer.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: HymnReaderScreen(
              hymnId: 'hymn-104',
              controller: controller,
              isAdminMode: false,
              audioPlayerService: fakePlayer,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder samplePlay = find.byKey(const Key('play_audio_track-104-full'));
        await tester.ensureVisible(samplePlay);
        await tester.pumpAndSettle();
        await tester.tap(samplePlay);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Sample placeholder track'),
          findsOneWidget,
        );
        expect(fakePlayer.activeTrackId, isNull);
      },
    );
  });
}

class _FakeHymnAudioPickerService implements HymnAudioPickerService {
  AudioPickResult? nextResult;
  final List<String> deletedPaths = <String>[];

  @override
  Future<AudioPickResult?> pickAudioForHymn(String hymnId) async => nextResult;

  @override
  Future<void> deleteLocalAudioFile(String localFilePath) async {
    deletedPaths.add(localFilePath);
  }
}

class _FakeHymnAudioPlayerService extends HymnAudioPlayerService {
  String? _activeTrackId;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  String? get activeTrackId => _activeTrackId;

  @override
  bool get isPlaying => _isPlaying;

  @override
  bool get isLoading => false;

  @override
  Duration get position => _position;

  @override
  Duration get duration => _duration;

  @override
  String? get errorMessage => null;

  @override
  Future<void> togglePlayTrack(HymnAudioTrack track) async {
    if (_activeTrackId == track.id) {
      _isPlaying = !_isPlaying;
    } else {
      _activeTrackId = track.id;
      _isPlaying = true;
      _position = const Duration(seconds: 15);
      _duration = const Duration(minutes: 2, seconds: 30);
    }
    notifyListeners();
  }

  @override
  Future<void> seek(Duration target) async {
    _position = target;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _activeTrackId = null;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    notifyListeners();
  }
}
