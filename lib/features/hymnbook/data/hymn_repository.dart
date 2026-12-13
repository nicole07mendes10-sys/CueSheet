import 'dart:io';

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
  LocalJsonHymnRepository({Future<Directory> Function()? directoryProvider})
    : _store = LocalJsonListStore<Hymn>(
        fileName: 'cuesheet_hymns.json',
        fromJson: Hymn.fromJson,
        toJson: (Hymn hymn) => hymn.toJson(),
        fallbackItems: () => sampleHymns,
        directoryProvider: directoryProvider,
      );

  final LocalJsonListStore<Hymn> _store;

  @override
  Future<List<Hymn>> loadAll() => _store.load();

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
