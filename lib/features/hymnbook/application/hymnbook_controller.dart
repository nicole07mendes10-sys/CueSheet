import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/hymn_audio_service.dart';
import '../data/hymn_repository.dart';
import '../domain/hymn.dart';

/// Strictly typed live state controller for CueSheet's hymn catalog and
/// per-hymn reference audio slots, backed by [HymnRepository].
class HymnbookController extends ChangeNotifier {
  /// Creates a [HymnbookController] seeded with optional [initialHymns]
  /// and persisting changes through [repository].
  HymnbookController({
    List<Hymn>? initialHymns,
    HymnRepository? repository,
    Future<void> Function(String localFilePath)? onDeleteLocalAudioFile,
  }) : _hymns = List<Hymn>.of(initialHymns ?? const <Hymn>[]),
       _repository = repository ?? LocalJsonHymnRepository(),
       _onDeleteLocalAudioFile =
           onDeleteLocalAudioFile ?? _defaultDeleteLocalFile {
    _sortByNumber();
  }

  final List<Hymn> _hymns;
  final HymnRepository _repository;
  final Future<void> Function(String localFilePath) _onDeleteLocalAudioFile;
  Future<void> _pendingSave = Future<void>.value();
  bool _isLoading = false;

  /// Unmodifiable list of hymns ordered by hymn number.
  List<Hymn> get hymns => List<Hymn>.unmodifiable(_hymns);

  /// Whether the initial empty catalog is currently loading from persistence/seeds.
  bool get isInitialLoading => _isLoading && _hymns.isEmpty;

  /// Waits for any in-flight persistence write to finish (useful in tests).
  Future<void> flush() => _pendingSave;

  /// Loads persisted hymns from [_repository] and notifies listeners.
  Future<void> load() async {
    _isLoading = true;
    try {
      final List<Hymn> loaded = await _repository.loadAll();
      _hymns
        ..clear()
        ..addAll(loaded);
      _sortByNumber();
    } finally {
      _isLoading = false;
    }
    notifyListeners();
  }

  /// Returns the hymn matching [hymnId], or `null` if not present.
  Hymn? findById(String hymnId) {
    for (final Hymn hymn in _hymns) {
      if (hymn.id == hymnId) {
        return hymn;
      }
    }
    return null;
  }

  /// Adds [hymn] to the live catalog, persists, and notifies listeners.
  void addHymn(Hymn hymn) {
    _hymns.add(hymn);
    _sortByNumber();
    _enqueueSave();
    notifyListeners();
  }

  /// Replaces the existing hymn with matching `id`, persists, and notifies listeners.
  void updateHymn(Hymn updated) {
    final int index = _hymns.indexWhere((Hymn item) => item.id == updated.id);
    if (index == -1) {
      return;
    }
    _hymns[index] = updated;
    _sortByNumber();
    _enqueueSave();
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
    _enqueueSave();
    notifyListeners();
    return true;
  }

  /// Removes the track matching [trackId] from the hymn matching [hymnId],
  /// deletes any locally managed audio file from disk, and persists.
  void removeAudioTrack(String hymnId, String trackId) {
    final int index = _hymns.indexWhere((Hymn item) => item.id == hymnId);
    if (index == -1) {
      return;
    }
    final Hymn current = _hymns[index];
    HymnAudioTrack? removed;
    final List<HymnAudioTrack> nextTracks = <HymnAudioTrack>[];
    for (final HymnAudioTrack track in current.audioTracks) {
      if (track.id == trackId) {
        removed = track;
      } else {
        nextTracks.add(track);
      }
    }
    if (removed == null) {
      return;
    }

    _hymns[index] = current.copyWith(audioTracks: nextTracks);
    final String? localPath = removed.localFilePath;
    if (localPath != null && localPath.isNotEmpty) {
      unawaited(_onDeleteLocalAudioFile(localPath));
    }
    _enqueueSave();
    notifyListeners();
  }

  void _enqueueSave() {
    final List<Hymn> snapshot = List<Hymn>.of(_hymns);
    _pendingSave = _pendingSave.then((_) => _repository.saveAll(snapshot));
  }

  void _sortByNumber() {
    _hymns.sort((Hymn a, Hymn b) => a.number.compareTo(b.number));
  }

  static Future<void> _defaultDeleteLocalFile(String path) async {
    try {
      final String resolvedPath = await resolveAudioFilePath(path);
      if (resolvedPath.isEmpty) {
        return;
      }
      final File file = File(resolvedPath);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Ignore cleanup errors so UI state stays responsive.
    }
  }
}
