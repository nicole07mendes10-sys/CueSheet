import 'dart:io';

import '../../../core/constants/json_parsing.dart';
import '../../../core/constants/local_json_list_store.dart';
import '../domain/hymn.dart';
import 'sample_hymns.dart';

/// Persistence contract for loading and saving CueSheet's hymn catalog.
abstract interface class HymnRepository {
  /// Loads all stored hymns, seeding defaults on first launch or corruption.
  Future<List<Hymn>> loadAll();

  /// Saves the complete [hymns] catalog.
  Future<void> saveAll(List<Hymn> hymns);
}

/// Offline JSON-file implementation of [HymnRepository].
class LocalJsonHymnRepository implements HymnRepository {
  /// Creates a [LocalJsonHymnRepository] stored in `cuesheet_hymns.json`.
  LocalJsonHymnRepository({Future<Directory> Function()? directoryProvider}) {
    _store = LocalJsonListStore<Hymn>(
      fileName: 'cuesheet_hymns.json',
      fromJson: _fromJsonWithLegacyMigration,
      toJson: (Hymn hymn) => hymn.toJson(),
      fallbackItems: () => sampleHymns,
      directoryProvider: directoryProvider,
    );
  }

  late final LocalJsonListStore<Hymn> _store;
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
    // time signatures in `counts`; for built-in sample hymns, restore their
    // numeric beat and pageNumber defaults when migrating that legacy record.
    if (rawBeats.isNotEmpty && !Hymn.isValidNumericBeats(rawBeats)) {
      _migratedLegacyRecordDuringLoad = true;
      for (final Hymn sample in sampleHymns) {
        if (sample.id == decoded.id) {
          return decoded.copyWith(
            beats: sample.beats,
            pageNumber: decoded.pageNumber.isEmpty
                ? sample.pageNumber
                : decoded.pageNumber,
          );
        }
      }
    }
    return decoded;
  }

  @override
  Future<List<Hymn>> loadAll() async {
    _migratedLegacyRecordDuringLoad = false;
    final List<Hymn> loaded = await _store.load();
    if (_migratedLegacyRecordDuringLoad) {
      await _store.save(loaded);
    }
    return loaded;
  }

  @override
  Future<void> saveAll(List<Hymn> hymns) => _store.save(hymns);
}

/// Pure in-memory [HymnRepository] for isolated unit and widget tests.
class InMemoryHymnRepository implements HymnRepository {
  /// Creates an [InMemoryHymnRepository] seeded with [initialHymns].
  InMemoryHymnRepository({List<Hymn>? initialHymns})
    : _items = List<Hymn>.of(initialHymns ?? sampleHymns);

  List<Hymn> _items;

  @override
  Future<List<Hymn>> loadAll() async => List<Hymn>.of(_items);

  @override
  Future<void> saveAll(List<Hymn> hymns) async {
    _items = List<Hymn>.of(hymns);
  }
}
