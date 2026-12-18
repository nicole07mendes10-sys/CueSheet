import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../hymnbook/application/hymnbook_controller.dart';
import '../../../hymnbook/domain/hymn.dart';
import '../../domain/setlist.dart';

/// Searchable hymn picker sheet for adding a [Hymn] with a [LiturgicalSlot]
/// and optional choir note to a setlist.
class SetlistEntryPickerSheet extends StatefulWidget {
  /// Creates a [SetlistEntryPickerSheet].
  const SetlistEntryPickerSheet({
    super.key,
    required this.hymnbookController,
    required this.onSelectEntry,
  });

  /// Live hymnbook controller supplying searchable hymns.
  final HymnbookController hymnbookController;

  /// Callback invoked when the admin picks a hymn, slot, and optional note.
  final void Function(Hymn hymn, LiturgicalSlot slot, String? choirNote)
  onSelectEntry;

  @override
  State<SetlistEntryPickerSheet> createState() =>
      _SetlistEntryPickerSheetState();
}

class _SetlistEntryPickerSheetState extends State<SetlistEntryPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  String _query = '';
  LiturgicalSlot _selectedSlot = LiturgicalSlot.entrance;

  @override
  void dispose() {
    _searchController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _dismissKeyboard,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.82,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Add Hymn to Setlist',
                        style: textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: LiturgicalSlot.values
                      .map(
                        (LiturgicalSlot slot) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(slot.label),
                            selected: _selectedSlot == slot,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            backgroundColor: colorScheme.surfaceContainer,
                            selectedColor: colorScheme.primaryContainer,
                            side: BorderSide(
                              color: _selectedSlot == slot
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                            ),
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: _selectedSlot == slot
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant,
                            ),
                            onSelected: (bool _) {
                              setState(() {
                                _selectedSlot = slot;
                              });
                            },
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: TextField(
                  key: const Key('picker_choir_note_field'),
                  controller: _noteController,
                  style: textTheme.bodyMedium,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Optional Choir Note',
                    hintText: 'e.g. Capo 2 · Repeat chorus twice',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: TextField(
                  key: const Key('picker_search_field'),
                  controller: _searchController,
                  style: textTheme.bodyMedium,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (String _) => _dismissKeyboard(),
                  onTapOutside: (PointerDownEvent _) => _dismissKeyboard(),
                  onChanged: (String value) {
                    setState(() {
                      _query = value;
                    });
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search hymns by number, title, or lyrics...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                              });
                            },
                            icon: const Icon(Icons.close, size: 18),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.hymnbookController,
                  builder: (BuildContext context, Widget? child) {
                    final List<Hymn> matches = widget.hymnbookController.hymns
                        .where((Hymn hymn) => hymn.matchesQuery(_query))
                        .toList(growable: false);

                    if (matches.isEmpty) {
                      return Center(
                        child: Text(
                          'No matching hymns',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: matches.length,
                      separatorBuilder: (BuildContext context, int index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final Hymn hymn = matches[index];
                        final String cueSummary = <String>[
                          if (hymn.hasBeats) 'Beat ${hymn.beats}',
                          if (hymn.tempoBpm > 0) '${hymn.tempoBpm} BPM',
                          if (hymn.counts.trim().isNotEmpty) hymn.counts.trim(),
                        ].join(' · ');
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: Key('pick_hymn_${hymn.id}'),
                            onTap: () {
                              final String trimmedNote =
                                  _noteController.text.trim();
                              widget.onSelectEntry(
                                hymn,
                                _selectedSlot,
                                trimmedNote.isEmpty ? null : trimmedNote,
                              );
                              Navigator.of(context).pop();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Text(
                                    hymn.displayReference.isNotEmpty
                                        ? hymn.displayReference
                                        : '—',
                                    style: textTheme.titleSmall?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          hymn.title,
                                          style: textTheme.titleLarge?.copyWith(
                                            fontSize: 15.5,
                                            height: 1.2,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (cueSummary.isNotEmpty)
                                          Text(
                                            cueSummary,
                                            style: textTheme.bodySmall,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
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
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        'Chord ${hymn.musicalKey}',
                                        style: AppTypography.chordStyle(
                                          colorScheme.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.add_circle_outline,
                                    color: colorScheme.primary,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
