import 'package:material_ui/material_ui.dart';

import '../data/sample_setlists.dart';
import '../data/setlist_repository.dart';
import '../domain/setlist.dart';

/// Strictly typed live state controller managing CueSheet's Mass and rehearsal
/// setlists, backed by [SetlistRepository].
class SetlistController extends ChangeNotifier {
  /// Creates a [SetlistController] seeded with [initialSetlists] (or [sampleSetlists])
  /// and persisting changes through [repository].
  SetlistController({
    List<ServiceSetlist>? initialSetlists,
    SetlistRepository? repository,
  }) : _setlists = List<ServiceSetlist>.of(initialSetlists ?? sampleSetlists),
       _repository = repository ?? LocalJsonSetlistRepository();

  final List<ServiceSetlist> _setlists;
  final SetlistRepository _repository;
  Future<void> _pendingSave = Future<void>.value();

  /// Unmodifiable view of all configured setlists.
  List<ServiceSetlist> get setlists => List<ServiceSetlist>.unmodifiable(_setlists);

  /// Waits for any in-flight persistence write to finish (useful in tests).
  Future<void> flush() => _pendingSave;

  /// Loads persisted setlists from [_repository] and notifies listeners.
  Future<void> load() async {
    final List<ServiceSetlist> loaded = await _repository.loadAll();
    _setlists
      ..clear()
      ..addAll(loaded);
    notifyListeners();
  }

  /// Returns the setlist matching [setlistId], or `null` if not found.
  ServiceSetlist? findById(String setlistId) {
    for (final ServiceSetlist setlist in _setlists) {
      if (setlist.id == setlistId) {
        return setlist;
      }
    }
    return null;
  }

  /// Creates a new [ServiceSetlist], persists, and notifies listeners.
  ServiceSetlist createSetlist({
    required String title,
    required String serviceDate,
    required String subtitle,
  }) {
    final ServiceSetlist created = ServiceSetlist(
      id: 'setlist-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      serviceDate: serviceDate.trim(),
      subtitle: subtitle.trim(),
      entries: const <SetlistEntry>[],
    );
    _setlists.insert(0, created);
    _enqueueSave();
    notifyListeners();
    return created;
  }

  /// Removes the setlist matching [setlistId], persists, and notifies listeners.
  void deleteSetlist(String setlistId) {
    final int previousLength = _setlists.length;
    _setlists.removeWhere((ServiceSetlist item) => item.id == setlistId);
    if (_setlists.length != previousLength) {
      _enqueueSave();
      notifyListeners();
    }
  }

  /// Appends [entry] to the setlist matching [setlistId] and persists.
  void addEntry(String setlistId, SetlistEntry entry) {
    final int index = _setlists.indexWhere(
      (ServiceSetlist item) => item.id == setlistId,
    );
    if (index == -1) {
      return;
    }
    final ServiceSetlist current = _setlists[index];
    _setlists[index] = current.copyWith(
      entries: <SetlistEntry>[...current.entries, entry],
    );
    _enqueueSave();
    notifyListeners();
  }

  /// Removes the entry matching [entryId] from the setlist matching [setlistId]
  /// and persists.
  void removeEntry(String setlistId, String entryId) {
    final int index = _setlists.indexWhere(
      (ServiceSetlist item) => item.id == setlistId,
    );
    if (index == -1) {
      return;
    }
    final ServiceSetlist current = _setlists[index];
    final List<SetlistEntry> nextEntries = current.entries
        .where((SetlistEntry entry) => entry.id != entryId)
        .toList(growable: false);
    if (nextEntries.length == current.entries.length) {
      return;
    }
    _setlists[index] = current.copyWith(entries: nextEntries);
    _enqueueSave();
    notifyListeners();
  }

  /// Reorders an entry inside [setlistId] from [oldIndex] to [newIndex]
  /// (matching Flutter's [ReorderableListView.onReorderItem] adjusted index).
  void reorderEntry(String setlistId, int oldIndex, int newIndex) {
    final int setlistIndex = _setlists.indexWhere(
      (ServiceSetlist item) => item.id == setlistId,
    );
    if (setlistIndex == -1) {
      return;
    }
    final ServiceSetlist current = _setlists[setlistIndex];
    if (oldIndex < 0 ||
        oldIndex >= current.entries.length ||
        newIndex < 0 ||
        newIndex >= current.entries.length ||
        newIndex == oldIndex) {
      return;
    }

    final List<SetlistEntry> mutable = List<SetlistEntry>.of(current.entries);
    final SetlistEntry moved = mutable.removeAt(oldIndex);
    mutable.insert(newIndex, moved);
    _setlists[setlistIndex] = current.copyWith(entries: mutable);
    _enqueueSave();
    notifyListeners();
  }

  /// Updates the saved [transposeSemitones] offset for [entryId] inside
  /// [setlistId] without modifying the master hymn, and persists immediately.
  Future<void> updateEntryTranspose(
    String setlistId,
    String entryId,
    int transposeSemitones,
  ) async {
    final int setlistIndex = _setlists.indexWhere(
      (ServiceSetlist item) => item.id == setlistId,
    );
    if (setlistIndex == -1) {
      return;
    }
    final ServiceSetlist current = _setlists[setlistIndex];
    final int entryIndex = current.entries.indexWhere(
      (SetlistEntry entry) => entry.id == entryId,
    );
    if (entryIndex == -1) {
      return;
    }
    final int clamped = SetlistEntry.clampTransposeSemitones(
      transposeSemitones,
    );
    final SetlistEntry existing = current.entries[entryIndex];
    if (existing.transposeSemitones == clamped) {
      return;
    }

    final List<SetlistEntry> nextEntries = List<SetlistEntry>.of(
      current.entries,
    );
    nextEntries[entryIndex] = existing.copyWith(transposeSemitones: clamped);
    _setlists[setlistIndex] = current.copyWith(entries: nextEntries);
    _enqueueSave();
    notifyListeners();
    await flush();
  }

  void _enqueueSave() {
    final List<ServiceSetlist> snapshot = List<ServiceSetlist>.of(_setlists);
    _pendingSave = _pendingSave.then((_) => _repository.saveAll(snapshot));
  }
}
