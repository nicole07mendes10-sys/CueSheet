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
          return matchesCategory && hymn.matchesQuery(_searchQuery);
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
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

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
      selectedColor: colorScheme.primaryContainer,
      side: BorderSide(
        color: selected ? colorScheme.primary : colorScheme.outlineVariant,
      ),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _HymnIndexRow extends StatelessWidget {
  const _HymnIndexRow({required this.hymn, required this.onTap});

  final Hymn hymn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
              child: const Text('Clear filters'),
            ),
          ],
        ),
      ),
    );
  }
}
