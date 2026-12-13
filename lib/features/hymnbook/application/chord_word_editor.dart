import 'package:material_ui/material_ui.dart';

import '../domain/hymn.dart';

/// Standard chromatic root spellings shown in the chord editor dropdowns.
const List<String> chordRootNotes = <String>[
  'C',
  'C#',
  'Db',
  'D',
  'D#',
  'Eb',
  'E',
  'F',
  'F#',
  'Gb',
  'G',
  'G#',
  'Ab',
  'A',
  'A#',
  'Bb',
  'B',
];

/// Display label + suffix pair for a chord quality dropdown option.
@immutable
final class ChordQualityOption {
  /// Creates an immutable [ChordQualityOption].
  const ChordQualityOption({required this.label, required this.suffix});

  /// Human-readable quality label shown in the dropdown.
  final String label;

  /// Symbol suffix appended after the root note (e.g. `""`, `"m"`, `"maj7"`).
  final String suffix;
}

/// Supported chord types / qualities ordered for quick choir selection.
const List<ChordQualityOption> chordQualityOptions = <ChordQualityOption>[
  ChordQualityOption(label: 'Major', suffix: ''),
  ChordQualityOption(label: 'Minor (m)', suffix: 'm'),
  ChordQualityOption(label: 'Seventh (7)', suffix: '7'),
  ChordQualityOption(label: 'Major 7th (maj7)', suffix: 'maj7'),
  ChordQualityOption(label: 'Minor 7th (m7)', suffix: 'm7'),
  ChordQualityOption(label: 'Suspended 2nd (sus2)', suffix: 'sus2'),
  ChordQualityOption(label: 'Suspended 4th (sus4)', suffix: 'sus4'),
  ChordQualityOption(label: '7th Sus4 (7sus4)', suffix: '7sus4'),
  ChordQualityOption(label: 'Augmented (aug)', suffix: 'aug'),
  ChordQualityOption(label: 'Diminished (dim)', suffix: 'dim'),
  ChordQualityOption(label: 'Diminished 7th (dim7)', suffix: 'dim7'),
  ChordQualityOption(label: 'Half-Diminished (m7b5)', suffix: 'm7b5'),
  ChordQualityOption(label: 'Add 9 (add9)', suffix: 'add9'),
  ChordQualityOption(label: 'Sixth (6)', suffix: '6'),
  ChordQualityOption(label: 'Minor 6th (m6)', suffix: 'm6'),
  ChordQualityOption(label: 'Ninth (9)', suffix: '9'),
  ChordQualityOption(label: 'Minor 9th (m9)', suffix: 'm9'),
  ChordQualityOption(label: 'Power (5)', suffix: '5'),
];

/// Decomposed chord symbol used to pre-populate Root, Chord Type, and Bass
/// dropdowns when editing an existing chord.
@immutable
final class ParsedChord {
  /// Creates an immutable [ParsedChord].
  const ParsedChord({
    required this.root,
    required this.qualitySuffix,
    this.bassNote,
  });

  /// Normalized root note (one of [chordRootNotes]).
  final String root;

  /// Quality suffix (e.g. `""`, `"m"`, `"m7"`, `"aug"`).
  final String qualitySuffix;

  /// Optional slash bass note (one of [chordRootNotes]), or `null`.
  final String? bassNote;

  /// Composes the canonical chord string (e.g. `F#m7`, `D/F#`).
  String get symbol => buildChordSymbol(
    root: root,
    qualitySuffix: qualitySuffix,
    bassNote: bassNote,
  );
}

/// Composes a chord symbol from [root], [qualitySuffix], and optional [bassNote].
String buildChordSymbol({
  required String root,
  String qualitySuffix = '',
  String? bassNote,
}) {
  final String cleanRoot = root.trim();
  if (cleanRoot.isEmpty) {
    return '';
  }
  final String cleanQuality = qualitySuffix.trim();
  final String cleanBass = bassNote?.trim() ?? '';
  if (cleanBass.isEmpty) {
    return '$cleanRoot$cleanQuality';
  }
  return '$cleanRoot$cleanQuality/$cleanBass';
}

/// Parses an existing [chord] symbol (e.g. `"Gm7"`, `"Bbaug"`, `"D/F#"`) into
/// its root, quality suffix, and optional bass note, or `null` if invalid.
ParsedChord? parseChordSymbol(String chord) {
  final String trimmed = chord.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  String mainPart = trimmed;
  String? normalizedBass;

  final int slashIndex = trimmed.indexOf('/');
  if (slashIndex != -1) {
    mainPart = trimmed.substring(0, slashIndex).trim();
    final String rawBass = trimmed.substring(slashIndex + 1).trim();
    if (rawBass.isEmpty) {
      return null;
    }
    normalizedBass = _normalizeNoteToken(rawBass);
    if (normalizedBass == null) {
      return null;
    }
  }

  final RegExpMatch? match = RegExp(
    r'^([A-Ga-g])([#b]?)(.*)$',
  ).firstMatch(mainPart);
  if (match == null) {
    return null;
  }

  final String rawRoot = '${match.group(1)!}${match.group(2)!}';
  final String? normalizedRoot = _normalizeNoteToken(rawRoot);
  if (normalizedRoot == null) {
    return null;
  }

  final String qualitySuffix = match.group(3)!.trim();
  return ParsedChord(
    root: normalizedRoot,
    qualitySuffix: qualitySuffix,
    bassNote: normalizedBass,
  );
}

/// Normalizes a hymn's `musicalKey` field (e.g. `"Key of G"`, `"Am"`, `"Eb major"`)
/// into a valid root note from [chordRootNotes], defaulting to `"G"`.
String normalizeMusicalKeyRoot(String musicalKey) {
  String cleaned = musicalKey.trim();
  if (cleaned.isEmpty) {
    return 'G';
  }
  cleaned = cleaned.replaceFirst(RegExp(r'^key\s+of\s+', caseSensitive: false), '');
  final RegExpMatch? match = RegExp(
    r'^([A-Ga-g])([#b]?)',
  ).firstMatch(cleaned.trim());
  if (match == null) {
    return 'G';
  }
  return _normalizeNoteToken('${match.group(1)!}${match.group(2)!}') ?? 'G';
}

/// Returns common diatonic quick-pick chords (I, ii, iii, IV, V, vi, V7, V/3)
/// for [musicalKey] (or relative minor keys such as `Am`, `Em`).
List<String> diatonicQuickPicksForKey(String musicalKey) {
  final String normalizedInput = musicalKey
      .trim()
      .replaceFirst(RegExp(r'^key\s+of\s+', caseSensitive: false), '')
      .trim();

  final RegExpMatch? minorMatch = RegExp(
    r'^([A-Ga-g])([#b]?)\s*(?:m|min|minor)\b',
    caseSensitive: false,
  ).firstMatch(normalizedInput);
  if (minorMatch != null) {
    final String minorRoot =
        _normalizeNoteToken('${minorMatch.group(1)!}${minorMatch.group(2)!}') ??
        'A';
    final List<String>? minorPicks = _minorKeyQuickPicks[minorRoot];
    if (minorPicks != null) {
      return minorPicks;
    }
  }

  final String majorRoot = normalizeMusicalKeyRoot(normalizedInput);
  return _majorKeyQuickPicks[majorRoot] ?? _majorKeyQuickPicks['C']!;
}

const Map<String, List<String>> _majorKeyQuickPicks = <String, List<String>>{
  'C': <String>['C', 'Dm', 'Em', 'F', 'G', 'Am', 'G7', 'G/B'],
  'C#': <String>['C#', 'D#m', 'Fm', 'F#', 'G#', 'A#m', 'G#7', 'G#/C'],
  'Db': <String>['Db', 'Ebm', 'Fm', 'Gb', 'Ab', 'Bbm', 'Ab7', 'Ab/C'],
  'D': <String>['D', 'Em', 'F#m', 'G', 'A', 'Bm', 'A7', 'A/C#'],
  'D#': <String>['Eb', 'Fm', 'Gm', 'Ab', 'Bb', 'Cm', 'Bb7', 'Bb/D'],
  'Eb': <String>['Eb', 'Fm', 'Gm', 'Ab', 'Bb', 'Cm', 'Bb7', 'Bb/D'],
  'E': <String>['E', 'F#m', 'G#m', 'A', 'B', 'C#m', 'B7', 'B/D#'],
  'F': <String>['F', 'Gm', 'Am', 'Bb', 'C', 'Dm', 'C7', 'C/E'],
  'F#': <String>['F#', 'G#m', 'A#m', 'B', 'C#', 'D#m', 'C#7', 'C#/F'],
  'Gb': <String>['Gb', 'Abm', 'Bbm', 'B', 'Db', 'Ebm', 'Db7', 'Db/F'],
  'G': <String>['G', 'Am', 'Bm', 'C', 'D', 'Em', 'D7', 'D/F#'],
  'G#': <String>['Ab', 'Bbm', 'Cm', 'Db', 'Eb', 'Fm', 'Eb7', 'Eb/G'],
  'Ab': <String>['Ab', 'Bbm', 'Cm', 'Db', 'Eb', 'Fm', 'Eb7', 'Eb/G'],
  'A': <String>['A', 'Bm', 'C#m', 'D', 'E', 'F#m', 'E7', 'E/G#'],
  'A#': <String>['Bb', 'Cm', 'Dm', 'Eb', 'F', 'Gm', 'F7', 'F/A'],
  'Bb': <String>['Bb', 'Cm', 'Dm', 'Eb', 'F', 'Gm', 'F7', 'F/A'],
  'B': <String>['B', 'C#m', 'D#m', 'E', 'F#', 'G#m', 'F#7', 'F#/A#'],
};

const Map<String, List<String>> _minorKeyQuickPicks = <String, List<String>>{
  'A': <String>['Am', 'Dm', 'Em', 'C', 'F', 'G', 'E7', 'G/B'],
  'E': <String>['Em', 'Am', 'Bm', 'G', 'C', 'D', 'B7', 'D/F#'],
  'D': <String>['Dm', 'Gm', 'Am', 'F', 'Bb', 'C', 'A7', 'C/E'],
  'B': <String>['Bm', 'Em', 'F#m', 'D', 'G', 'A', 'F#7', 'A/C#'],
  'F#': <String>['F#m', 'Bm', 'C#m', 'A', 'D', 'E', 'C#7', 'E/G#'],
  'C': <String>['Cm', 'Fm', 'Gm', 'Eb', 'Ab', 'Bb', 'G7', 'Bb/D'],
  'G': <String>['Gm', 'Cm', 'Dm', 'Bb', 'Eb', 'F', 'D7', 'F/A'],
};

String? _normalizeNoteToken(String raw) {
  final RegExpMatch? match = RegExp(
    r'^([A-Ga-g])([#b]?)$',
  ).firstMatch(raw.trim());
  if (match == null) {
    return null;
  }
  final String normalized = '${match.group(1)!.toUpperCase()}${match.group(2)!}';
  if (chordRootNotes.contains(normalized)) {
    return normalized;
  }
  return switch (normalized) {
    'E#' => 'F',
    'B#' => 'C',
    'Fb' => 'E',
    'Cb' => 'B',
    _ => null,
  };
}

const List<String> _sharpScale = <String>[
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];

const List<String> _flatScale = <String>[
  'C',
  'Db',
  'D',
  'Eb',
  'E',
  'F',
  'Gb',
  'G',
  'Ab',
  'A',
  'Bb',
  'B',
];

const Map<String, int> _notePitchClasses = <String, int>{
  'C': 0,
  'B#': 0,
  'C#': 1,
  'Db': 1,
  'D': 2,
  'D#': 3,
  'Eb': 3,
  'E': 4,
  'Fb': 4,
  'F': 5,
  'E#': 5,
  'F#': 6,
  'Gb': 6,
  'G': 7,
  'G#': 8,
  'Ab': 8,
  'A': 9,
  'A#': 10,
  'Bb': 10,
  'B': 11,
  'Cb': 11,
};

const Set<String> _sharpMajorKeys = <String>{
  'G',
  'D',
  'A',
  'E',
  'B',
  'F#',
  'C#',
  'D#',
  'G#',
  'A#',
};

const Set<String> _sharpMinorKeys = <String>{
  'A',
  'E',
  'B',
  'F#',
  'C#',
  'G#',
  'D#',
  'A#',
};

/// Steps a semitone offset cleanly by [delta], wrapping within `-6..+6` so
/// repeated `+` or `-` taps cycle through all 12 chromatic keys without getting stuck.
int stepTransposeOffset(int current, int delta) {
  final int candidate = current + delta;
  if (candidate == -6 || candidate == 6) {
    return candidate;
  }
  int normalized = ((candidate % 12) + 12) % 12;
  if (normalized > 6) {
    normalized -= 12;
  }
  return normalized;
}

/// Returns whether chords in [musicalKey] should prefer flat spellings
/// (e.g. `F`, `Bb`, `Eb`, `Ab`, `Db`, `Gb`, `Dm`, `Gm`, `Cm`, `Fm`, `Bbm`,
/// and `C` for natural/choir flat spellings) vs sharp spellings (`G`, `D`, `A`,
/// `E`, `B`, `F#`, `C#`, `Em`, `Bm`, `F#m`, `C#m`, `G#m`).
bool prefersFlatsForKey(String musicalKey) {
  final _ParsedKeyName? parsed = _parseKeyName(musicalKey);
  if (parsed == null) {
    return false;
  }
  if (parsed.isMinor) {
    return !_sharpMinorKeys.contains(parsed.root);
  }
  return !_sharpMajorKeys.contains(parsed.root);
}

/// Shifts [musicalKey] chromatically by [semitones], preserving labels such as
/// `Dm`, `F#m`, `F Major`, `D Minor`, or `Key of G` and choosing natural
/// choir sharp/flat key spellings.
String transposeKeyName(String musicalKey, int semitones) {
  final String trimmed = musicalKey.trim();
  if (trimmed.isEmpty || semitones % 12 == 0) {
    return trimmed;
  }

  final _ParsedKeyName? parsed = _parseKeyName(trimmed);
  if (parsed == null) {
    return trimmed;
  }

  final int? rootPitch = _notePitchClasses[parsed.root];
  if (rootPitch == null) {
    return trimmed;
  }

  final int targetPitch = ((rootPitch + semitones) % 12 + 12) % 12;
  final String nextRoot = _canonicalTargetKeyRoot(
    targetPitch,
    isMinor: parsed.isMinor,
    semitones: semitones,
  );
  return '${parsed.prefix}$nextRoot${parsed.suffix}';
}

/// Transposes a single [chord] symbol chromatically by [semitones], shifting
/// both its root note and any optional slash bass note while preserving all
/// qualities and extensions.
String transposeChordSymbol(
  String chord,
  int semitones, {
  bool preferFlats = false,
}) {
  final String trimmed = chord.trim();
  if (trimmed.isEmpty || semitones % 12 == 0) {
    return trimmed;
  }

  final ParsedChord? parsed = parseChordSymbol(trimmed);
  if (parsed == null) {
    return chord;
  }

  final String nextRoot = _transposeNoteName(
    parsed.root,
    semitones,
    preferFlats: preferFlats,
  );
  final String? nextBass = parsed.bassNote == null
      ? null
      : _transposeNoteName(
          parsed.bassNote!,
          semitones,
          preferFlats: preferFlats,
        );

  return buildChordSymbol(
    root: nextRoot,
    qualitySuffix: parsed.qualitySuffix,
    bassNote: nextBass,
  );
}

/// Transposes every `[Chord]` token in [rawLyrics] by [semitones], using the
/// target key's sharp/flat spelling derived from [sourceKey] (or direction when
/// omitted), leaving lyrics, punctuation, and section headers untouched.
String transposeInlineLyrics(
  String rawLyrics,
  int semitones, {
  String? sourceKey,
}) {
  if (rawLyrics.isEmpty || semitones % 12 == 0) {
    return rawLyrics;
  }
  final bool preferFlats = _resolvePreferFlats(
    semitones: semitones,
    sourceKey: sourceKey,
  );
  return _transposeStringWithPreference(rawLyrics, semitones, preferFlats);
}

/// Transposes all inline `[Chord]` markers across [verses] by [semitones] for
/// live non-destructive key shifting in `HymnReaderScreen`.
List<HymnVerse> transposeHymnVerses(
  List<HymnVerse> verses,
  int semitones, {
  String? sourceKey,
}) {
  if (verses.isEmpty || semitones % 12 == 0) {
    return verses;
  }
  final bool preferFlats = _resolvePreferFlats(
    semitones: semitones,
    sourceKey: sourceKey,
  );
  return verses
      .map(
        (HymnVerse verse) => HymnVerse(
          label: verse.label,
          isChorus: verse.isChorus,
          lines: verse.lines
              .map(
                (String line) => _transposeStringWithPreference(
                  line,
                  semitones,
                  preferFlats,
                ),
              )
              .toList(growable: false),
        ),
      )
      .toList(growable: false);
}

bool _resolvePreferFlats({required int semitones, String? sourceKey}) {
  if (sourceKey != null && sourceKey.trim().isNotEmpty) {
    final String targetKey = transposeKeyName(sourceKey, semitones);
    return prefersFlatsForKey(targetKey);
  }
  return semitones < 0;
}

String _transposeStringWithPreference(
  String input,
  int semitones,
  bool preferFlats,
) {
  return input.replaceAllMapped(_inlineChordRegex, (Match match) {
    final String rawInner = match.group(1) ?? '';
    final String shifted = transposeChordSymbol(
      rawInner,
      semitones,
      preferFlats: preferFlats,
    );
    return '[$shifted]';
  });
}

String _transposeNoteName(
  String note,
  int semitones, {
  required bool preferFlats,
}) {
  final int? pitch = _notePitchClasses[note];
  if (pitch == null) {
    return note;
  }
  final int nextPitch = ((pitch + semitones) % 12 + 12) % 12;
  return preferFlats ? _flatScale[nextPitch] : _sharpScale[nextPitch];
}

String _canonicalTargetKeyRoot(
  int pitchClass, {
  required bool isMinor,
  required int semitones,
}) {
  if (isMinor) {
    return switch (pitchClass) {
      0 => 'C',
      1 => 'C#',
      2 => 'D',
      3 => 'Eb',
      4 => 'E',
      5 => 'F',
      6 => 'F#',
      7 => 'G',
      8 => 'G#',
      9 => 'A',
      10 => 'Bb',
      11 => 'B',
      _ => 'A',
    };
  }
  return switch (pitchClass) {
    0 => 'C',
    1 => 'Db',
    2 => 'D',
    3 => 'Eb',
    4 => 'E',
    5 => 'F',
    6 => semitones < 0 ? 'Gb' : 'F#',
    7 => 'G',
    8 => 'Ab',
    9 => 'A',
    10 => 'Bb',
    11 => 'B',
    _ => 'C',
  };
}

@immutable
final class _ParsedKeyName {
  const _ParsedKeyName({
    required this.prefix,
    required this.root,
    required this.suffix,
    required this.isMinor,
  });

  final String prefix;
  final String root;
  final String suffix;
  final bool isMinor;
}

_ParsedKeyName? _parseKeyName(String musicalKey) {
  final String trimmed = musicalKey.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  String prefix = '';
  String remainder = trimmed;
  final RegExpMatch? prefixMatch = RegExp(
    r'^(key\s+of\s+)(.+)$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  if (prefixMatch != null) {
    prefix = prefixMatch.group(1)!;
    remainder = prefixMatch.group(2)!.trim();
  }

  final RegExpMatch? noteMatch = RegExp(
    r'^([A-Ga-g])([#b]?)(.*)$',
  ).firstMatch(remainder);
  if (noteMatch == null) {
    return null;
  }

  final String rawRoot =
      '${noteMatch.group(1)!.toUpperCase()}${noteMatch.group(2)!}';
  final String suffix = noteMatch.group(3)!;
  final bool isMinor = RegExp(
    r'^\s*(?:m(?!aj)|min|minor)\b',
    caseSensitive: false,
  ).hasMatch(suffix);
  final String normalizedRoot = _normalizeNoteToken(rawRoot) ?? rawRoot;

  return _ParsedKeyName(
    prefix: prefix,
    root: normalizedRoot,
    suffix: suffix,
    isMinor: isMinor,
  );
}

/// A single tappable lyric chunk (full word or syllable segment) with an optional
/// leading `[Chord]`.
@immutable
final class ChordWordToken {
  /// Creates an immutable [ChordWordToken].
  const ChordWordToken({
    required this.word,
    this.chord,
    this.attachedToNext = false,
  });

  /// Leading chord symbol placed directly above [word], or `null` / empty.
  final String? chord;

  /// Lyric word or syllable segment (including adjacent punctuation such as
  /// `"Come,"` or `"Al"` / `"mighty!"`).
  final String word;

  /// Whether this chunk connects directly to the next token without a space
  /// (used for internal syllable chords like `won[D]derful`).
  final bool attachedToNext;

  /// Whether a non-empty chord is assigned to this token.
  bool get hasChord => chord != null && chord!.trim().isNotEmpty;

  /// Returns a copy of this token with [nextChord] assigned (or cleared when `null`).
  ChordWordToken copyWithChord(String? nextChord) {
    final String? normalized = nextChord?.trim();
    return ChordWordToken(
      word: word,
      chord: (normalized == null || normalized.isEmpty) ? null : normalized,
      attachedToNext: attachedToNext,
    );
  }

  /// Serializes this token back into inline `[Chord]word` text.
  String serialize() {
    if (hasChord) {
      return '[${chord!.trim()}]$word';
    }
    return word;
  }
}

/// One lyric line composed of ordered [ChordWordToken]s.
@immutable
final class ChordLine {
  /// Creates an immutable [ChordLine].
  const ChordLine(this.tokens);

  /// Ordered word/syllable tokens on this line.
  final List<ChordWordToken> tokens;

  /// Groups tokens into visual word clusters so internal syllable chords stay
  /// visually attached on the same wrapped line while keeping every chunk tappable.
  List<List<int>> groupedTokenIndices() {
    final List<List<int>> groups = <List<int>>[];
    List<int> current = <int>[];
    for (int i = 0; i < tokens.length; i++) {
      current.add(i);
      if (!tokens[i].attachedToNext) {
        groups.add(current);
        current = <int>[];
      }
    }
    if (current.isNotEmpty) {
      groups.add(current);
    }
    return groups;
  }

  /// Serializes all tokens on this line preserving word spaces and mid-word joins.
  String serialize() {
    if (tokens.isEmpty) {
      return '';
    }
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < tokens.length; i++) {
      final ChordWordToken token = tokens[i];
      buffer.write(token.serialize());
      if (!token.attachedToNext && i < tokens.length - 1) {
        buffer.write(' ');
      }
    }
    return buffer.toString();
  }
}

/// A hymn section (e.g. `Verse 1`, `Chorus`, `Bridge`) inside a [ChordDocument].
@immutable
final class ChordSection {
  /// Creates an immutable [ChordSection].
  const ChordSection({
    required this.label,
    required this.rawHeader,
    required this.isChorus,
    required this.lines,
  });

  /// Display heading shown in the chord editor card (e.g. `"Verse 1"`, `"Chorus"`).
  final String label;

  /// Original standalone header line (e.g. `"Verse 1:"`) when present, or `null`.
  final String? rawHeader;

  /// Whether this section is a chorus/refrain.
  final bool isChorus;

  /// Ordered lyric lines in this section.
  final List<ChordLine> lines;

  /// Serializes this section, preserving [rawHeader] when originally present.
  String serialize() {
    final List<String> outputLines = <String>[
      ?rawHeader,
      ...lines.map((ChordLine line) => line.serialize()),
    ];
    return outputLines.join('\n');
  }
}

/// Editable full-hymn document of sections and tappable word-chord tokens.
@immutable
final class ChordDocument {
  /// Creates an immutable [ChordDocument].
  const ChordDocument(this.sections);

  /// Ordered sections making up the hymn.
  final List<ChordSection> sections;

  /// Returns an updated document with the token at ([sectionIndex], [lineIndex],
  /// [tokenIndex]) updated to [chord] (`null` or empty removes the chord).
  ChordDocument withTokenChord({
    required int sectionIndex,
    required int lineIndex,
    required int tokenIndex,
    required String? chord,
  }) {
    final List<ChordSection> nextSections = <ChordSection>[];
    for (int s = 0; s < sections.length; s++) {
      final ChordSection section = sections[s];
      if (s != sectionIndex) {
        nextSections.add(section);
        continue;
      }

      final List<ChordLine> nextLines = <ChordLine>[];
      for (int l = 0; l < section.lines.length; l++) {
        final ChordLine line = section.lines[l];
        if (l != lineIndex) {
          nextLines.add(line);
          continue;
        }

        final List<ChordWordToken> nextTokens = <ChordWordToken>[];
        for (int t = 0; t < line.tokens.length; t++) {
          final ChordWordToken token = line.tokens[t];
          nextTokens.add(
            t == tokenIndex ? token.copyWithChord(chord) : token,
          );
        }
        nextLines.add(ChordLine(List<ChordWordToken>.unmodifiable(nextTokens)));
      }

      nextSections.add(
        ChordSection(
          label: section.label,
          rawHeader: section.rawHeader,
          isChorus: section.isChorus,
          lines: List<ChordLine>.unmodifiable(nextLines),
        ),
      );
    }

    return ChordDocument(List<ChordSection>.unmodifiable(nextSections));
  }

  /// Returns a copy of this document with every assigned chord transposed
  /// chromatically by [semitones] using [preferFlats].
  ChordDocument transposed(int semitones, {required bool preferFlats}) {
    if (semitones % 12 == 0) {
      return this;
    }
    return ChordDocument(
      List<ChordSection>.unmodifiable(
        sections.map(
          (ChordSection section) => ChordSection(
            label: section.label,
            rawHeader: section.rawHeader,
            isChorus: section.isChorus,
            lines: List<ChordLine>.unmodifiable(
              section.lines.map(
                (ChordLine line) => ChordLine(
                  List<ChordWordToken>.unmodifiable(
                    line.tokens.map(
                      (ChordWordToken token) => token.hasChord
                          ? token.copyWithChord(
                              transposeChordSymbol(
                                token.chord!,
                                semitones,
                                preferFlats: preferFlats,
                              ),
                            )
                          : token,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Serializes all sections back into blank-line separated editor text.
  String serialize() {
    return sections
        .map((ChordSection section) => section.serialize())
        .join('\n\n');
  }
}

final RegExp _inlineChordRegex = RegExp(r'\[([^\]]+)\]');
final RegExp _sectionHeaderLineRegex = RegExp(
  r'^(verse(?:\s+\d+)?|chorus|refrain|bridge|pre[-\s]?chorus|coda|ending|intro|outro|tag)\s*:$',
  caseSensitive: false,
);

/// Parses raw hymn lyrics (with optional section headers and `[Chord]` tokens)
/// into an editable [ChordDocument].
ChordDocument parseChordDocument(String rawText) {
  final List<String> rawLines = rawText
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');

  final List<List<String>> blocks = <List<String>>[];
  List<String> current = <String>[];

  for (final String rawLine in rawLines) {
    final String line = rawLine.trim();
    if (line.isEmpty) {
      if (current.isNotEmpty) {
        blocks.add(current);
        current = <String>[];
      }
      continue;
    }
    if (current.isNotEmpty && _sectionHeaderLineRegex.hasMatch(line)) {
      blocks.add(current);
      current = <String>[];
    }
    current.add(line);
  }
  if (current.isNotEmpty) {
    blocks.add(current);
  }

  final List<ChordSection> sections = <ChordSection>[];
  int fallbackVerseNumber = 1;

  for (final List<String> block in blocks) {
    if (block.isEmpty) {
      continue;
    }

    String? rawHeader;
    String displayLabel;
    bool isChorus = false;
    List<String> lyricLines;

    if (_sectionHeaderLineRegex.hasMatch(block.first)) {
      rawHeader = block.first;
      displayLabel = block.first.substring(0, block.first.length - 1).trim();
      final String lower = displayLabel.toLowerCase();
      isChorus = lower.contains('chorus') || lower.contains('refrain');
      lyricLines = block.sublist(1);
    } else {
      displayLabel = 'Verse $fallbackVerseNumber';
      fallbackVerseNumber++;
      lyricLines = block;
    }

    if (lyricLines.isEmpty) {
      continue;
    }

    final List<ChordLine> parsedLines = lyricLines
        .map(parseChordLine)
        .where((ChordLine line) => line.tokens.isNotEmpty)
        .toList(growable: false);

    if (parsedLines.isEmpty) {
      continue;
    }

    sections.add(
      ChordSection(
        label: displayLabel,
        rawHeader: rawHeader,
        isChorus: isChorus,
        lines: List<ChordLine>.unmodifiable(parsedLines),
      ),
    );
  }

  return ChordDocument(List<ChordSection>.unmodifiable(sections));
}

/// Tokenizes a single lyric [rawLine] containing optional `[Chord]` annotations
/// into editable [ChordWordToken]s, preserving internal syllable chords.
ChordLine parseChordLine(String rawLine) {
  final String line = rawLine.trim();
  if (line.isEmpty) {
    return const ChordLine(<ChordWordToken>[]);
  }

  final List<_RawSegment> segments = <_RawSegment>[];
  int cursor = 0;
  String pendingChord = '';

  for (final RegExpMatch match in _inlineChordRegex.allMatches(line)) {
    final String textBefore = line.substring(cursor, match.start);
    if (textBefore.isNotEmpty || pendingChord.isNotEmpty) {
      segments.add(_RawSegment(pendingChord, textBefore));
    }
    pendingChord = (match.group(1) ?? '').trim();
    cursor = match.end;
  }
  final String tail = line.substring(cursor);
  if (tail.isNotEmpty || pendingChord.isNotEmpty) {
    segments.add(_RawSegment(pendingChord, tail));
  }

  final List<ChordWordToken> tokens = <ChordWordToken>[];

  for (int segIdx = 0; segIdx < segments.length; segIdx++) {
    final _RawSegment segment = segments[segIdx];
    final String? chord = segment.chord.isEmpty ? null : segment.chord;
    final String text = segment.text;

    if (text.isEmpty) {
      if (chord != null) {
        tokens.add(ChordWordToken(chord: chord, word: ''));
      }
      continue;
    }

    final bool startsWithSpace = RegExp(r'^\s').hasMatch(text);
    final bool endsWithSpace = RegExp(r'\s$').hasMatch(text);
    final List<String> words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList(growable: false);

    if (words.isEmpty) {
      // Segment contained only whitespace (e.g. `[G] Praise`).
      if (chord != null) {
        tokens.add(ChordWordToken(chord: chord, word: ''));
      }
      continue;
    }

    if (startsWithSpace && chord != null) {
      // Chord was separated by whitespace before the word (`[G] Praise`).
      tokens.add(ChordWordToken(chord: chord, word: ''));
      for (int i = 0; i < words.length; i++) {
        final bool attachToNextSegment =
            i == words.length - 1 &&
            !endsWithSpace &&
            segIdx < segments.length - 1;
        tokens.add(
          ChordWordToken(
            word: words[i],
            attachedToNext: attachToNextSegment,
          ),
        );
      }
      continue;
    }

    for (int i = 0; i < words.length; i++) {
      final bool isFirst = i == 0;
      final bool attachToNextSegment =
          i == words.length - 1 &&
          !endsWithSpace &&
          segIdx < segments.length - 1;
      tokens.add(
        ChordWordToken(
          chord: isFirst ? chord : null,
          word: words[i],
          attachedToNext: attachToNextSegment,
        ),
      );
    }
  }

  return ChordLine(List<ChordWordToken>.unmodifiable(tokens));
}

@immutable
final class _RawSegment {
  const _RawSegment(this.chord, this.text);

  final String chord;
  final String text;
}
