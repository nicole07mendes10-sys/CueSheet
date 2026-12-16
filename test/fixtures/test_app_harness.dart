import 'package:material_ui/material_ui.dart';

import 'package:cuesheet/features/hymnbook/application/hymnbook_controller.dart';
import 'package:cuesheet/features/hymnbook/data/hymn_repository.dart';
import 'package:cuesheet/features/hymnbook/domain/hymn.dart';
import 'package:cuesheet/features/setlists/application/setlist_controller.dart';
import 'package:cuesheet/features/setlists/data/setlist_repository.dart';
import 'package:cuesheet/features/setlists/domain/setlist.dart';
import 'package:cuesheet/main.dart';

import 'sample_hymns.dart';
import 'sample_setlists.dart';

/// Builds an in-memory [HymnbookController] seeded with explicit [sampleHymns]
/// fixture data for isolated tests.
HymnbookController createSampleHymnbookController({List<Hymn>? initialHymns}) {
  final List<Hymn> items = initialHymns ?? sampleHymns;
  return HymnbookController(
    initialHymns: items,
    repository: InMemoryHymnRepository(initialHymns: items),
  );
}

/// Builds an in-memory [SetlistController] seeded with explicit [sampleSetlists]
/// fixture data for isolated tests.
SetlistController createSampleSetlistController({
  List<ServiceSetlist>? initialSetlists,
}) {
  final List<ServiceSetlist> items = initialSetlists ?? sampleSetlists;
  return SetlistController(
    initialSetlists: items,
    repository: InMemorySetlistRepository(initialSetlists: items),
  );
}

/// Stateful widget wrapper hosting [CueSheetApp] with isolated in-memory
/// [sampleHymns] and [sampleSetlists] test fixtures and automatic disposal.
class SeededCueSheetTestApp extends StatefulWidget {
  /// Creates a [SeededCueSheetTestApp].
  const SeededCueSheetTestApp({
    super.key,
    this.initialThemeMode = ThemeMode.light,
  });

  /// Initial theme mode forwarded to [CueSheetApp].
  final ThemeMode initialThemeMode;

  @override
  State<SeededCueSheetTestApp> createState() => _SeededCueSheetTestAppState();
}

class _SeededCueSheetTestAppState extends State<SeededCueSheetTestApp> {
  late final HymnbookController _hymnbookController =
      createSampleHymnbookController();
  late final SetlistController _setlistController =
      createSampleSetlistController();

  @override
  void dispose() {
    _hymnbookController.dispose();
    _setlistController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CueSheetApp(
      initialThemeMode: widget.initialThemeMode,
      hymnbookController: _hymnbookController,
      setlistController: _setlistController,
    );
  }
}
