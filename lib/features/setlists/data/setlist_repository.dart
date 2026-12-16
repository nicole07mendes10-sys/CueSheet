import 'dart:io';

import '../../../core/constants/local_json_list_store.dart';
import '../../hymnbook/data/hymnbook_seed_loader.dart';
import '../domain/setlist.dart';

/// Legacy hardcoded default sample setlist IDs removed when uncustomized.
const Set<String> legacySampleSetlistIds = <String>{
  'setlist-sunday-mass',
  'setlist-friday-rehearsal',
};

/// Removes uncustomized legacy default setlists and strips any entries
/// referencing removed [legacySampleHymnIds], while strictly preserving every
/// user-created setlist without crashing or leaving broken ghost entries.
({List<ServiceSetlist> setlists, bool changed}) cleanLegacySampleSetlists(
  List<ServiceSetlist> stored,
) {
  bool changed = false;
  final List<ServiceSetlist> cleaned = <ServiceSetlist>[];

  for (final ServiceSetlist setlist in stored) {
    final List<SetlistEntry> validEntries = setlist.entries
        .where(
          (SetlistEntry entry) => !legacySampleHymnIds.contains(entry.hymnId),
        )
        .toList(growable: false);
    final bool removedEntries = validEntries.length != setlist.entries.length;

    if (legacySampleSetlistIds.contains(setlist.id) && validEntries.isEmpty) {
      changed = true;
      continue;
    }

    if (removedEntries) {
      changed = true;
      cleaned.add(setlist.copyWith(entries: validEntries));
    } else {
      cleaned.add(setlist);
    }
  }

  return (setlists: List<ServiceSetlist>.unmodifiable(cleaned), changed: changed);
}

/// Persistence contract for loading and saving CueSheet's service setlists.
abstract interface class SetlistRepository {
  /// Loads all stored setlists cleanly.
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
        fallbackItems: () => const <ServiceSetlist>[],
        directoryProvider: directoryProvider,
      );

  final LocalJsonListStore<ServiceSetlist> _store;

  @override
  Future<List<ServiceSetlist>> loadAll() async {
    final List<ServiceSetlist> stored = await _store.load();
    final ({List<ServiceSetlist> setlists, bool changed}) cleaned =
        cleanLegacySampleSetlists(stored);
    if (cleaned.changed) {
      await _store.save(cleaned.setlists);
    }
    return cleaned.setlists;
  }

  @override
  Future<void> saveAll(List<ServiceSetlist> setlists) => _store.save(setlists);
}

/// Pure in-memory [SetlistRepository] for isolated unit and widget tests.
class InMemorySetlistRepository implements SetlistRepository {
  /// Creates an [InMemorySetlistRepository] seeded with optional [initialSetlists].
  InMemorySetlistRepository({List<ServiceSetlist>? initialSetlists})
    : _items = List<ServiceSetlist>.of(
        initialSetlists ?? const <ServiceSetlist>[],
      );

  List<ServiceSetlist> _items;

  @override
  Future<List<ServiceSetlist>> loadAll() async => List<ServiceSetlist>.of(_items);

  @override
  Future<void> saveAll(List<ServiceSetlist> setlists) async {
    _items = List<ServiceSetlist>.of(setlists);
  }
}
