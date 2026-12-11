import 'package:material_ui/material_ui.dart';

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
  });

  /// Unique identifier for this entry inside its setlist.
  final String id;

  /// Referenced [Hymn.id] resolved live from [HymnbookController].
  final String hymnId;

  /// Service placement or rehearsal slot.
  final LiturgicalSlot slot;

  /// Optional performance or rehearsal cue (e.g. `Capo 2 · Repeat chorus twice`).
  final String? choirNote;

  /// Returns a copy of this entry with updated fields.
  SetlistEntry copyWith({
    String? id,
    String? hymnId,
    LiturgicalSlot? slot,
    String? choirNote,
    bool clearChoirNote = false,
  }) {
    return SetlistEntry(
      id: id ?? this.id,
      hymnId: hymnId ?? this.hymnId,
      slot: slot ?? this.slot,
      choirNote: clearChoirNote ? null : (choirNote ?? this.choirNote),
    );
  }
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
