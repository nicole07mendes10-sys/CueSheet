import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../setlists/application/setlist_controller.dart';
import '../application/hymnbook_controller.dart';
import '../data/hymn_audio_service.dart';
import '../domain/hymn.dart';
import 'hymn_editor_screen.dart';
import 'hymn_reader_screen.dart';

/// Compact, searchable, filterable Hymnbook index screen.
class HymnbookScreen extends StatefulWidget {
  /// Creates the [HymnbookScreen] backed by [controller].
  const HymnbookScreen({
    super.key,
    required this.controller,
    required this.isAdminMode,
    this.setlistController,
    this.audioPickerService,
    this.audioPlayerService,
  });

  /// Shared live hymnbook controller.
  final HymnbookController controller;

  /// Whether Admin editing controls are currently visible.
  final bool isAdminMode;

  /// Optional shared setlist controller enabling `Add to Setlist` from reader.
  final SetlistController? setlistController;

  /// Optional audio picker override forwarded to [HymnReaderScreen].
  final HymnAudioPickerService? audioPickerService;

  /// Optional audio player override forwarded to [HymnReaderScreen].
  final HymnAudioPlayerService? audioPlayerService;

  @override
  State<HymnbookScreen> createState() => _HymnbookScreenState();
}

class _HymnbookScreenState extends State<HymnbookScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  HymnCategory? _selectedCategory;
  String? _selectedOccasion;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Hymn> _filterHymns(List<Hymn> source) {
    return source
        .where((Hymn hymn) {
          final bool matchesCategory =
              _selectedCategory == null || hymn.category == _selectedCategory;
          final bool matchesOccasion =
              _selectedOccasion == null ||
              hymn.occasions.any(
                (String tag) =>
                    tag.toLowerCase() == _selectedOccasion!.toLowerCase(),
              );
          return matchesCategory &&
              matchesOccasion &&
              hymn.matchesQuery(_searchQuery);
        })
        .toList(growable: false);
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = null;
      _selectedOccasion = null;
    });
  }

  Future<void> _handleLongPressHymn(Hymn hymn) async {
    _dismissKeyboard();
    if (!widget.isAdminMode) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Turn on Admin mode to classify hymn events.'),
          ),
        );
      return;
    }

    final List<String>? updatedOccasions =
        await showModalBottomSheet<List<String>>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (BuildContext sheetContext) => _OccasionClassifierSheet(
            hymnTitle: hymn.title,
            initialOccasions: hymn.occasions,
          ),
        );

    if (updatedOccasions == null || !mounted) {
      return;
    }

    widget.controller.updateHymn(hymn.copyWith(occasions: updatedOccasions));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            updatedOccasions.isEmpty
                ? 'Cleared event tags for "${hymn.title}".'
                : 'Updated events for "${hymn.title}": ${updatedOccasions.join(', ')}',
          ),
        ),
      );
  }

  void _openHymn(Hymn hymn) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => HymnReaderScreen(
          hymnId: hymn.id,
          controller: widget.controller,
          setlistController: widget.setlistController,
          isAdminMode: widget.isAdminMode,
          audioPickerService: widget.audioPickerService,
          audioPlayerService: widget.audioPlayerService,
        ),
      ),
    );
  }

  void _openNewHymnEditor() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            HymnEditorScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? child) {
        final List<Hymn> results = _filterHymns(widget.controller.hymns);

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _dismissKeyboard,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  key: const Key('hymnbook_search_field'),
                  controller: _searchController,
                  style: textTheme.bodyMedium,
                  onChanged: (String value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  textInputAction: TextInputAction.search,
                  onSubmitted: (String _) => _dismissKeyboard(),
                  onTapOutside: (PointerDownEvent _) => _dismissKeyboard(),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  hintText: 'Search hymn/page no., title, or lyrics...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 36,
                  ),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          key: const Key('hymnbook_search_clear'),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          icon: const Icon(Icons.close, size: 18),
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: <Widget>[
                  _CategoryFilterPill(
                    label: 'All',
                    selected: _selectedCategory == null,
                    onSelected: () {
                      setState(() {
                        _selectedCategory = null;
                      });
                    },
                  ),
                  ...HymnCategory.values.map(
                    (HymnCategory category) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _CategoryFilterPill(
                        label: category.label,
                        selected: _selectedCategory == category,
                        onSelected: () {
                          setState(() {
                            _selectedCategory = _selectedCategory == category
                                ? null
                                : category;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: <Widget>[
                  _CategoryFilterPill(
                    key: const Key('event_filter_all'),
                    label: 'All Events',
                    selected: _selectedOccasion == null,
                    isSecondaryAccent: true,
                    onSelected: () {
                      setState(() {
                        _selectedOccasion = null;
                      });
                    },
                  ),
                  ...kHymnOccasions.map(
                    (String occasion) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _CategoryFilterPill(
                        key: Key('event_filter_$occasion'),
                        label: occasion,
                        selected: _selectedOccasion == occasion,
                        isSecondaryAccent: true,
                        onSelected: () {
                          setState(() {
                            _selectedOccasion = _selectedOccasion == occasion
                                ? null
                                : occasion;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text(
                        '${results.length} ${results.length == 1 ? 'hymn' : 'hymns'}',
                        style: textTheme.labelMedium,
                      ),
                      if (_selectedCategory != null ||
                          _selectedOccasion != null ||
                          _searchQuery.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: _clearFilters,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Clear'),
                        ),
                      ],
                    ],
                  ),
                  if (widget.isAdminMode)
                    ElevatedButton.icon(
                      key: const Key('add_hymn_button'),
                      onPressed: _openNewHymnEditor,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        textStyle: textTheme.labelMedium,
                      ),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add Hymn'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: results.isEmpty
                  ? _EmptyHymnbookState(
                      colorScheme: colorScheme,
                      textTheme: textTheme,
                      onClearFilters: _clearFilters,
                    )
                  : ListView.separated(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                      itemCount: results.length,
                      separatorBuilder: (BuildContext context, int index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final Hymn hymn = results[index];
                        return _HymnIndexRow(
                          hymn: hymn,
                          onTap: () => _openHymn(hymn),
                          onLongPress: () => _handleLongPressHymn(hymn),
                        );
                      },
                    ),
            ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryFilterPill extends StatelessWidget {
  const _CategoryFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.isSecondaryAccent = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final bool isSecondaryAccent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Color selectedBg = isSecondaryAccent
        ? colorScheme.secondaryContainer
        : colorScheme.primaryContainer;
    final Color selectedBorder = isSecondaryAccent
        ? colorScheme.secondary
        : colorScheme.primary;
    final Color selectedText = isSecondaryAccent
        ? colorScheme.onSecondaryContainer
        : colorScheme.onPrimaryContainer;

    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      onSelected: (bool _) => onSelected(),
      backgroundColor: colorScheme.surfaceContainer,
      selectedColor: selectedBg,
      side: BorderSide(
        color: selected ? selectedBorder : colorScheme.outlineVariant,
      ),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected ? selectedText : colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _HymnIndexRow extends StatelessWidget {
  const _HymnIndexRow({
    required this.hymn,
    required this.onTap,
    required this.onLongPress,
  });

  final Hymn hymn;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                constraints: const BoxConstraints(minWidth: 42, maxWidth: 64),
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  hymn.hasHymnNumber
                      ? hymn.displayNumber
                      : (hymn.hasPageNumber
                            ? 'p.${hymn.pageNumber.trim()}'
                            : '—'),
                  style: textTheme.titleSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      hymn.title,
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: 16,
                        height: 1.22,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${hymn.displayReference.isNotEmpty ? '${hymn.displayReference} · ' : ''}${hymn.category.label}${hymn.hasBeats ? ' · Beat ${hymn.beats}' : ''} · ${hymn.tempoBpm} BPM',
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (hymn.occasions.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: hymn.occasions
                            .map(
                              (String occasion) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Text(
                                  occasion,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Chord ${hymn.musicalKey}',
                  style: AppTypography.chordStyle(
                    colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OccasionClassifierSheet extends StatefulWidget {
  const _OccasionClassifierSheet({
    required this.hymnTitle,
    required this.initialOccasions,
  });

  final String hymnTitle;
  final List<String> initialOccasions;

  @override
  State<_OccasionClassifierSheet> createState() =>
      _OccasionClassifierSheetState();
}

class _OccasionClassifierSheetState extends State<_OccasionClassifierSheet> {
  late final Set<String> _selected = Set<String>.of(widget.initialOccasions);

  void _toggleOccasion(String occasion) {
    setState(() {
      if (_selected.contains(occasion)) {
        _selected.remove(occasion);
      } else {
        _selected.add(occasion);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return SingleChildScrollView(
      key: const Key('occasion_picker_sheet'),
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.hymnTitle,
            style: textTheme.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            'Classify Event / Occasion',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kHymnOccasions
                .map(
                  (String occasion) => FilterChip(
                    key: Key('occasion_chip_$occasion'),
                    label: Text(occasion),
                    selected: _selected.contains(occasion),
                    onSelected: (bool _) => _toggleOccasion(occasion),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  key: const Key('clear_occasions_button'),
                  onPressed: () {
                    setState(() {
                      _selected.clear();
                    });
                  },
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('save_occasions_button'),
                  onPressed: () {
                    final List<String> ordered = kHymnOccasions
                        .where(_selected.contains)
                        .toList(growable: false);
                    Navigator.of(context).pop(ordered);
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHymnbookState extends StatelessWidget {
  const _EmptyHymnbookState({
    required this.colorScheme,
    required this.textTheme,
    required this.onClearFilters,
  });

  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.menu_book_outlined,
              size: 40,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No matching hymns',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Try another hymn number, lyric phrase, or category.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('empty_clear_filters_button'),
              onPressed: onClearFilters,
              child: const Text('Clear Filters'),
            ),
          ],
        ),
      ),
    );
  }
}
