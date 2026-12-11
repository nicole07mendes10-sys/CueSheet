import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../setlists/application/setlist_controller.dart';
import '../../setlists/domain/setlist.dart';
import '../application/hymnbook_controller.dart';
import '../domain/hymn.dart';
import 'hymn_editor_screen.dart';
import 'widgets/chord_lyric_line.dart';

/// Dedicated hymn sheet reader formatted for choir music stands and rehearsals.
class HymnReaderScreen extends StatefulWidget {
  /// Creates a [HymnReaderScreen] reading [hymnId] from [controller].
  ///
  /// When [setlistController], [setlistId], and [initialEntryIndex] are
  /// provided, displays a service cue bar to step through setlist entries.
  const HymnReaderScreen({
    super.key,
    required this.hymnId,
    required this.controller,
    required this.isAdminMode,
    this.setlistController,
    this.setlistId,
    this.initialEntryIndex,
    this.initialShowChords = true,
  });

  /// Initial hymn identifier when opened outside a setlist.
  final String hymnId;

  /// Live hymnbook controller providing reactive updates on edit or audio changes.
  final HymnbookController controller;

  /// Whether Admin editing, setlist adding, and audio slot controls are enabled.
  final bool isAdminMode;

  /// Optional shared setlist controller for cue navigation and Add to Setlist.
  final SetlistController? setlistController;

  /// Optional active setlist identifier when launched from a service lineup.
  final String? setlistId;

  /// Starting index inside [setlistId]'s entries.
  final int? initialEntryIndex;

  /// Initial visibility for inline chords above lyrics.
  final bool initialShowChords;

  @override
  State<HymnReaderScreen> createState() => _HymnReaderScreenState();
}

class _HymnReaderScreenState extends State<HymnReaderScreen> {
  late bool _showChords = widget.initialShowChords;
  late int _currentEntryIndex = widget.initialEntryIndex ?? 0;

  void _openEditor(Hymn hymn) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => HymnEditorScreen(
          controller: widget.controller,
          existingHymn: hymn,
        ),
      ),
    );
  }

  Future<void> _showAddToSetlistDialog(Hymn hymn) async {
    final SetlistController? setlists = widget.setlistController;
    if (setlists == null) {
      return;
    }

    final _SetlistAdditionResult? result =
        await showDialog<_SetlistAdditionResult>(
          context: context,
          builder: (BuildContext dialogContext) => _AddToSetlistDialog(
            hymn: hymn,
            setlists: setlists.setlists,
          ),
        );

    if (result == null || !mounted) {
      return;
    }

    setlists.addEntry(
      result.setlist.id,
      SetlistEntry(
        id: 'entry-${DateTime.now().microsecondsSinceEpoch}',
        hymnId: hymn.id,
        slot: result.slot,
        choirNote: result.choirNote,
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Added "${hymn.title}" to ${result.setlist.title}'),
      ),
    );
  }

  Future<void> _showAddAudioDialog(Hymn hymn) async {
    if (!hymn.canAddAudioTrack) {
      return;
    }

    final HymnAudioTrack? created = await showDialog<HymnAudioTrack>(
      context: context,
      builder: (BuildContext dialogContext) => _AddAudioTrackDialog(
        suggestedLabel: _suggestedLabel(hymn.audioTracks.length),
        suggestedFileName:
            'hymn_${hymn.number}_clip_${hymn.audioTracks.length + 1}.m4a',
      ),
    );

    if (created != null) {
      widget.controller.addAudioTrack(hymn.id, created);
    }
  }

  String _suggestedLabel(int existingCount) {
    const List<String> presets = <String>[
      'Full Choir',
      'Soprano',
      'Alto',
      'Tenor',
      'Bass',
    ];
    if (existingCount < presets.length) {
      return presets[existingCount];
    }
    return 'Part ${existingCount + 1}';
  }

  @override
  Widget build(BuildContext context) {
    final Listenable mergedListenable = widget.setlistController == null
        ? widget.controller
        : Listenable.merge(<Listenable>[
            widget.controller,
            widget.setlistController!,
          ]);

    return ListenableBuilder(
      listenable: mergedListenable,
      builder: (BuildContext context, Widget? child) {
        final ServiceSetlist? activeSetlist =
            (widget.setlistController != null && widget.setlistId != null)
            ? widget.setlistController!.findById(widget.setlistId!)
            : null;
        final bool hasCueBar =
            activeSetlist != null && activeSetlist.entries.isNotEmpty;
        final int safeCueIndex = hasCueBar
            ? _currentEntryIndex.clamp(0, activeSetlist.entries.length - 1)
            : 0;
        final SetlistEntry? activeEntry = hasCueBar
            ? activeSetlist.entries[safeCueIndex]
            : null;
        final String effectiveHymnId = activeEntry?.hymnId ?? widget.hymnId;
        final Hymn? hymn = widget.controller.findById(effectiveHymnId);

        if (hymn == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Hymn Unavailable')),
            body: const Center(child: Text('This hymn could not be found.')),
            bottomNavigationBar: hasCueBar
                ? _SetlistCueBar(
                    currentIndex: safeCueIndex,
                    totalCount: activeSetlist.entries.length,
                    slotLabel: activeEntry!.slot.label,
                    onPrevious: safeCueIndex > 0
                        ? () {
                            setState(() {
                              _currentEntryIndex = safeCueIndex - 1;
                            });
                          }
                        : null,
                    onNext: safeCueIndex < activeSetlist.entries.length - 1
                        ? () {
                            setState(() {
                              _currentEntryIndex = safeCueIndex + 1;
                            });
                          }
                        : null,
                  )
                : null,
          );
        }

        final ThemeData theme = Theme.of(context);
        final ColorScheme colorScheme = theme.colorScheme;
        final TextTheme textTheme = theme.textTheme;
        final String? cueNote = activeEntry?.choirNote;

        return Scaffold(
          appBar: AppBar(
            title: Text('Hymn #${hymn.number}', style: textTheme.titleLarge),
            actions: <Widget>[
              if (widget.isAdminMode && widget.setlistController != null)
                IconButton(
                  key: const Key('add_to_setlist_button'),
                  tooltip: 'Add to Setlist',
                  onPressed: () => _showAddToSetlistDialog(hymn),
                  icon: const Icon(Icons.playlist_add),
                ),
              if (widget.isAdminMode)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    key: const Key('edit_hymn_button'),
                    onPressed: () => _openEditor(hymn),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Hymn'),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: <Widget>[
                _HymnHeaderCard(hymn: hymn),
                if (cueNote != null && cueNote.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  _SetlistChoirNoteBanner(
                    slotLabel: activeEntry!.slot.label,
                    note: cueNote,
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Show Chords', style: textTheme.titleMedium),
                            Text(
                              _showChords
                                  ? 'Musician view · chords aligned above lyrics'
                                  : 'Vocalist view · lyrics only',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                        Switch.adaptive(
                          key: const Key('show_chords_switch'),
                          value: _showChords,
                          activeTrackColor: colorScheme.primary,
                          onChanged: (bool value) {
                            setState(() {
                              _showChords = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ...hymn.verses.map(
                  (HymnVerse verse) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _VerseSection(verse: verse, showChords: _showChords),
                  ),
                ),
                _ReferenceAudiosCard(
                  hymn: hymn,
                  isAdminMode: widget.isAdminMode,
                  onAddTrack: () => _showAddAudioDialog(hymn),
                  onRemoveTrack: (String trackId) {
                    widget.controller.removeAudioTrack(hymn.id, trackId);
                  },
                ),
              ],
            ),
          ),
          bottomNavigationBar: hasCueBar
              ? _SetlistCueBar(
                  currentIndex: safeCueIndex,
                  totalCount: activeSetlist.entries.length,
                  slotLabel: activeEntry!.slot.label,
                  onPrevious: safeCueIndex > 0
                      ? () {
                          setState(() {
                            _currentEntryIndex = safeCueIndex - 1;
                          });
                        }
                      : null,
                  onNext: safeCueIndex < activeSetlist.entries.length - 1
                      ? () {
                          setState(() {
                            _currentEntryIndex = safeCueIndex + 1;
                          });
                        }
                      : null,
                )
              : null,
        );
      },
    );
  }
}

class _HymnHeaderCard extends StatelessWidget {
  const _HymnHeaderCard({required this.hymn});

  final Hymn hymn;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              hymn.category.label.toUpperCase(),
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.primary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(hymn.title, style: textTheme.displayMedium),
            const SizedBox(height: 3),
            Text(hymn.authorOrTune, style: textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                _MetaPill(label: 'Key of ${hymn.musicalKey}', highlight: true),
                _MetaPill(label: '${hymn.beats} Beats'),
                _MetaPill(label: '${hymn.tempoBpm} BPM'),
                _MetaPill(label: hymn.counts),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? colorScheme.secondaryContainer
            : colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlight
              ? colorScheme.secondaryContainer
              : colorScheme.outlineVariant,
        ),
      ),
      child: Text(
        label,
        style: AppTypography.chordStyle(
          highlight
              ? colorScheme.onSecondaryContainer
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _VerseSection extends StatelessWidget {
  const _VerseSection({required this.verse, required this.showChords});

  final HymnVerse verse;
  final bool showChords;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Container(
      decoration: BoxDecoration(
        color: verse.isChorus
            ? colorScheme.surfaceContainer
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (verse.isChorus)
                Container(
                  width: 3,
                  height: 13,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              Text(
                verse.label.toUpperCase(),
                style: textTheme.labelMedium?.copyWith(
                  color: verse.isChorus
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...verse.lines.map(
            (String line) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChordLyricLine(line: line, showChords: showChords),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferenceAudiosCard extends StatelessWidget {
  const _ReferenceAudiosCard({
    required this.hymn,
    required this.isAdminMode,
    required this.onAddTrack,
    required this.onRemoveTrack,
  });

  final Hymn hymn;
  final bool isAdminMode;
  final VoidCallback onAddTrack;
  final ValueChanged<String> onRemoveTrack;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final int trackCount = hymn.audioTracks.length;
    final bool atLimit = !hymn.canAddAudioTrack;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.headphones_outlined,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Reference Audios ($trackCount / ${Hymn.maxAudioTracks})',
                      style: textTheme.titleMedium,
                    ),
                  ],
                ),
                if (atLimit)
                  Text(
                    'Max 5 audio clips reached',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (hymn.audioTracks.isEmpty)
              Text(
                isAdminMode
                    ? 'No reference clips attached yet. Add up to ${Hymn.maxAudioTracks} choir part clips below.'
                    : 'No reference audio clips attached for this hymn yet.',
                style: textTheme.bodySmall,
              )
            else
              ...hymn.audioTracks.map(
                (HymnAudioTrack track) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.audio_file_outlined,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                track.label,
                                style: textTheme.labelLarge,
                              ),
                              Text(
                                track.fileNameOrUrl,
                                style: textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          track.durationLabel,
                          style: textTheme.labelMedium,
                        ),
                        if (isAdminMode) ...<Widget>[
                          const SizedBox(width: 4),
                          IconButton(
                            key: Key('remove_audio_${track.id}'),
                            tooltip: 'Remove clip',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => onRemoveTrack(track.id),
                            icon: Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (isAdminMode) ...<Widget>[
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('add_audio_track_button'),
                  onPressed: atLimit ? null : onAddTrack,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(
                    atLimit
                        ? 'Max 5 audio clips reached'
                        : 'Add Audio Track',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddAudioTrackDialog extends StatefulWidget {
  const _AddAudioTrackDialog({
    required this.suggestedLabel,
    required this.suggestedFileName,
  });

  final String suggestedLabel;
  final String suggestedFileName;

  @override
  State<_AddAudioTrackDialog> createState() => _AddAudioTrackDialogState();
}

class _AddAudioTrackDialogState extends State<_AddAudioTrackDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController = TextEditingController(
    text: widget.suggestedLabel,
  );
  late final TextEditingController _fileController = TextEditingController(
    text: widget.suggestedFileName,
  );
  final TextEditingController _durationController = TextEditingController(
    text: '3:00',
  );

  @override
  void dispose() {
    _labelController.dispose();
    _fileController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(
      HymnAudioTrack(
        id: 'track-${DateTime.now().microsecondsSinceEpoch}',
        label: _labelController.text.trim(),
        fileNameOrUrl: _fileController.text.trim(),
        durationLabel: _durationController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Reference Audio'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                key: const Key('audio_label_field'),
                controller: _labelController,
                decoration: const InputDecoration(
                  labelText: 'Track Label',
                  hintText: 'Full Choir, Soprano, Alto...',
                ),
                validator: (String? value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Label is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('audio_file_field'),
                controller: _fileController,
                decoration: const InputDecoration(
                  labelText: 'Clip / File Name',
                  hintText: 'soprano_part.m4a',
                ),
                validator: (String? value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'File or clip name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('audio_duration_field'),
                controller: _durationController,
                decoration: const InputDecoration(
                  labelText: 'Duration',
                  hintText: '3:15',
                ),
                validator: (String? value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Duration is required';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('confirm_add_audio_button'),
          onPressed: _submit,
          child: const Text('Add Clip'),
        ),
      ],
    );
  }
}

class _SetlistChoirNoteBanner extends StatelessWidget {
  const _SetlistChoirNoteBanner({required this.slotLabel, required this.note});

  final String slotLabel;
  final String note;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.sticky_note_2_outlined,
            size: 16,
            color: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$slotLabel cue: $note',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetlistCueBar extends StatelessWidget {
  const _SetlistCueBar({
    required this.currentIndex,
    required this.totalCount,
    required this.slotLabel,
    required this.onPrevious,
    required this.onNext,
  });

  final int currentIndex;
  final int totalCount;
  final String slotLabel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: <Widget>[
              TextButton.icon(
                key: const Key('cue_prev_button'),
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left, size: 20),
                label: const Text('Prev'),
              ),
              Expanded(
                child: Text(
                  '${currentIndex + 1} of $totalCount · $slotLabel',
                  style: textTheme.labelLarge,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                key: const Key('cue_next_button'),
                onPressed: onNext,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.chevron_right, size: 20),
                label: const Text('Next'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

@immutable
final class _SetlistAdditionResult {
  const _SetlistAdditionResult({
    required this.setlist,
    required this.slot,
    required this.choirNote,
  });

  final ServiceSetlist setlist;
  final LiturgicalSlot slot;
  final String? choirNote;
}

class _AddToSetlistDialog extends StatefulWidget {
  const _AddToSetlistDialog({required this.hymn, required this.setlists});

  final Hymn hymn;
  final List<ServiceSetlist> setlists;

  @override
  State<_AddToSetlistDialog> createState() => _AddToSetlistDialogState();
}

class _AddToSetlistDialogState extends State<_AddToSetlistDialog> {
  final TextEditingController _noteController = TextEditingController();
  late ServiceSetlist? _selectedSetlist = widget.setlists.isEmpty
      ? null
      : widget.setlists.first;
  LiturgicalSlot _selectedSlot = LiturgicalSlot.entrance;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (widget.setlists.isEmpty) {
      return AlertDialog(
        title: const Text('Add to Setlist'),
        content: const Text('Create a setlist in the Setlists tab first.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text('Add #${widget.hymn.number} to Setlist'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(widget.hymn.title, style: textTheme.titleMedium),
            const SizedBox(height: 12),
            DropdownButtonFormField<ServiceSetlist>(
              key: const Key('add_to_setlist_dropdown'),
              initialValue: _selectedSetlist,
              decoration: const InputDecoration(labelText: 'Setlist'),
              items: widget.setlists
                  .map(
                    (ServiceSetlist item) => DropdownMenuItem<ServiceSetlist>(
                      value: item,
                      child: Text(
                        item.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (ServiceSetlist? value) {
                setState(() {
                  _selectedSetlist = value;
                });
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<LiturgicalSlot>(
              key: const Key('add_to_setlist_slot_dropdown'),
              initialValue: _selectedSlot,
              decoration: const InputDecoration(labelText: 'Liturgical Slot'),
              items: LiturgicalSlot.values
                  .map(
                    (LiturgicalSlot slot) => DropdownMenuItem<LiturgicalSlot>(
                      value: slot,
                      child: Text(slot.label),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (LiturgicalSlot? value) {
                if (value != null) {
                  setState(() {
                    _selectedSlot = value;
                  });
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('add_to_setlist_note_field'),
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Optional Choir Note',
                hintText: 'e.g. Capo 2 · Repeat chorus twice',
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('confirm_add_to_setlist_button'),
          onPressed: _selectedSetlist == null
              ? null
              : () {
                  final String note = _noteController.text.trim();
                  Navigator.of(context).pop(
                    _SetlistAdditionResult(
                      setlist: _selectedSetlist!,
                      slot: _selectedSlot,
                      choirNote: note.isEmpty ? null : note,
                    ),
                  );
                },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
