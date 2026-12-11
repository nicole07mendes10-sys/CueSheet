import 'package:material_ui/material_ui.dart';

import '../data/sample_hymns.dart';
import '../domain/hymn.dart';

/// Strictly typed live state controller for CueSheet's hymn catalog and
/// per-hymn reference audio slots.
class HymnbookController extends ChangeNotifier {
  /// Creates a [HymnbookController] seeded with [initialHymns] (or [sampleHymns]).
  HymnbookController({List<Hymn>? initialHymns})
    : _hymns = List<Hymn>.of(initialHymns ?? sampleHymns) {
    _sortByNumber();
  }

  final List<Hymn> _hymns;

  /// Unmodifiable list of hymns ordered by hymn number.
  List<Hymn> get hymns => List<Hymn>.unmodifiable(_hymns);

  /// Returns the hymn matching [hymnId], or `null` if not present.
  Hymn? findById(String hymnId) {
    for (final Hymn hymn in _hymns) {
      if (hymn.id == hymnId) {
        return hymn;
      }
    }
    return null;
  }

  /// Adds [hymn] to the live catalog and notifies listeners.
  void addHymn(Hymn hymn) {
    _hymns.add(hymn);
    _sortByNumber();
    notifyListeners();
  }

  /// Replaces the existing hymn with matching `id` and notifies listeners.
  void updateHymn(Hymn updated) {
    final int index = _hymns.indexWhere((Hymn item) => item.id == updated.id);
    if (index == -1) {
      return;
    }
    _hymns[index] = updated;
    _sortByNumber();
    notifyListeners();
  }

  /// Attaches [track] to the hymn matching [hymnId] if fewer than
  /// [Hymn.maxAudioTracks] exist. Returns `true` when added, `false` otherwise.
  bool addAudioTrack(String hymnId, HymnAudioTrack track) {
    final int index = _hymns.indexWhere((Hymn item) => item.id == hymnId);
    if (index == -1) {
      return false;
    }
    final Hymn current = _hymns[index];
    if (!current.canAddAudioTrack) {
      return false;
    }
    _hymns[index] = current.copyWith(
      audioTracks: <HymnAudioTrack>[...current.audioTracks, track],
    );
    notifyListeners();
    return true;
  }

  /// Removes the track matching [trackId] from the hymn matching [hymnId].
  void removeAudioTrack(String hymnId, String trackId) {
    final int index = _hymns.indexWhere((Hymn item) => item.id == hymnId);
    if (index == -1) {
      return;
    }
    final Hymn current = _hymns[index];
    final List<HymnAudioTrack> nextTracks = current.audioTracks
        .where((HymnAudioTrack track) => track.id != trackId)
        .toList(growable: false);
    if (nextTracks.length == current.audioTracks.length) {
      return;
    }
    _hymns[index] = current.copyWith(audioTracks: nextTracks);
    notifyListeners();
  }

  void _sortByNumber() {
    _hymns.sort((Hymn a, Hymn b) => a.number.compareTo(b.number));
  }
}
