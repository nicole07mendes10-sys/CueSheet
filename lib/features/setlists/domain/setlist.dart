import 'package:material_ui/material_ui.dart';

import '../../../core/constants/json_parsing.dart';
import '../../hymnbook/application/chord_word_editor.dart';
import '../../hymnbook/domain/hymn.dart';

/// Liturgical or rehearsal slot assigned to a hymn inside a [ServiceSetlist].
enum LiturgicalSlot {
  entrance('Entrance'),
  penitential('Penitential'),
  gloria('Gloria'),
  psalm('Psalm'),
  offertory('Offertory'),
  communion('Communion'),
  recessional('Recessional'),
  rehearsal('Rehearsal');

  const LiturgicalSlot(this.label);

  /// Display label rendered in setlist badges and cue bars.
  final String label;

  /// Resolves a [LiturgicalSlot] from its serialized [name].
  static LiturgicalSlot fromName(String name) {
    for (final LiturgicalSlot value in LiturgicalSlot.values) {
      if (value.name == name) {
        return value;
      }
    }
    return LiturgicalSlot.entrance;
  }
}

/// An ordered hymn cue within a [ServiceSetlist].
@immutable
final class SetlistEntry {
  /// Creates an immutable [SetlistEntry].
  const SetlistEntry({
    required this.id,
    required this.hymnId,
    required this.slot,
    this.choirNote,
    this.transposeSemitones = 0,
  }) : assert(
         transposeSemitones >= minTransposeSemitones &&
             transposeSemitones <= maxTransposeSemitones,
         'transposeSemitones must stay within $minTransposeSemitones..$maxTransposeSemitones.',
       );

  /// Minimum semitone shift supported by CueSheet's transposer.
  static const int minTransposeSemitones = -6;

  /// Maximum semitone shift supported by CueSheet's transposer.
  static const int maxTransposeSemitones = 6;

  /// Clamps [semitones] to `[minTransposeSemitones, maxTransposeSemitones]`.
  static int clampTransposeSemitones(int semitones) {
    return semitones.clamp(minTransposeSemitones, maxTransposeSemitones);
  }

  /// Reconstructs a [SetlistEntry] from strictly typed JSON.
  factory SetlistEntry.fromJson(Map<String, Object?> json) {
    final int rawTranspose =
        JsonParsing.readOptionalInt(json, 'transposeSemitones') ?? 0;
    return SetlistEntry(
      id: JsonParsing.readRequiredString(json, 'id'),
      hymnId: JsonParsing.readRequiredString(json, 'hymnId'),
      slot: LiturgicalSlot.fromName(
        JsonParsing.readRequiredString(json, 'slot'),
      ),
      choirNote: JsonParsing.readOptionalString(json, 'choirNote'),
      transposeSemitones: clampTransposeSemitones(rawTranspose),
    );
  }

  /// Unique identifier for this entry inside its setlist.
  final String id;

  /// Referenced [Hymn.id] resolved live from [HymnbookController].
  final String hymnId;

  /// Service placement or rehearsal slot.
  final LiturgicalSlot slot;

  /// Optional performance or rehearsal cue (e.g. `Capo 2 · Repeat chorus twice`).
  final String? choirNote;

  /// Setlist-specific semitone transposition saved independently of the master hymn.
  final int transposeSemitones;

  /// Serializes this entry into a strictly typed JSON map.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'hymnId': hymnId,
      'slot': slot.name,
      if (choirNote != null) 'choirNote': choirNote,
      if (transposeSemitones != 0) 'transposeSemitones': transposeSemitones,
    };
  }

  /// Returns a copy of this entry with updated fields.
  SetlistEntry copyWith({
    String? id,
    String? hymnId,
    LiturgicalSlot? slot,
    String? choirNote,
    bool clearChoirNote = false,
    int? transposeSemitones,
  }) {
    return SetlistEntry(
      id: id ?? this.id,
      hymnId: hymnId ?? this.hymnId,
      slot: slot ?? this.slot,
      choirNote: clearChoirNote ? null : (choirNote ?? this.choirNote),
      transposeSemitones: clampTransposeSemitones(
        transposeSemitones ?? this.transposeSemitones,
      ),
    );
  }
}

/// Resolves the effective display key label for [hymn] at [transposeSemitones].
///
/// - When [transposeSemitones] is `0`, returns `hymn.musicalKey.trim()` (or `''`).
/// - When non-zero and [hymn] has a base key, returns e.g. `C (-2)` or `F#m (+2)`.
/// - When non-zero and [hymn] has no base key, returns e.g. `-2 st` or `+2 st`.
String resolveEffectiveKeyLabel(Hymn hymn, int transposeSemitones) {
  final String baseKey = hymn.musicalKey.trim();
  final int clamped = SetlistEntry.clampTransposeSemitones(transposeSemitones);
  if (clamped == 0) {
    return baseKey;
  }
  final String signedOffset = clamped > 0 ? '+$clamped' : '$clamped';
  if (baseKey.isEmpty) {
    return '$signedOffset st';
  }
  final String transposed = transposeKeyName(baseKey, clamped);
  return '$transposed ($signedOffset)';
}

/// Strictly typed immutable Mass or rehearsal setlist.
@immutable
final class ServiceSetlist {
  /// Creates an immutable [ServiceSetlist].
  ServiceSetlist({
    required this.id,
    required this.title,
    required this.serviceDate,
    required this.subtitle,
    List<SetlistEntry> entries = const <SetlistEntry>[],
  }) : entries = List<SetlistEntry>.unmodifiable(entries);

  /// Reconstructs a [ServiceSetlist] from strictly typed JSON.
  factory ServiceSetlist.fromJson(Map<String, Object?> json) {
    final Object? rawEntries = json['entries'];
    final List<SetlistEntry> parsedEntries = rawEntries == null
        ? const <SetlistEntry>[]
        : JsonParsing.readObjectMapList(rawEntries, 'ServiceSetlist.entries')
              .map(SetlistEntry.fromJson)
              .toList(growable: false);

    return ServiceSetlist(
      id: JsonParsing.readRequiredString(json, 'id'),
      title: JsonParsing.readRequiredString(json, 'title'),
      serviceDate: JsonParsing.readRequiredString(json, 'serviceDate'),
      subtitle: JsonParsing.readOptionalString(json, 'subtitle') ?? '',
      entries: parsedEntries,
    );
  }

  /// Unique setlist identifier.
  final String id;

  /// Service or rehearsal title (e.g. `Sunday 9:00 AM Mass`).
  final String title;

  /// Short formatted service date (e.g. `Sun, Dec 13`).
  final String serviceDate;

  /// Liturgical occasion or choir group description.
  final String subtitle;

  /// Ordered list of hymn cues in this setlist.
  final List<SetlistEntry> entries;

  /// Serializes this setlist into a strictly typed JSON map.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'serviceDate': serviceDate,
      'subtitle': subtitle,
      'entries': entries.map((SetlistEntry entry) => entry.toJson()).toList(),
    };
  }

  /// Returns a copy of this setlist with updated fields.
  ServiceSetlist copyWith({
    String? id,
    String? title,
    String? serviceDate,
    String? subtitle,
    List<SetlistEntry>? entries,
  }) {
    return ServiceSetlist(
      id: id ?? this.id,
      title: title ?? this.title,
      serviceDate: serviceDate ?? this.serviceDate,
      subtitle: subtitle ?? this.subtitle,
      entries: entries ?? this.entries,
    );
  }
}
