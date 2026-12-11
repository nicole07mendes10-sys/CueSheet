import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../data/sample_hymns.dart';
import '../domain/hymn.dart';
import 'hymn_reader_screen.dart';

/// Searchable, filterable Hymnbook index screen.
class HymnbookScreen extends StatefulWidget {
  /// Creates the [HymnbookScreen] backed by [hymns].
  const HymnbookScreen({super.key, this.hymns = sampleHymns});

  /// Catalog of hymns displayed in the index.
  final List<Hymn> hymns;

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

  List<Hymn> get _filteredHymns {
    return widget.hymns
        .where((Hymn hymn) {
          final bool matchesCategory =
              _selectedCategory == null || hymn.category == _selectedCategory;
          return matchesCategory && hymn.matchesQuery(_searchQuery);
        })
        .toList(growable: false);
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
        builder: (BuildContext context) => HymnReaderScreen(hymn: hymn),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final List<Hymn> results = _filteredHymns;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: TextField(
            key: const Key('hymnbook_search_field'),
            controller: _searchController,
            onChanged: (String value) {
              setState(() {
                _searchQuery = value;
              });
            },
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search by number, title, or lyrics...',
              prefixIcon: const Icon(Icons.search),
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
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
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
                  padding: const EdgeInsets.only(left: 8),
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
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '${results.length} ${results.length == 1 ? 'hymn' : 'hymns'}',
                style: textTheme.labelMedium,
              ),
              if (_selectedCategory != null || _searchQuery.trim().isNotEmpty)
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Clear filters'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: results.isEmpty
              ? _EmptyHymnbookState(
                  colorScheme: colorScheme,
                  textTheme: textTheme,
                  onClearFilters: _clearFilters,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: results.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(height: 10),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  '${hymn.number}',
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      hymn.title,
                      style: textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${hymn.category.label} · ${hymn.authorOrTune}',
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Key of ${hymn.musicalKey}',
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.menu_book_outlined,
              size: 44,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 20),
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
