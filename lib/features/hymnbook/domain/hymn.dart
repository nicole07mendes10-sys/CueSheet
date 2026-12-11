import 'package:material_ui/material_ui.dart';

/// Liturgical or service category for organizing hymns.
enum HymnCategory {
  entrance('Entrance'),
  offertory('Offertory'),
  communion('Communion'),
  recessional('Recessional'),
  general('General');

  const HymnCategory(this.label);

  /// Human-readable category label displayed in filters and badges.
  final String label;
}

/// An attached reference audio clip (e.g. Full Choir or SATB vocal part).
@immutable
final class HymnAudioTrack {
  /// Creates an immutable [HymnAudioTrack].
  const HymnAudioTrack({
    required this.id,
    required this.label,
    required this.fileNameOrUrl,
    required this.durationLabel,
  });

  /// Unique identifier within the hymn's track list.
  final String id;

  /// Part or mix name (e.g. `Full Choir`, `Soprano`, `Alto`, `Tenor`, `Bass`).
  final String label;

  /// Local file name or remote stream path.
  final String fileNameOrUrl;

  /// Formatted playback length (e.g. `3:12`).
  final String durationLabel;
}

/// A single verse, chorus, or bridge section within a [Hymn].
@immutable
final class HymnVerse {
  /// Creates an immutable [HymnVerse].
  const HymnVerse({
    required this.label,
    required this.lines,
    this.isChorus = false,
  });

  /// Section heading such as `Verse 1` or `Chorus`.
  final String label;

  /// Lyric lines containing optional inline bracketed chords like `[G]Be Thou`.
  final List<String> lines;

  /// Whether this section represents a repeated refrain/chorus.
  final bool isChorus;

  /// Returns all lyric lines stripped of inline `[Chord]` markers for search.
  String get plainLyrics =>
      lines.map(stripInlineChords).join(' ').toLowerCase();
}

/// Strictly typed immutable hymn model for CueSheet's hymnbook.
@immutable
final class Hymn {
  /// Maximum number of reference audio clips allowed per hymn.
  static const int maxAudioTracks = 5;

  /// Creates an immutable [Hymn].
  Hymn({
    required this.id,
    required this.number,
    required this.title,
    required this.authorOrTune,
    required this.musicalKey,
    required this.tempoBpm,
    required this.beats,
    required this.counts,
    required this.category,
    required List<HymnVerse> verses,
    List<HymnAudioTrack> audioTracks = const <HymnAudioTrack>[],
  }) : assert(
         audioTracks.length <= maxAudioTracks,
         'A hymn cannot exceed $maxAudioTracks reference audio tracks.',
       ),
       verses = List<HymnVerse>.unmodifiable(verses),
       audioTracks = List<HymnAudioTrack>.unmodifiable(audioTracks);

  /// Unique identifier (e.g. `hymn-104`).
  final String id;

  /// Traditional hymnal number.
  final int number;

  /// Hymn title displayed in editorial `Asul` typography.
  final String title;

  /// Author, lyricist, or traditional tune attribution.
  final String authorOrTune;

  /// Musical key (e.g. `G`, `D`, `Eb`).
  final String musicalKey;

  /// Suggested rehearsal/service tempo in beats per minute.
  final int tempoBpm;

  /// Time signature / beat pattern (e.g. `4/4`, `3/4`, `6/8`).
  final String beats;

  /// Count-in or bar cue for choir entry (e.g. `4-beat count-in`, `3 counts`).
  final String counts;

  /// Service placement category.
  final HymnCategory category;

  /// Ordered verses and choruses with inline bracketed chords.
  final List<HymnVerse> verses;

  /// Attached reference audio clips, capped at [maxAudioTracks].
  final List<HymnAudioTrack> audioTracks;

  /// Returns `true` when another audio track can still be attached.
  bool get canAddAudioTrack => audioTracks.length < maxAudioTracks;

  /// Returns a copy of this hymn with updated fields.
  Hymn copyWith({
    String? id,
    int? number,
    String? title,
    String? authorOrTune,
    String? musicalKey,
    int? tempoBpm,
    String? beats,
    String? counts,
    HymnCategory? category,
    List<HymnVerse>? verses,
    List<HymnAudioTrack>? audioTracks,
  }) {
    return Hymn(
      id: id ?? this.id,
      number: number ?? this.number,
      title: title ?? this.title,
      authorOrTune: authorOrTune ?? this.authorOrTune,
      musicalKey: musicalKey ?? this.musicalKey,
      tempoBpm: tempoBpm ?? this.tempoBpm,
      beats: beats ?? this.beats,
      counts: counts ?? this.counts,
      category: category ?? this.category,
      verses: verses ?? this.verses,
      audioTracks: audioTracks ?? this.audioTracks,
    );
  }

  /// Returns `true` when [query] matches the hymn number, title, or lyrics.
  bool matchesQuery(String query) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return true;
    }

    if (number.toString().contains(normalized)) {
      return true;
    }
    if (title.toLowerCase().contains(normalized)) {
      return true;
    }
    if (authorOrTune.toLowerCase().contains(normalized)) {
      return true;
    }
    return verses.any(
      (HymnVerse verse) => verse.plainLyrics.contains(normalized),
    );
  }
}

final RegExp _inlineChordPattern = RegExp(r'\[[^\]]+\]');
final RegExp _multiSpacePattern = RegExp(r' {2,}');

/// Removes inline `[Chord]` tokens from a lyric [line] for vocalist reading
/// and plain-text search.
String stripInlineChords(String line) {
  return line
      .replaceAll(_inlineChordPattern, '')
      .replaceAll(_multiSpacePattern, ' ')
      .trim();
}
