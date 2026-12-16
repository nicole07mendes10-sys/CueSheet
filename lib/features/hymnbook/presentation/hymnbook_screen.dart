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

    final _HymnClassificationResult? result =
        await showModalBottomSheet<_HymnClassificationResult>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (BuildContext sheetContext) => _OccasionClassifierSheet(
            hymnTitle: hymn.title,
            initialProper: hymn.category,
            initialOccasions: hymn.occasions,
          ),
        );

    if (result == null || !mounted) {
      return;
    }

    widget.controller.updateHymn(
      hymn.copyWith(
        category: result.proper,
        occasions: result.occasions,
      ),
    );
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            result.occasions.isEmpty
                ? 'Classified "${hymn.title}" as ${result.proper.label}.'
                : 'Updated "${hymn.title}": ${result.proper.label} · ${result.occasions.join(', ')}',
          ),
        ),
      );
  }

  int get _activeFilterCount =>
      (_selectedCategory != null ? 1 : 0) + (_selectedOccasion != null ? 1 : 0);

  Future<void> _openFilterSheet() async {
    _dismissKeyboard();
    final _HymnFilterSelection? selection =
        await showModalBottomSheet<_HymnFilterSelection>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (BuildContext sheetContext) => _HymnbookFilterSheet(
            allHymns: widget.controller.hymns,
            searchQuery: _searchQuery,
            initialProper: _selectedCategory,
            initialOccasion: _selectedOccasion,
          ),
        );

    if (selection == null || !mounted) {
      return;
    }

    setState(() {
      _selectedCategory = selection.proper;
      _selectedOccasion = selection.occasion;
    });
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
                child: Row(
                  children: <Widget>[
                    Expanded(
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
                    const SizedBox(width: 8),
                    _FilterActionButton(
                      activeCount: _activeFilterCount,
                      onPressed: _openFilterSheet,
                    ),
                  ],
                ),
              ),
              if (_activeFilterCount > 0) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (_selectedCategory != null)
                              InputChip(
                                key: const Key('active_proper_filter_chip'),
                                label: Text(
                                  'Proper: ${_selectedCategory!.label}',
                                ),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onDeleted: () {
                                  setState(() {
                                    _selectedCategory = null;
                                  });
                                },
                              ),
                            if (_selectedOccasion != null)
                              InputChip(
                                key: const Key('active_occasion_filter_chip'),
                                label: Text('Occasion: $_selectedOccasion'),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onDeleted: () {
                                  setState(() {
                                    _selectedOccasion = null;
                                  });
                                },
                              ),
                          ],
                        ),
                      ),
                      TextButton(
                        key: const Key('active_filters_clear_button'),
                        onPressed: () {
                          setState(() {
                            _selectedCategory = null;
                            _selectedOccasion = null;
                          });
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                ),
              ],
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
                        if (_searchQuery.trim().isNotEmpty &&
                            _activeFilterCount == 0) ...<Widget>[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: _clearFilters,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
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
              child: widget.controller.isInitialLoading && results.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : results.isEmpty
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

@immutable
final class _HymnFilterSelection {
  const _HymnFilterSelection({required this.proper, required this.occasion});

  final HymnCategory? proper;
  final String? occasion;
}

class _FilterActionButton extends StatelessWidget {
  const _FilterActionButton({
    required this.activeCount,
    required this.onPressed,
  });

  final int activeCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isActive = activeCount > 0;

    return OutlinedButton.icon(
      key: const Key('hymnbook_filter_button'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        backgroundColor: isActive
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainer,
        foregroundColor: isActive
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurface,
        side: BorderSide(
          color: isActive ? colorScheme.primary : colorScheme.outlineVariant,
        ),
        textStyle: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      icon: const Icon(Icons.tune, size: 18),
      label: Text(isActive ? 'Filter ($activeCount)' : 'Filter'),
    );
  }
}

class _HymnbookFilterSheet extends StatefulWidget {
  const _HymnbookFilterSheet({
    required this.allHymns,
    required this.searchQuery,
    required this.initialProper,
    required this.initialOccasion,
  });

  final List<Hymn> allHymns;
  final String searchQuery;
  final HymnCategory? initialProper;
  final String? initialOccasion;

  @override
  State<_HymnbookFilterSheet> createState() => _HymnbookFilterSheetState();
}

class _HymnbookFilterSheetState extends State<_HymnbookFilterSheet> {
  late HymnCategory? _selectedProper = widget.initialProper;
  late String? _selectedOccasion = widget.initialOccasion;

  int get _matchingCount {
    return widget.allHymns.where((Hymn hymn) {
      final bool matchesProper =
          _selectedProper == null || hymn.category == _selectedProper;
      final bool matchesOccasion =
          _selectedOccasion == null ||
          hymn.occasions.any(
            (String tag) =>
                tag.toLowerCase() == _selectedOccasion!.toLowerCase(),
          );
      return matchesProper &&
          matchesOccasion &&
          hymn.matchesQuery(widget.searchQuery);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final int matchCount = _matchingCount;

    return SingleChildScrollView(
      key: const Key('hymnbook_filter_sheet'),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('Filter Hymns', style: textTheme.titleLarge),
              TextButton(
                key: const Key('filter_sheet_reset_button'),
                onPressed: (_selectedProper == null && _selectedOccasion == null)
                    ? null
                    : () {
                        setState(() {
                          _selectedProper = null;
                          _selectedOccasion = null;
                        });
                      },
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Propers',
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: HymnCategory.values
                .map(
                  (HymnCategory proper) => ChoiceChip(
                    key: Key('filter_proper_${proper.label}'),
                    label: Text(proper.label),
                    selected: _selectedProper == proper,
                    onSelected: (bool _) {
                      setState(() {
                        _selectedProper =
                            _selectedProper == proper ? null : proper;
                      });
                    },
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 16),
          Text(
            'Occasions',
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kHymnOccasions
                .map(
                  (String occasion) => ChoiceChip(
                    key: Key('filter_occasion_$occasion'),
                    label: Text(occasion),
                    selected: _selectedOccasion == occasion,
                    onSelected: (bool _) {
                      setState(() {
                        _selectedOccasion =
                            _selectedOccasion == occasion ? null : occasion;
                      });
                    },
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  key: const Key('filter_sheet_clear_button'),
                  onPressed: () {
                    Navigator.of(context).pop(
                      const _HymnFilterSelection(proper: null, occasion: null),
                    );
                  },
                  child: const Text('Clear Filters'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  key: const Key('filter_sheet_apply_button'),
                  onPressed: () {
                    Navigator.of(context).pop(
                      _HymnFilterSelection(
                        proper: _selectedProper,
                        occasion: _selectedOccasion,
                      ),
                    );
                  },
                  child: Text(
                    'Show $matchCount ${matchCount == 1 ? 'Hymn' : 'Hymns'}',
                  ),
                ),
              ),
            ],
          ),
        ],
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
                      '${hymn.displayReference.isNotEmpty ? '${hymn.displayReference} · ' : ''}${hymn.category.label}${hymn.hasBeats ? ' · Beat ${hymn.beats}' : ''}${hymn.tempoBpm > 0 ? ' · ${hymn.tempoBpm} BPM' : ''}',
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
              if (hymn.musicalKey.trim().isNotEmpty) ...<Widget>[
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
            ],
          ),
        ),
      ),
    );
  }
}

@immutable
final class _HymnClassificationResult {
  const _HymnClassificationResult({
    required this.proper,
    required this.occasions,
  });

  final HymnCategory proper;
  final List<String> occasions;
}

class _OccasionClassifierSheet extends StatefulWidget {
  const _OccasionClassifierSheet({
    required this.hymnTitle,
    required this.initialProper,
    required this.initialOccasions,
  });

  final String hymnTitle;
  final HymnCategory initialProper;
  final List<String> initialOccasions;

  @override
  State<_OccasionClassifierSheet> createState() =>
      _OccasionClassifierSheetState();
}

class _OccasionClassifierSheetState extends State<_OccasionClassifierSheet> {
  late HymnCategory _selectedProper = widget.initialProper;
  late final Set<String> _selectedOccasions = Set<String>.of(
    widget.initialOccasions,
  );

  void _toggleOccasion(String occasion) {
    setState(() {
      if (_selectedOccasions.contains(occasion)) {
        _selectedOccasions.remove(occasion);
      } else {
        _selectedOccasions.add(occasion);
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
            'Classify Proper & Occasions',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Proper',
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: HymnCategory.values
                .map(
                  (HymnCategory proper) => ChoiceChip(
                    key: Key('classify_proper_${proper.label}'),
                    label: Text(proper.label),
                    selected: _selectedProper == proper,
                    onSelected: (bool _) {
                      setState(() {
                        _selectedProper = proper;
                      });
                    },
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 16),
          Text(
            'Occasions',
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kHymnOccasions
                .map(
                  (String occasion) => FilterChip(
                    key: Key('occasion_chip_$occasion'),
                    label: Text(occasion),
                    selected: _selectedOccasions.contains(occasion),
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
                      _selectedOccasions.clear();
                    });
                  },
                  child: const Text('Clear Occasions'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('save_occasions_button'),
                  onPressed: () {
                    final List<String> ordered = kHymnOccasions
                        .where(_selectedOccasions.contains)
                        .toList(growable: false);
                    Navigator.of(context).pop(
                      _HymnClassificationResult(
                        proper: _selectedProper,
                        occasions: ordered,
                      ),
                    );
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
              'Try another hymn number, lyric phrase, or filter.',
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
