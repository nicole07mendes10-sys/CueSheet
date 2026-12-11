import 'package:material_ui/material_ui.dart';

import '../data/sample_setlists.dart';
import '../domain/setlist.dart';

/// Strictly typed live state controller managing CueSheet's Mass and rehearsal setlists.
class SetlistController extends ChangeNotifier {
  /// Creates a [SetlistController] seeded with [initialSetlists] (or [sampleSetlists]).
  SetlistController({List<ServiceSetlist>? initialSetlists})
    : _setlists = List<ServiceSetlist>.of(initialSetlists ?? sampleSetlists);

  final List<ServiceSetlist> _setlists;

  /// Unmodifiable view of all configured setlists.
  List<ServiceSetlist> get setlists => List<ServiceSetlist>.unmodifiable(_setlists);

  /// Returns the setlist matching [setlistId], or `null` if not found.
  ServiceSetlist? findById(String setlistId) {
    for (final ServiceSetlist setlist in _setlists) {
      if (setlist.id == setlistId) {
        return setlist;
      }
    }
    return null;
  }

  /// Creates a new [ServiceSetlist] and notifies listeners.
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
    notifyListeners();
    return created;
  }

  /// Removes the setlist matching [setlistId] and notifies listeners.
  void deleteSetlist(String setlistId) {
    final int previousLength = _setlists.length;
    _setlists.removeWhere((ServiceSetlist item) => item.id == setlistId);
    if (_setlists.length != previousLength) {
      notifyListeners();
    }
  }

  /// Appends [entry] to the setlist matching [setlistId].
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
    notifyListeners();
  }

  /// Removes the entry matching [entryId] from the setlist matching [setlistId].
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
    notifyListeners();
  }
}
