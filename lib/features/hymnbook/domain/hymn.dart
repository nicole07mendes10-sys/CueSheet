import 'package:material_ui/material_ui.dart';

import '../../../core/constants/json_parsing.dart';

/// Event / occasion classification tags supported across CueSheet's Hymnbook.
const List<String> kHymnOccasions = <String>[
  'Adoration',
  'Advent & Christmas',
  'Lent',
  'Easter',
  'Funeral',
  'Mother Mary',
  'Praise & Worship',
  'Meditation & Post Communion',
  'Wedding',
];

/// Liturgical proper classification for organizing hymns.
enum HymnCategory {
  entrance('Entrance'),
  mass('Mass'),
  glory('Glory'),
  acclamation('Acclamation'),
  response('Response'),
  offertory('Offertory'),
  proclamation('Proclamation'),
  communion('Communion'),
  recessional('Recessional');

  const HymnCategory(this.label);

  /// Human-readable proper label displayed in filters, badges, and editors.
  final String label;

  /// Resolves a [HymnCategory] from its serialized [name] or label, falling
  /// back cleanly to [HymnCategory.entrance] for legacy or unknown values.
  static HymnCategory fromName(String name) {
    final String normalized = name.trim().toLowerCase();
    for (final HymnCategory value in HymnCategory.values) {
      if (value.name.toLowerCase() == normalized ||
          value.label.toLowerCase() == normalized) {
        return value;
      }
    }
    return HymnCategory.entrance;
  }
}

/// Destination visibility selected when attaching a reference audio clip.
enum AudioTrackScope {
  localOnly(
    'This Device Only',
    'Saved only on your phone; not shared with the choir.',
  ),
  choirShared(
    'Everyone in Choir',
    'Shared with the choir group (queued as Pending sync until cloud sync is added in Stage 4).',
  );

  const AudioTrackScope(this.title, this.description);

  /// Short title shown in selection controls.
  final String title;

  /// Explanatory helper text shown in the upload sheet.
  final String description;

  /// Resolves an [AudioTrackScope] from its serialized [name].
  static AudioTrackScope fromName(String? name) {
    for (final AudioTrackScope value in AudioTrackScope.values) {
      if (value.name == name) {
        return value;
      }
    }
    return AudioTrackScope.localOnly;
  }
}

/// Sync state for an attached [HymnAudioTrack].
enum AudioSyncStatus {
  localOnly,
  pendingSync,
  synced;

  /// Resolves an [AudioSyncStatus] from its serialized [name].
  static AudioSyncStatus fromName(String? name) {
    for (final AudioSyncStatus value in AudioSyncStatus.values) {
      if (value.name == name) {
        return value;
      }
    }
    return AudioSyncStatus.localOnly;
  }
}

/// An attached reference audio clip (e.g. Full Choir or SATB vocal part).
@immutable
final class HymnAudioTrack {
  /// Maximum per-track audio file size (10 MB) to keep choir devices lightweight.
  static const int maxFileSizeBytes = 10 * 1024 * 1024;

  /// Creates an immutable [HymnAudioTrack].
  const HymnAudioTrack({
    required this.id,
    required this.label,
    required this.fileNameOrUrl,
    required this.durationLabel,
    this.scope = AudioTrackScope.localOnly,
    this.syncStatus = AudioSyncStatus.localOnly,
    this.localFilePath,
    this.remoteUrl,
    this.fileSizeBytes,
  });

  /// Reconstructs a [HymnAudioTrack] from strictly typed JSON.
  factory HymnAudioTrack.fromJson(Map<String, Object?> json) {
    return HymnAudioTrack(
      id: JsonParsing.readRequiredString(json, 'id'),
      label: JsonParsing.readRequiredString(json, 'label'),
      fileNameOrUrl: JsonParsing.readRequiredString(json, 'fileNameOrUrl'),
      durationLabel: JsonParsing.readRequiredString(json, 'durationLabel'),
      scope: AudioTrackScope.fromName(
        JsonParsing.readOptionalString(json, 'scope'),
      ),
      syncStatus: AudioSyncStatus.fromName(
        JsonParsing.readOptionalString(json, 'syncStatus'),
      ),
      localFilePath: JsonParsing.readOptionalString(json, 'localFilePath'),
      remoteUrl: JsonParsing.readOptionalString(json, 'remoteUrl'),
      fileSizeBytes: JsonParsing.readOptionalInt(json, 'fileSizeBytes'),
    );
  }

  /// Unique identifier within the hymn's track list.
  final String id;

  /// Part or mix name (e.g. `Full Choir`, `Soprano`, `Alto`, `Tenor`, `Bass`).
  final String label;

  /// Local file name or remote stream label.
  final String fileNameOrUrl;

  /// Formatted playback length (e.g. `3:12`).
  final String durationLabel;

  /// Whether this clip stays on device or is queued for choir sharing.
  final AudioTrackScope scope;

  /// Current synchronization status.
  final AudioSyncStatus syncStatus;

  /// App-managed path inside the documents `audio/` directory when stored locally.
  final String? localFilePath;

  /// Remote stream URL when synced in Stage 4.
  final String? remoteUrl;

  /// File size in bytes when attached from disk.
  final int? fileSizeBytes;

  /// Whether a playable local file or remote URL is currently attached.
  bool get isPlayable =>
      (localFilePath != null && localFilePath!.isNotEmpty) ||
      (remoteUrl != null && remoteUrl!.isNotEmpty);

  /// Compact formatted size string (e.g. `2.4 MB`), or empty if unknown.
  String get formattedFileSize =>
      fileSizeBytes == null ? '' : JsonParsing.formatByteSize(fileSizeBytes!);

  /// User-facing status/scope pill label for this track.
  String get scopeBadgeLabel {
    if (!isPlayable) {
      return 'Sample';
    }
    if (scope == AudioTrackScope.localOnly) {
      return 'On Device';
    }
    return switch (syncStatus) {
      AudioSyncStatus.synced => 'Choir · Synced',
      AudioSyncStatus.pendingSync => 'Choir · Pending sync',
      AudioSyncStatus.localOnly => 'On Device',
    };
  }

  /// Serializes this track into a strictly typed JSON map.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'label': label,
      'fileNameOrUrl': fileNameOrUrl,
      'durationLabel': durationLabel,
      'scope': scope.name,
      'syncStatus': syncStatus.name,
      if (localFilePath != null) 'localFilePath': localFilePath,
      if (remoteUrl != null) 'remoteUrl': remoteUrl,
      if (fileSizeBytes != null) 'fileSizeBytes': fileSizeBytes,
    };
  }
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

  /// Reconstructs a [HymnVerse] from strictly typed JSON.
  factory HymnVerse.fromJson(Map<String, Object?> json) {
    return HymnVerse(
      label: JsonParsing.readRequiredString(json, 'label'),
      lines: JsonParsing.readStringList(json, 'lines'),
      isChorus: JsonParsing.readBool(json, 'isChorus'),
    );
  }

  /// Section heading such as `Verse 1` or `Chorus`.
  final String label;

  /// Lyric lines containing optional inline bracketed chords like `[G]Be Thou`.
  final List<String> lines;

  /// Whether this section represents a repeated refrain/chorus.
  final bool isChorus;

  /// Returns all lyric lines stripped of inline `[Chord]` markers for search.
  String get plainLyrics =>
      lines.map(stripInlineChords).join(' ').toLowerCase();

  /// Serializes this verse into a strictly typed JSON map.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'label': label,
      'lines': lines,
      'isChorus': isChorus,
    };
  }
}

/// Strictly typed immutable hymn model for CueSheet's hymnbook.
@immutable
final class Hymn {
  /// Maximum number of reference audio clips allowed per hymn.
  static const int maxAudioTracks = 5;

  static final RegExp _digitsOnlyPattern = RegExp(r'^\d+$');
  static final RegExp _timeSignaturePattern = RegExp(r'^\d+/\d+$');
  static final RegExp _legacyCountPhrasePattern = RegExp(
    r'(?:beat|count-in|counts|bar|pickup|1-2-3)',
    caseSensitive: false,
  );

  /// Returns `true` when [value] is a non-empty digits-only keyboard beat/style
  /// number (preserving leading zeros such as `077` or `045`).
  static bool isValidNumericBeats(String value) =>
      _digitsOnlyPattern.hasMatch(value.trim());

  /// Sanitizes a persisted `beats` value, stripping legacy non-numeric entries
  /// such as `"4/4"` while preserving digits-only beat numbers (`"077"`).
  static String sanitizeNumericBeats(String value) {
    final String trimmed = value.trim();
    return isValidNumericBeats(trimmed) ? trimmed : '';
  }

  static bool _shouldPromoteLegacyBeatsToCounts(
    String rawCounts,
    String rawBeats,
  ) {
    if (!_timeSignaturePattern.hasMatch(rawBeats)) {
      return false;
    }
    if (rawCounts.isEmpty) {
      return true;
    }
    return _legacyCountPhrasePattern.hasMatch(rawCounts);
  }

  /// Creates an immutable [Hymn].
  Hymn({
    required this.id,
    required this.number,
    this.code,
    this.pageNumber = '',
    required this.title,
    required this.authorOrTune,
    required this.musicalKey,
    required this.tempoBpm,
    required this.beats,
    required this.counts,
    required this.category,
    List<String> occasions = const <String>[],
    required List<HymnVerse> verses,
    List<HymnAudioTrack> audioTracks = const <HymnAudioTrack>[],
  }) : assert(
         audioTracks.length <= maxAudioTracks,
         'A hymn cannot exceed $maxAudioTracks reference audio tracks.',
       ),
       occasions = List<String>.unmodifiable(_sanitizeOccasions(occasions)),
       verses = List<HymnVerse>.unmodifiable(verses),
       audioTracks = List<HymnAudioTrack>.unmodifiable(audioTracks);

  static List<String> _sanitizeOccasions(List<String> rawOccasions) {
    final Map<String, String> allowedByLower = <String, String>{
      for (final String occasion in kHymnOccasions)
        occasion.toLowerCase(): occasion,
    };
    final Set<String> seen = <String>{};
    final List<String> cleaned = <String>[];
    for (final String item in rawOccasions) {
      final String? canonical = allowedByLower[item.trim().toLowerCase()];
      if (canonical != null && seen.add(canonical)) {
        cleaned.add(canonical);
      }
    }
    return cleaned;
  }

  /// Reconstructs a [Hymn] from strictly typed JSON.
  factory Hymn.fromJson(Map<String, Object?> json) {
    final List<Map<String, Object?>> verseMaps = JsonParsing.readObjectMapList(
      json['verses'],
      'Hymn.verses',
    );
    final Object? rawTracks = json['audioTracks'];
    final List<HymnAudioTrack> tracks = rawTracks == null
        ? const <HymnAudioTrack>[]
        : JsonParsing.readObjectMapList(rawTracks, 'Hymn.audioTracks')
              .take(maxAudioTracks)
              .map(HymnAudioTrack.fromJson)
              .toList(growable: false);
    final List<String> occasions = json['occasions'] == null
        ? const <String>[]
        : JsonParsing.readStringList(json, 'occasions');

    final _ParsedLegacyReference parsedRef = _parseLegacyNumberCodeAndPage(json);
    final String rawBeats =
        (JsonParsing.readOptionalString(json, 'beats') ?? '').trim();
    final String rawCounts =
        (JsonParsing.readOptionalString(json, 'counts') ?? '').trim();
    final String sanitizedBeats = sanitizeNumericBeats(rawBeats);
    final String migratedCounts =
        (rawBeats.isNotEmpty &&
            sanitizedBeats.isEmpty &&
            _shouldPromoteLegacyBeatsToCounts(rawCounts, rawBeats))
        ? rawBeats
        : rawCounts;

    return Hymn(
      id: JsonParsing.readRequiredString(json, 'id'),
      number: parsedRef.number,
      code: parsedRef.code,
      pageNumber: parsedRef.pageNumber,
      title: JsonParsing.readRequiredString(json, 'title'),
      authorOrTune: JsonParsing.readOptionalString(json, 'authorOrTune') ?? '',
      musicalKey: JsonParsing.readRequiredString(json, 'musicalKey'),
      tempoBpm: JsonParsing.readRequiredInt(json, 'tempoBpm'),
      beats: sanitizedBeats,
      counts: migratedCounts,
      category: HymnCategory.fromName(
        JsonParsing.readRequiredString(json, 'category'),
      ),
      occasions: occasions,
      verses: verseMaps.map(HymnVerse.fromJson).toList(growable: false),
      audioTracks: tracks,
    );
  }

  static _ParsedLegacyReference _parseLegacyNumberCodeAndPage(
    Map<String, Object?> json,
  ) {
    String resolvedPage =
        (JsonParsing.readOptionalString(json, 'pageNumber') ?? '').trim();
    String? resolvedCode = JsonParsing.readOptionalString(json, 'code')?.trim();
    if (resolvedCode != null && resolvedCode.isEmpty) {
      resolvedCode = null;
    }

    int resolvedNumber;
    final Object? rawNumber = json['number'];
    if (rawNumber is int) {
      resolvedNumber = rawNumber;
    } else if (rawNumber is num) {
      resolvedNumber = rawNumber.toInt();
    } else if (rawNumber is String) {
      final (String primary, String? trailingPage) = _splitOnFirstComma(
        rawNumber,
      );
      if (resolvedPage.isEmpty &&
          trailingPage != null &&
          trailingPage.isNotEmpty) {
        resolvedPage = trailingPage;
      }
      final int? exact = int.tryParse(primary);
      if (exact != null) {
        resolvedNumber = exact;
      } else {
        resolvedNumber = _extractSortNumber(primary);
        if (resolvedCode == null && primary.isNotEmpty) {
          resolvedCode = primary;
        }
      }
    } else {
      throw const FormatException('Expected int or String for key "number".');
    }

    if (resolvedCode != null && resolvedCode.contains(',')) {
      final (String primary, String? trailingPage) = _splitOnFirstComma(
        resolvedCode,
      );
      if (resolvedPage.isEmpty &&
          trailingPage != null &&
          trailingPage.isNotEmpty) {
        resolvedPage = trailingPage;
      }
      final int? exact = int.tryParse(primary);
      if (exact != null && exact > 0) {
        resolvedNumber = exact;
        resolvedCode = null;
      } else {
        resolvedNumber = _extractSortNumber(primary, fallback: resolvedNumber);
        resolvedCode = primary.isEmpty ? null : primary;
      }
    }

    if (resolvedCode != null && resolvedCode == '$resolvedNumber') {
      resolvedCode = null;
    }

    return _ParsedLegacyReference(
      number: resolvedNumber,
      code: resolvedCode,
      pageNumber: resolvedPage,
    );
  }

  static (String, String?) _splitOnFirstComma(String input) {
    final int commaIndex = input.indexOf(',');
    if (commaIndex == -1) {
      return (input.trim(), null);
    }
    final String first = input.substring(0, commaIndex).trim();
    final String second = input.substring(commaIndex + 1).trim();
    return (first, second.isEmpty ? null : second);
  }

  static int _extractSortNumber(String value, {int fallback = 0}) {
    final RegExpMatch? match = RegExp(r'\d+').firstMatch(value);
    if (match == null) {
      return fallback;
    }
    return int.tryParse(match.group(0)!) ?? fallback;
  }

  /// Unique identifier (e.g. `hymn-104`).
  final String id;

  /// Numeric sort key for the hymnal index (`0` when omitted in favor of page number).
  final int number;

  /// Optional alphanumeric hymnal code (e.g. `105A` or `H-12`).
  final String? code;

  /// Optional hymnal page number (e.g. `14`, `222`).
  final String pageNumber;

  /// Whether a hymn number or alphanumeric code was explicitly set.
  bool get hasHymnNumber => number > 0 || (code?.trim().isNotEmpty ?? false);

  /// Whether a page number was provided.
  bool get hasPageNumber => pageNumber.trim().isNotEmpty;

  /// Whether a valid digits-only keyboard beat/style value is present.
  bool get hasBeats => isValidNumericBeats(beats);

  /// Display hymnal identifier (`code` if provided, otherwise `'$number'`).
  String get displayNumber {
    final String trimmed = code?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : '$number';
  }

  /// Combined hymn & page reference (e.g. `#101 · p. 222`, `#101`, or `p. 222`).
  String get displayReference {
    final bool hasNum = hasHymnNumber;
    final bool hasPage = hasPageNumber;
    final String cleanPage = pageNumber.trim();
    if (hasNum && hasPage) {
      return '#$displayNumber · p. $cleanPage';
    }
    if (hasNum) {
      return '#$displayNumber';
    }
    if (hasPage) {
      return 'p. $cleanPage';
    }
    return '';
  }

  /// Hymn title displayed in editorial `Asul` typography.
  final String title;

  /// Author, lyricist, or traditional tune attribution.
  final String authorOrTune;

  /// Musical key / chord center (e.g. `G`, `D`, `Eb`).
  final String musicalKey;

  /// Suggested rehearsal/service tempo in beats per minute.
  final int tempoBpm;

  /// Keyboard numeric beat/style number (e.g. `045`, `112`), optional.
  final String beats;

  /// Count-in or meter cue for choir entry (e.g. `4 Count`, `3/4`).
  final String counts;

  /// Service placement category.
  final HymnCategory category;

  /// Optional Event / Occasion classification tags (e.g. `Christmas`, `Lent`).
  final List<String> occasions;

  /// Ordered verses and choruses with inline bracketed chords.
  final List<HymnVerse> verses;

  /// Attached reference audio clips, capped at [maxAudioTracks].
  final List<HymnAudioTrack> audioTracks;

  /// Returns `true` when another audio track can still be attached.
  bool get canAddAudioTrack => audioTracks.length < maxAudioTracks;

  /// Total bytes occupied on device by locally saved audio clips for this hymn.
  int get totalLocalAudioBytes {
    int total = 0;
    for (final HymnAudioTrack track in audioTracks) {
      if (track.localFilePath != null && track.localFilePath!.isNotEmpty) {
        total += track.fileSizeBytes ?? 0;
      }
    }
    return total;
  }

  /// Serializes this hymn into a strictly typed JSON map.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'number': number,
      if (code != null && code!.trim().isNotEmpty) 'code': code!.trim(),
      if (pageNumber.trim().isNotEmpty) 'pageNumber': pageNumber.trim(),
      'title': title,
      'authorOrTune': authorOrTune,
      'musicalKey': musicalKey,
      'tempoBpm': tempoBpm,
      'beats': beats,
      'counts': counts,
      'category': category.name,
      if (occasions.isNotEmpty) 'occasions': occasions,
      'verses': verses.map((HymnVerse verse) => verse.toJson()).toList(),
      'audioTracks': audioTracks
          .map((HymnAudioTrack track) => track.toJson())
          .toList(),
    };
  }

  /// Returns a copy of this hymn with updated fields.
  Hymn copyWith({
    String? id,
    int? number,
    String? code,
    bool clearCode = false,
    String? pageNumber,
    String? title,
    String? authorOrTune,
    String? musicalKey,
    int? tempoBpm,
    String? beats,
    String? counts,
    HymnCategory? category,
    List<String>? occasions,
    List<HymnVerse>? verses,
    List<HymnAudioTrack>? audioTracks,
  }) {
    return Hymn(
      id: id ?? this.id,
      number: number ?? this.number,
      code: clearCode ? null : (code ?? this.code),
      pageNumber: pageNumber ?? this.pageNumber,
      title: title ?? this.title,
      authorOrTune: authorOrTune ?? this.authorOrTune,
      musicalKey: musicalKey ?? this.musicalKey,
      tempoBpm: tempoBpm ?? this.tempoBpm,
      beats: beats ?? this.beats,
      counts: counts ?? this.counts,
      category: category ?? this.category,
      occasions: occasions ?? this.occasions,
      verses: verses ?? this.verses,
      audioTracks: audioTracks ?? this.audioTracks,
    );
  }

  /// Returns `true` when [query] matches the hymn number, code, page number,
  /// title, author, occasion tags, or lyrics.
  bool matchesQuery(String query) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return true;
    }

    if ((hasHymnNumber &&
            (displayNumber.toLowerCase().contains(normalized) ||
                number.toString().contains(normalized))) ||
        (hasPageNumber &&
            (pageNumber.trim().toLowerCase().contains(normalized) ||
                'p. ${pageNumber.trim()}'.toLowerCase().contains(normalized)))) {
      return true;
    }
    if (title.toLowerCase().contains(normalized)) {
      return true;
    }
    if (authorOrTune.toLowerCase().contains(normalized)) {
      return true;
    }
    if (occasions.any(
      (String tag) => tag.toLowerCase().contains(normalized),
    )) {
      return true;
    }
    return verses.any(
      (HymnVerse verse) => verse.plainLyrics.contains(normalized),
    );
  }
}

final RegExp _inlineChordPattern = RegExp(r'\[[^\]]+\]');
final RegExp _multiSpacePattern = RegExp(r' {2,}');

@immutable
final class _ParsedLegacyReference {
  const _ParsedLegacyReference({
    required this.number,
    required this.code,
    required this.pageNumber,
  });

  final int number;
  final String? code;
  final String pageNumber;
}

/// Removes inline `[Chord]` tokens from a lyric [line] for vocalist reading
/// and plain-text search.
String stripInlineChords(String line) {
  return line
      .replaceAll(_inlineChordPattern, '')
      .replaceAll(_multiSpacePattern, ' ')
      .trim();
}
