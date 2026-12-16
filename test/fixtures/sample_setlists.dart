import 'package:cuesheet/features/setlists/domain/setlist.dart';

/// Deterministic in-memory test fixture setlists referencing [sampleHymns] IDs.
final List<ServiceSetlist> sampleSetlists = List<ServiceSetlist>.unmodifiable(
  <ServiceSetlist>[
    ServiceSetlist(
      id: 'setlist-sunday-mass',
      title: 'Sunday 9:00 AM Mass',
      serviceDate: 'Sun, Dec 13',
      subtitle: 'Third Sunday of Advent · Full Parish Choir',
      entries: const <SetlistEntry>[
        SetlistEntry(
          id: 'entry-sun-1',
          hymnId: 'hymn-101',
          slot: LiturgicalSlot.entrance,
          choirNote: 'Organ intro · 4-beat count-in before Verse 1',
        ),
        SetlistEntry(
          id: 'entry-sun-2',
          hymnId: 'hymn-204',
          slot: LiturgicalSlot.offertory,
          choirNote: 'Cantor on Verse 1 · Full SATB on Chorus',
        ),
        SetlistEntry(
          id: 'entry-sun-3',
          hymnId: 'hymn-305',
          slot: LiturgicalSlot.communion,
          choirNote: 'Repeat Chorus softly a cappella on final pass',
        ),
        SetlistEntry(
          id: 'entry-sun-4',
          hymnId: 'hymn-401',
          slot: LiturgicalSlot.recessional,
          choirNote: 'Bright tempo · Sing both verses',
        ),
      ],
    ),
    ServiceSetlist(
      id: 'setlist-friday-rehearsal',
      title: 'Friday Evening Rehearsal',
      serviceDate: 'Fri, Dec 11',
      subtitle: 'SATB Harmony & Accompaniment Run-Through',
      entries: const <SetlistEntry>[
        SetlistEntry(
          id: 'entry-fri-1',
          hymnId: 'hymn-104',
          slot: LiturgicalSlot.rehearsal,
          choirNote: 'Capo 2 · Check Alto blend on Verse 2',
        ),
        SetlistEntry(
          id: 'entry-fri-2',
          hymnId: 'hymn-208',
          slot: LiturgicalSlot.rehearsal,
          choirNote: 'Watch gentle ritardando on final line of Chorus',
        ),
        SetlistEntry(
          id: 'entry-fri-3',
          hymnId: 'hymn-510',
          slot: LiturgicalSlot.rehearsal,
          choirNote: 'Sustain final note of Chorus for 4 full beats',
        ),
      ],
    ),
  ],
);
