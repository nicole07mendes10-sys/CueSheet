import 'dart:io';

import '../../../core/constants/json_parsing.dart';
import '../../../core/constants/local_json_list_store.dart';
import '../domain/hymn.dart';
import 'hymnbook_seed_loader.dart';

/// Persistence contract for loading and saving CueSheet's hymn catalog.
abstract interface class HymnRepository {
  /// Loads all stored hymns, seeding defaults on first launch or corruption.
  Future<List<Hymn>> loadAll();

  /// Saves the complete [hymns] catalog.
  Future<void> saveAll(List<Hymn> hymns);
}

/// Offline JSON-file implementation of [HymnRepository].
class LocalJsonHymnRepository implements HymnRepository {
  /// Creates a [LocalJsonHymnRepository] stored in `cuesheet_hymns.json`,
  /// merging bundled seed hymns via [seedLoader] without overwriting edits.
  LocalJsonHymnRepository({
    Future<Directory> Function()? directoryProvider,
    HymnbookSeedLoader? seedLoader,
  }) : _seedLoader = seedLoader ?? const AssetHymnbookSeedLoader() {
    _store = LocalJsonListStore<Hymn>(
      fileName: 'cuesheet_hymns.json',
      fromJson: _fromJsonWithLegacyMigration,
      toJson: (Hymn hymn) => hymn.toJson(),
      fallbackItems: () => const <Hymn>[],
      directoryProvider: directoryProvider,
    );
  }

  late final LocalJsonListStore<Hymn> _store;
  final HymnbookSeedLoader _seedLoader;
  bool _migratedLegacyRecordDuringLoad = false;

  Hymn _fromJsonWithLegacyMigration(Map<String, Object?> json) {
    final String rawBeats =
        (JsonParsing.readOptionalString(json, 'beats') ?? '').trim();
    final Object? rawNumber = json['number'];
    final String? rawCode = JsonParsing.readOptionalString(json, 'code');
    if (rawNumber is String || (rawCode != null && rawCode.contains(','))) {
      _migratedLegacyRecordDuringLoad = true;
    }
    final Hymn decoded = Hymn.fromJson(json);

    // Older saved JSON records stored time signatures (e.g. `4/4`) in `beats`.
    // `Hymn.fromJson` strips non-numeric `beats` to `''` and preserves valid
    // time signatures in `counts`; persist the cleaned record back to disk.
    if (rawBeats.isNotEmpty && !Hymn.isValidNumericBeats(rawBeats)) {
      _migratedLegacyRecordDuringLoad = true;
    }
    return decoded;
  }

  @override
  Future<List<Hymn>> loadAll() async {
    _migratedLegacyRecordDuringLoad = false;
    final List<Hymn> stored = await _store.load();
    final List<Hymn> cleanedStored = removeLegacySampleHymns(stored);
    final bool removedLegacySamples = cleanedStored.length != stored.length;
    final List<Hymn> seedHymns = await _seedLoader.loadSeedHymns();
    final List<Hymn> merged = mergeHymnCatalogs(
      storedHymns: cleanedStored,
      seedHymns: seedHymns,
    );
    final bool addedNewSeedHymns = merged.length != cleanedStored.length;
    if (_migratedLegacyRecordDuringLoad ||
        removedLegacySamples ||
        addedNewSeedHymns) {
      await _store.save(merged);
    }
    return merged;
  }

  @override
  Future<void> saveAll(List<Hymn> hymns) => _store.save(hymns);
}

/// Pure in-memory [HymnRepository] for isolated unit and widget tests.
class InMemoryHymnRepository implements HymnRepository {
  /// Creates an [InMemoryHymnRepository] seeded with [initialHymns].
  InMemoryHymnRepository({List<Hymn>? initialHymns})
    : _items = List<Hymn>.of(initialHymns ?? const <Hymn>[]);

  List<Hymn> _items;

  @override
  Future<List<Hymn>> loadAll() async => List<Hymn>.of(_items);

  @override
  Future<void> saveAll(List<Hymn> hymns) async {
    _items = List<Hymn>.of(hymns);
  }
}
