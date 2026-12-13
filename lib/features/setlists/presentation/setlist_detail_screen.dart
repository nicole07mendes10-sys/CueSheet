import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../hymnbook/application/hymnbook_controller.dart';
import '../../hymnbook/domain/hymn.dart';
import '../../hymnbook/presentation/hymn_reader_screen.dart';
import '../application/setlist_controller.dart';
import '../domain/setlist.dart';
import 'widgets/setlist_entry_picker_sheet.dart';

/// Detail screen for a single [ServiceSetlist], displaying ordered hymn cues,
/// Admin reorder/add/remove controls, and opening [HymnReaderScreen] with cue stepping.
class SetlistDetailScreen extends StatelessWidget {
  /// Creates a [SetlistDetailScreen].
  const SetlistDetailScreen({
    super.key,
    required this.setlistId,
    required this.setlistController,
    required this.hymnbookController,
    required this.isAdminMode,
  });

  /// Identifier of the setlist being viewed.
  final String setlistId;

  /// Shared setlist state controller.
  final SetlistController setlistController;

  /// Shared hymnbook controller used to resolve live hymn metadata and lyrics.
  final HymnbookController hymnbookController;

  /// Whether Admin editing controls are enabled.
  final bool isAdminMode;

  void _openPicker(BuildContext context, ServiceSetlist setlist) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) => SetlistEntryPickerSheet(
        hymnbookController: hymnbookController,
        onSelectEntry: (Hymn hymn, LiturgicalSlot slot, String? choirNote) {
          setlistController.addEntry(
            setlist.id,
            SetlistEntry(
              id: 'entry-${DateTime.now().microsecondsSinceEpoch}',
              hymnId: hymn.id,
              slot: slot,
              choirNote: choirNote,
            ),
          );
        },
      ),
    );
  }

  void _openReaderAt(
    BuildContext context,
    ServiceSetlist setlist,
    int index,
    Hymn hymn,
  ) {
    final SetlistEntry entry = setlist.entries[index];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => HymnReaderScreen(
          hymnId: hymn.id,
          controller: hymnbookController,
          setlistController: setlistController,
          setlistId: setlist.id,
          initialEntryIndex: index,
          isAdminMode: isAdminMode,
          initialTransposeSemitones: entry.transposeSemitones,
          setlistContextName: setlist.title,
          onSaveSetlistTranspose: (int semitones) =>
              setlistController.updateEntryTranspose(
                setlist.id,
                entry.id,
                semitones,
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        setlistController,
        hymnbookController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final ServiceSetlist? setlist = setlistController.findById(setlistId);
        if (setlist == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Setlist Unavailable')),
            body: const Center(
              child: Text('This setlist is no longer available.'),
            ),
          );
        }

        final ThemeData theme = Theme.of(context);
        final ColorScheme colorScheme = theme.colorScheme;
        final TextTheme textTheme = theme.textTheme;

        return Scaffold(
          appBar: AppBar(
            title: Text(setlist.serviceDate, style: textTheme.titleLarge),
            actions: <Widget>[
              if (isAdminMode)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    key: const Key('setlist_add_hymn_button'),
                    onPressed: () => _openPicker(context, setlist),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Hymn'),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: _SetlistHeaderCard(setlist: setlist),
                ),
                Expanded(
                  child: setlist.entries.isEmpty
                      ? _EmptySetlistState(
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                          isAdminMode: isAdminMode,
                          onAddHymn: () => _openPicker(context, setlist),
                        )
                      : isAdminMode
                      ? ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                          buildDefaultDragHandles: false,
                          itemCount: setlist.entries.length,
                          onReorderItem: (int oldIndex, int newIndex) {
                            setlistController.reorderEntry(
                              setlist.id,
                              oldIndex,
                              newIndex,
                            );
                          },
                          itemBuilder: (BuildContext context, int index) {
                            final SetlistEntry entry = setlist.entries[index];
                            final Hymn? hymn = hymnbookController.findById(
                              entry.hymnId,
                            );
                            return Padding(
                              key: ValueKey<String>(entry.id),
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _SetlistEntryRow(
                                index: index,
                                entry: entry,
                                hymn: hymn,
                                isAdminMode: true,
                                onTap: hymn == null
                                    ? null
                                    : () => _openReaderAt(
                                        context,
                                        setlist,
                                        index,
                                        hymn,
                                      ),
                                onRemove: () {
                                  setlistController.removeEntry(
                                    setlist.id,
                                    entry.id,
                                  );
                                },
                              ),
                            );
                          },
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                          itemCount: setlist.entries.length,
                          separatorBuilder: (BuildContext context, int index) =>
                              const SizedBox(height: 8),
                          itemBuilder: (BuildContext context, int index) {
                            final SetlistEntry entry = setlist.entries[index];
                            final Hymn? hymn = hymnbookController.findById(
                              entry.hymnId,
                            );
                            return _SetlistEntryRow(
                              index: index,
                              entry: entry,
                              hymn: hymn,
                              isAdminMode: false,
                              onTap: hymn == null
                                  ? null
                                  : () => _openReaderAt(
                                      context,
                                      setlist,
                                      index,
                                      hymn,
                                    ),
                              onRemove: null,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SetlistHeaderCard extends StatelessWidget {
  const _SetlistHeaderCard({required this.setlist});

  final ServiceSetlist setlist;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final int count = setlist.entries.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  setlist.serviceDate.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    letterSpacing: 0.7,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count ${count == 1 ? 'hymn' : 'hymns'}',
                    style: AppTypography.chordStyle(
                      colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(setlist.title, style: textTheme.displayMedium),
            if (setlist.subtitle.isNotEmpty) ...<Widget>[
              const SizedBox(height: 3),
              Text(setlist.subtitle, style: textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _SetlistEntryRow extends StatelessWidget {
  const _SetlistEntryRow({
    required this.index,
    required this.entry,
    required this.hymn,
    required this.isAdminMode,
    required this.onTap,
    required this.onRemove,
  });

  final int index;
  final SetlistEntry entry;
  final Hymn? hymn;
  final bool isAdminMode;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String? note = entry.choirNote;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (isAdminMode)
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 8),
                  child: ReorderableDragStartListener(
                    index: index,
                    child: Icon(
                      Icons.drag_handle,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.only(top: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  '${index + 1}',
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            entry.slot.label,
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        if (hymn != null &&
                            hymn!.displayReference.isNotEmpty)
                          Text(
                            hymn!.displayReference,
                            style: textTheme.labelMedium,
                          ),
                        if (hymn != null && entry.transposeSemitones != 0)
                          Container(
                            key: Key('setlist_entry_key_badge_$index'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Key: ${resolveEffectiveKeyLabel(hymn!, entry.transposeSemitones)}',
                              style: AppTypography.chordStyle(
                                colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hymn?.title ?? 'Hymn unavailable (${entry.hymnId})',
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: 16,
                        height: 1.22,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (hymn != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        '${hymn!.hasBeats ? 'Beat ${hymn!.beats} · ' : ''}${hymn!.tempoBpm} BPM · ${hymn!.counts} · Chord ${hymn!.musicalKey}',
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (note != null && note.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.sticky_note_2_outlined,
                              size: 14,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                note,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isAdminMode && onRemove != null)
                IconButton(
                  key: Key('remove_entry_${entry.id}'),
                  tooltip: 'Remove from setlist',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: colorScheme.error,
                  ),
                )
              else if (hymn != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10, left: 4),
                  child: Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySetlistState extends StatelessWidget {
  const _EmptySetlistState({
    required this.colorScheme,
    required this.textTheme,
    required this.isAdminMode,
    required this.onAddHymn,
  });

  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final bool isAdminMode;
  final VoidCallback onAddHymn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.queue_music_outlined,
              size: 40,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No hymns in this setlist yet',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isAdminMode
                  ? 'Add hymns from your catalog and arrange them for the service.'
                  : 'An admin has not added hymns to this service lineup yet.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (isAdminMode) ...<Widget>[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onAddHymn,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Hymn'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
