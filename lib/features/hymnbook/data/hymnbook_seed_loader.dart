import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/json_parsing.dart';
import '../application/hymn_ocr_formatter.dart';
import '../domain/hymn.dart';

/// Contract for loading CueSheet's bundled offline hymnbook seed catalog.
abstract interface class HymnbookSeedLoader {
  /// Loads and parses bundled [Hymn] records, returning an empty list if
  /// unavailable or unreadable.
  Future<List<Hymn>> loadSeedHymns();
}

/// Asset-backed [HymnbookSeedLoader] reading `assets/data/hymnbook_seed.json`.
class AssetHymnbookSeedLoader implements HymnbookSeedLoader {
  /// Creates an [AssetHymnbookSeedLoader] with an optional injectable [bundle]
  /// (defaulting to [rootBundle]).
  const AssetHymnbookSeedLoader({
    this.bundle,
    this.assetPath = defaultSeedAssetPath,
  });

  /// Bundled asset path registered in `pubspec.yaml`.
  static const String defaultSeedAssetPath = 'assets/data/hymnbook_seed.json';

  /// Optional asset bundle override for tests (defaults to [rootBundle]).
  final AssetBundle? bundle;

  /// Asset path loaded from [bundle] or [rootBundle].
  final String assetPath;

  @override
  Future<List<Hymn>> loadSeedHymns() async {
    final AssetBundle effectiveBundle;
    try {
      effectiveBundle = bundle ?? rootBundle;
    } on FlutterError {
      return const <Hymn>[];
    } on AssertionError {
      return const <Hymn>[];
    }

    final String raw;
    try {
      raw = await effectiveBundle.loadString(assetPath);
    } on FlutterError {
      return const <Hymn>[];
    } on MissingPluginException {
      return const <Hymn>[];
    } on AssertionError {
      return const <Hymn>[];
    } on Object {
      return const <Hymn>[];
    }

    if (raw.trim().isEmpty) {
      return const <Hymn>[];
    }
    return parseSeedHymnsJson(raw);
  }

  /// Parses raw seed JSON content into strictly typed [Hymn] instances.
  static List<Hymn> parseSeedHymnsJson(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return const <Hymn>[];
    }

    final List<Map<String, Object?>> rawEntries;
    try {
      if (decoded is List<Object?>) {
        rawEntries = JsonParsing.readObjectMapList(decoded, 'hymnbook_seed');
      } else {
        final Map<String, Object?> root = JsonParsing.asObjectMap(
          decoded,
          'hymnbook_seed',
        );
        rawEntries = JsonParsing.readObjectMapList(
          root['hymns'],
          'hymnbook_seed.hymns',
        );
      }
    } on FormatException {
      return const <Hymn>[];
    }

    final List<Hymn> parsed = <Hymn>[];
    for (final Map<String, Object?> entry in rawEntries) {
      final Hymn? hymn = parseSeedHymnEntry(entry);
      if (hymn != null) {
        parsed.add(hymn);
      }
    }
    return List<Hymn>.unmodifiable(parsed);
  }

  /// Converts a single seed JSON entry map into a [Hymn], returning `null` if
  /// essential identifying fields are missing.
  static Hymn? parseSeedHymnEntry(Map<String, Object?> entry) {
    final String id =
        (_readFlexibleOptionalString(entry, 'id') ?? '').trim();
    final String title =
        (_readFlexibleOptionalString(entry, 'title') ?? '').trim();
    if (id.isEmpty || title.isEmpty) {
      return null;
    }

    final String rawHymnNumber =
        (_readFlexibleOptionalString(entry, 'hymnNumber') ??
                _readFlexibleOptionalString(entry, 'number') ??
                '')
            .split(',')
            .first
            .trim();
    final ({int number, String? code}) parsedRef = _parseSeedNumberAndCode(
      rawHymnNumber,
    );

    final String rawPageNumber =
        (_readFlexibleOptionalString(entry, 'pageNumber') ?? '')
            .replaceAll(',', '')
            .trim();
    final String rawCategory =
        (_readFlexibleOptionalString(entry, 'category') ?? 'Entrance').trim();
    final String authorOrTune =
        (_readFlexibleOptionalString(entry, 'authorOrTune') ?? '').trim();

    final String rawBeat =
        (_readFlexibleOptionalString(entry, 'beat') ??
                _readFlexibleOptionalString(entry, 'beats') ??
                '')
            .trim();
    final String sanitizedBeats = Hymn.sanitizeNumericBeats(rawBeat);

    String counts =
        (_readFlexibleOptionalString(entry, 'count') ??
                _readFlexibleOptionalString(entry, 'counts') ??
                '')
            .trim();
    if (counts.isEmpty &&
        rawBeat.isNotEmpty &&
        sanitizedBeats.isEmpty &&
        RegExp(r'^\d+/\d+$').hasMatch(rawBeat)) {
      counts = rawBeat;
    } else {
      counts = _normalizeCountToken(counts);
    }

    final int tempoBpm = _parseOptionalTempo(
      _readFlexibleOptionalString(entry, 'tempo') ??
          _readFlexibleOptionalString(entry, 'tempoBpm'),
    );

    final String musicalKey =
        (_readFlexibleOptionalString(entry, 'musicalKey') ?? '').trim();

    final List<String> occasions = _readOptionalStringList(
      entry,
      'occasions',
    );

    final String rawLyrics =
        (_readFlexibleOptionalString(entry, 'lyrics') ?? '').trim();
    final List<HymnVerse> verses = rawLyrics.isEmpty
        ? const <HymnVerse>[]
        : parseHymnSections(rawLyrics);

    return Hymn(
      id: id,
      number: parsedRef.number,
      code: parsedRef.code,
      pageNumber: rawPageNumber,
      title: title,
      authorOrTune: authorOrTune,
      musicalKey: musicalKey,
      tempoBpm: tempoBpm,
      beats: sanitizedBeats,
      counts: counts,
      category: HymnCategory.fromName(rawCategory),
      occasions: occasions,
      verses: verses,
    );
  }

  static ({int number, String? code}) _parseSeedNumberAndCode(String raw) {
    final String cleaned = raw.replaceFirst(RegExp(r'^#+\s*'), '').trim();
    if (cleaned.isEmpty) {
      return (number: 0, code: null);
    }
    final int? exact = int.tryParse(cleaned);
    if (exact != null && exact >= 0) {
      return (number: exact, code: null);
    }
    final RegExpMatch? digitsMatch = RegExp(r'\d+').firstMatch(cleaned);
    final int sortNum = digitsMatch == null
        ? 0
        : (int.tryParse(digitsMatch.group(0)!) ?? 0);
    return (number: sortNum, code: cleaned);
  }

  static int _parseOptionalTempo(String? rawTempo) {
    final String trimmed = (rawTempo ?? '').trim();
    if (trimmed.isEmpty) {
      return 0;
    }
    final RegExpMatch? digitsMatch = RegExp(r'\d+').firstMatch(trimmed);
    if (digitsMatch == null) {
      return 0;
    }
    final int? parsed = int.tryParse(digitsMatch.group(0)!);
    if (parsed == null || parsed < 20 || parsed > 260) {
      return 0;
    }
    return parsed;
  }

  static String _normalizeCountToken(String raw) {
    return switch (raw) {
      '1' => '1 Count',
      '2' => '2 Count',
      '3' => '3 Count',
      '4' => '4 Count',
      _ => raw,
    };
  }

  static List<String> _readOptionalStringList(
    Map<String, Object?> json,
    String key,
  ) {
    if (json[key] == null) {
      return const <String>[];
    }
    try {
      return JsonParsing.readStringList(json, key);
    } on FormatException {
      return const <String>[];
    }
  }

  static String? _readFlexibleOptionalString(
    Map<String, Object?> json,
    String key,
  ) {
    final Object? value = json[key];
    return switch (value) {
      null => null,
      final String text => text,
      final int integer => '$integer',
      final num decimal => '$decimal',
      _ => null,
    };
  }
}

/// Hardcoded legacy placeholder hymn IDs removed from production storage.
///
/// Only entries matching these IDs are stripped during local-storage cleanup;
/// bundled `book_*` hymns (including Admin edits) and UI-created custom hymns
/// are strictly preserved.
const Set<String> legacySampleHymnIds = <String>{
  'hymn-101',
  'hymn-102',
  'hymn-104',
  'hymn-204',
  'hymn-208',
  'hymn-305',
  'hymn-312',
  'hymn-401',
  'hymn-502',
  'hymn-510',
};

/// Removes legacy hardcoded placeholder hymns matching [legacySampleHymnIds]
/// while preserving all bundled `book_*` hymns and UI-added custom hymns.
List<Hymn> removeLegacySampleHymns(List<Hymn> hymns) {
  return List<Hymn>.unmodifiable(
    hymns.where((Hymn hymn) => !legacySampleHymnIds.contains(hymn.id)),
  );
}

/// Performs a non-destructive merge of bundled [seedHymns] into [storedHymns]
/// keyed by `Hymn.id`:
/// - Every hymn already present in [storedHymns] (whether edited by an Admin or
///   added custom through the UI) is preserved untouched.
/// - Only bundled [seedHymns] whose `id` is not yet in [storedHymns] are appended.
List<Hymn> mergeHymnCatalogs({
  required List<Hymn> storedHymns,
  required List<Hymn> seedHymns,
}) {
  final List<Hymn> merged = List<Hymn>.of(storedHymns);
  final Set<String> existingIds = <String>{
    for (final Hymn hymn in storedHymns) hymn.id,
  };

  for (final Hymn seed in seedHymns) {
    if (existingIds.add(seed.id)) {
      merged.add(seed);
    }
  }
  return List<Hymn>.unmodifiable(merged);
}
