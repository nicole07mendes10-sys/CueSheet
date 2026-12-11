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
  /// Creates an immutable [Hymn].
  const Hymn({
    required this.id,
    required this.number,
    required this.title,
    required this.authorOrTune,
    required this.musicalKey,
    required this.tempoBpm,
    required this.timeSignature,
    required this.category,
    required this.verses,
  });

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

  /// Meter or time signature (e.g. `3/4`, `4/4`).
  final String timeSignature;

  /// Service placement category.
  final HymnCategory category;

  /// Ordered verses and choruses with inline bracketed chords.
  final List<HymnVerse> verses;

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
