import '../domain/hymn.dart';

/// Offline seed catalog of curated choir hymns with keys, tempos, beats,
/// counts, categories, inline bracketed chord charts, and sample audio slots.
final List<Hymn> sampleHymns = List<Hymn>.unmodifiable(<Hymn>[
  Hymn(
    id: 'hymn-101',
    number: 101,
    pageNumber: '14',
    title: 'Holy, Holy, Holy',
    authorOrTune: 'Reginald Heber · NICAEA',
    musicalKey: 'D',
    tempoBpm: 72,
    beats: '045',
    counts: '4/4',
    category: HymnCategory.entrance,
    audioTracks: const <HymnAudioTrack>[
      HymnAudioTrack(
        id: 'track-101-full',
        label: 'Full Choir',
        fileNameOrUrl: 'holy_holy_holy_full.m4a',
        durationLabel: '3:18',
      ),
      HymnAudioTrack(
        id: 'track-101-soprano',
        label: 'Soprano',
        fileNameOrUrl: 'holy_holy_holy_soprano.m4a',
        durationLabel: '3:18',
      ),
    ],
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[D]Holy, holy, [Bm7]holy! [A]Lord God Al[D]mighty!',
          '[G]Early in the [D]morn[Bm]ing our [E7]song shall rise to [A]Thee.',
          '[D]Holy, holy, [Bm7]holy! [A]Merciful and [D]mighty!',
          '[G]God in three [Bm]Per[G]sons, [A7]blessed Trini[D]ty!',
        ],
      ),
      HymnVerse(
        label: 'Verse 2',
        lines: <String>[
          '[D]Holy, holy, [Bm7]holy! [A]All the saints a[D]dore Thee,',
          '[G]Casting down their [D]gold[Bm]en crowns a[E7]round the glassy [A]sea;',
          '[D]Cherubim and [Bm7]seraphim [A]falling down be[D]fore Thee,',
          '[G]Which wert, and [Bm]art, [G]and [A7]evermore shalt [D]be.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-102',
    number: 102,
    pageNumber: '28',
    title: 'All Creatures of Our God and King',
    authorOrTune: 'Francis of Assisi · LASST UNS ERFREUEN',
    musicalKey: 'D',
    tempoBpm: 96,
    beats: '018',
    counts: '4 Count',
    category: HymnCategory.entrance,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[D]All creatures of our [Bm]God and King,',
          '[G]Lift up your [A]voice and with us [D]sing,',
          '[G]Alle[D]luia! [A]Alle[D]luia!',
          '[D]Thou burning sun with [Bm]golden beam,',
          '[G]Thou silver moon with [A]softer [D]gleam,',
          '[G]O praise [D]Him! [A]O praise [Bm]Him!',
          '[G]Alle[A]luia! Alle[G]luia! Alle[D]luia!',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-104',
    number: 104,
    pageNumber: '42',
    title: 'Be Thou My Vision',
    authorOrTune: 'Traditional Irish Melody · SLANE',
    musicalKey: 'G',
    tempoBpm: 76,
    beats: '112',
    counts: '3/4',
    category: HymnCategory.general,
    audioTracks: const <HymnAudioTrack>[
      HymnAudioTrack(
        id: 'track-104-full',
        label: 'Full Choir',
        fileNameOrUrl: 'be_thou_my_vision_full.m4a',
        durationLabel: '2:54',
      ),
      HymnAudioTrack(
        id: 'track-104-alto',
        label: 'Alto',
        fileNameOrUrl: 'be_thou_my_vision_alto.m4a',
        durationLabel: '2:54',
      ),
    ],
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[G]Be Thou my [D/F#]Vision, O [Em7]Lord of my [Cmaj9]heart;',
          '[D]Naught be all [G]else to me, [D]save that Thou [Em7]art.',
          '[C]Thou my best [G/B]Thought, by [Am7]day or by [D]night,',
          '[G]Waking or [Em]sleeping, Thy [C]pres[D]ence my [G]light.',
        ],
      ),
      HymnVerse(
        label: 'Verse 2',
        lines: <String>[
          '[G]Be Thou my [D/F#]Wisdom, and [Em7]Thou my true [Cmaj9]Word;',
          '[D]I ever [G]with Thee and [D]Thou with me, [Em7]Lord.',
          '[C]Thou my great [G/B]Father, I [Am7]Thy true [D]son;',
          '[G]Thou in me [Em]dwelling, and [C]I [D]with Thee [G]one.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-204',
    number: 204,
    pageNumber: '86',
    title: 'Here I Am, Lord',
    authorOrTune: 'Dan Schutte',
    musicalKey: 'G',
    tempoBpm: 80,
    beats: '032',
    counts: '4 Count',
    category: HymnCategory.offertory,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[G]I, the [C]Lord of [G]sea and [D]sky,',
          '[Em]I have [C]heard my [Am]people [D]cry.',
          '[G]All who [C]dwell in [Em]dark and [C]sin',
          '[Am]My hand will [D]save.',
        ],
      ),
      HymnVerse(
        label: 'Chorus',
        isChorus: true,
        lines: <String>[
          '[G]Here I am, [C]Lord. Is it [G]I, [D]Lord?',
          '[G]I have [Em]heard You [Am]calling in the [D]night.',
          '[G]I will [C]go, Lord, if You [G]lead [Em]me.',
          '[Am]I will [D]hold Your people in my [G]heart.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-208',
    number: 208,
    pageNumber: '112',
    title: 'Make Me a Channel of Your Peace',
    authorOrTune: 'Sebastian Temple · PRAYER OF ST. FRANCIS',
    musicalKey: 'C',
    tempoBpm: 74,
    beats: '024',
    counts: '4/4',
    category: HymnCategory.offertory,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[C]Make me a channel of Your [Am]peace.',
          '[Dm]Where there is hatred let me [G7]bring Your love.',
          '[Dm]Where there is injury, Your [G7]pardon, Lord,',
          '[Dm]And where there is [G7]doubt, true faith in [C]You.',
        ],
      ),
      HymnVerse(
        label: 'Chorus',
        isChorus: true,
        lines: <String>[
          '[F]O Master, [G7]grant that I may [C]never seek',
          '[Am]So much to be con[Dm]soled as [G7]to con[C]sole,',
          '[F]To be under[G7]stood as to under[C]stand,',
          '[Am]To be [D7]loved as to love with all my [G7]soul.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-305',
    number: 305,
    pageNumber: '145',
    title: 'Bless the Lord, My Soul',
    authorOrTune: 'Jacques Berthier · TAIZÉ',
    musicalKey: 'F',
    tempoBpm: 68,
    beats: '064',
    counts: '4 Count',
    category: HymnCategory.communion,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Chorus',
        isChorus: true,
        lines: <String>[
          '[Dm]Bless the [Gm]Lord, my [C]soul, and [F]bless God’s [Bb]holy [A7]name.',
          '[Dm]Bless the [Gm]Lord, my [C]soul, who [Dm]leads me [A7]into [Dm]life.',
        ],
      ),
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[F]It is God who for[C]gives all your [Dm]guilt,',
          '[Bb]Who heals every [C]one of your [F]ills,',
          '[Dm]Who redeems your [Am]life from the [Bb]grave,',
          '[Gm]And crowns you with [C]mercy and [A7]love.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-312',
    number: 312,
    pageNumber: '168',
    title: 'One Bread, One Body',
    authorOrTune: 'John Foley, SJ',
    musicalKey: 'G',
    tempoBpm: 76,
    beats: '045',
    counts: '4/4',
    category: HymnCategory.communion,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Chorus',
        isChorus: true,
        lines: <String>[
          '[G]One bread, one [C]body, [G]one Lord of [D]all,',
          '[G]One cup of [C]blessing [Am]which we [D]bless.',
          '[G]And we, though [C]many, [G]throughout the [Em]earth,',
          '[C]We are one [D]body in this one [G]Lord.',
        ],
      ),
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[Em]Gentile or [D]Jew, [Em]servant or [D]free,',
          '[C]Woman or [Am]man, no [D]more.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-401',
    number: 401,
    pageNumber: '208',
    title: 'Go Make of All Disciples',
    authorOrTune: 'Leon M. Adkins · LANCASHIRE',
    musicalKey: 'C',
    tempoBpm: 96,
    beats: '036',
    counts: '4 Count',
    category: HymnCategory.recessional,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[C]Go, make of all dis[F]ciples: we [C]hear the call, O [G]Lord,',
          '[C]That comes from Thee, our [Am]Father, in [D7]Thy eternal [G]Word.',
          '[C]Inspire our ways of [F]learning through [C]earnest, fervent [G]prayer,',
          '[C]And let our daily [F]living re[G7]veal Thee every[C]where.',
        ],
      ),
      HymnVerse(
        label: 'Verse 2',
        lines: <String>[
          '[C]Go, make of all dis[F]ciples: bap[C]tizing in the [G]name',
          '[C]Of Father, Son, and [Am]Spirit, from [D7]age to age the [G]same.',
          '[C]We call each new dis[F]ciple to [C]follow Thee, O [G]Lord,',
          '[C]Redeeming soul and [F]body by [G7]water and the [C]Word.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-502',
    number: 502,
    pageNumber: '222',
    title: 'Amazing Grace',
    authorOrTune: 'John Newton · NEW BRITAIN',
    musicalKey: 'G',
    tempoBpm: 68,
    beats: '112',
    counts: '3 Count',
    category: HymnCategory.general,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[G]Amazing [G7]grace, how [C]sweet the [G]sound,',
          'That [G]saved a wretch like [D]me.',
          '[G]I once was [G7]lost, but [C]now am [G]found,',
          'Was [Em]blind, but [D]now I [G]see.',
        ],
      ),
      HymnVerse(
        label: 'Verse 2',
        lines: <String>[
          '[G]’Twas grace that [G7]taught my [C]heart to [G]fear,',
          'And [G]grace my fears re[D]lieved.',
          '[G]How precious [G7]did that [C]grace ap[G]pear,',
          'The [Em]hour I [D]first be[G]lieved.',
        ],
      ),
    ],
  ),
  Hymn(
    id: 'hymn-510',
    number: 510,
    pageNumber: '234',
    title: 'How Great Thou Art',
    authorOrTune: 'Stuart K. Hine · O STORE GUD',
    musicalKey: 'A',
    tempoBpm: 72,
    beats: '052',
    counts: '3 Count',
    category: HymnCategory.general,
    verses: const <HymnVerse>[
      HymnVerse(
        label: 'Verse 1',
        lines: <String>[
          '[A]O Lord my God, when I in [D]awesome wonder',
          'Con[A]sider all the [E7]worlds Thy hands have [A]made,',
          'I see the stars, I hear the [D]rolling thunder,',
          'Thy [A]power throughout the [E7]universe dis[A]played.',
        ],
      ),
      HymnVerse(
        label: 'Chorus',
        isChorus: true,
        lines: <String>[
          'Then sings my [D]soul, my Savior God, to [A]Thee:',
          'How great Thou [E7]art! How great Thou [A]art!',
          'Then sings my [D]soul, my Savior God, to [A]Thee:',
          'How great Thou [E7]art! How great Thou [A]art!',
        ],
      ),
    ],
  ),
]);
