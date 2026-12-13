import 'dart:io';

import '../../../core/constants/local_json_list_store.dart';
import '../domain/setlist.dart';
import 'sample_setlists.dart';

/// Persistence contract for loading and saving CueSheet's service setlists.
abstract interface class SetlistRepository {
  /// Loads all stored setlists, seeding defaults on first launch or corruption.
  Future<List<ServiceSetlist>> loadAll();

  /// Saves the complete [setlists] list.
  Future<void> saveAll(List<ServiceSetlist> setlists);
}

/// Offline JSON-file implementation of [SetlistRepository].
class LocalJsonSetlistRepository implements SetlistRepository {
  /// Creates a [LocalJsonSetlistRepository] stored in `cuesheet_setlists.json`.
  LocalJsonSetlistRepository({Future<Directory> Function()? directoryProvider})
    : _store = LocalJsonListStore<ServiceSetlist>(
        fileName: 'cuesheet_setlists.json',
        fromJson: ServiceSetlist.fromJson,
        toJson: (ServiceSetlist setlist) => setlist.toJson(),
        fallbackItems: () => sampleSetlists,
        directoryProvider: directoryProvider,
      );

  final LocalJsonListStore<ServiceSetlist> _store;

  @override
  Future<List<ServiceSetlist>> loadAll() => _store.load();

  @override
  Future<void> saveAll(List<ServiceSetlist> setlists) => _store.save(setlists);
}

/// Pure in-memory [SetlistRepository] for isolated unit and widget tests.
class InMemorySetlistRepository implements SetlistRepository {
  /// Creates an [InMemorySetlistRepository] seeded with [initialSetlists].
  InMemorySetlistRepository({List<ServiceSetlist>? initialSetlists})
    : _items = List<ServiceSetlist>.of(initialSetlists ?? sampleSetlists);

  List<ServiceSetlist> _items;

  @override
  Future<List<ServiceSetlist>> loadAll() async => List<ServiceSetlist>.of(_items);

  @override
  Future<void> saveAll(List<ServiceSetlist> setlists) async {
    _items = List<ServiceSetlist>.of(setlists);
  }
}
