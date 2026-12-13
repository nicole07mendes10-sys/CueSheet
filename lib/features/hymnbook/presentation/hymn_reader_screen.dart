import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../setlists/application/setlist_controller.dart';
import '../../setlists/domain/setlist.dart';
import '../application/chord_word_editor.dart';
import '../application/hymnbook_controller.dart';
import '../data/hymn_audio_service.dart';
import '../domain/hymn.dart';
import 'hymn_editor_screen.dart';
import 'widgets/chord_lyric_line.dart';
import 'widgets/reference_audios_card.dart';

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
    this.initialShowChords,
    this.audioPickerService,
    this.audioPlayerService,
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
  /// Defaults to `true` when [isAdminMode] is ON and `false` (Lyrics mode) in User mode.
  final bool? initialShowChords;

  /// Optional audio picker override (defaults to [LocalHymnAudioPickerService]).
  final HymnAudioPickerService? audioPickerService;

  /// Optional audio player override (defaults to [JustAudioPlayerService]).
  final HymnAudioPlayerService? audioPlayerService;

  @override
  State<HymnReaderScreen> createState() => _HymnReaderScreenState();
}

class _HymnReaderScreenState extends State<HymnReaderScreen> {
  late bool _showChords = widget.initialShowChords ?? widget.isAdminMode;
  late int _currentEntryIndex = widget.initialEntryIndex ?? 0;
  int _transposeSemitones = 0;
  String? _trackedHymnSignature;
  late final HymnAudioPickerService _audioPickerService =
      widget.audioPickerService ?? LocalHymnAudioPickerService();
  late final bool _ownsPlayerService = widget.audioPlayerService == null;
  late final HymnAudioPlayerService _audioPlayerService =
      widget.audioPlayerService ?? JustAudioPlayerService();

  @override
  void initState() {
    super.initState();
    _trackedHymnSignature = _signatureFor(
      widget.controller.findById(_resolveEffectiveHymnId()),
    );
    widget.controller.addListener(_handleCatalogChanged);
  }

  @override
  void didUpdateWidget(covariant HymnReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAdminMode && !widget.isAdminMode) {
      _showChords = false;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleCatalogChanged);
    if (_ownsPlayerService) {
      _audioPlayerService.dispose();
    }
    super.dispose();
  }

  String _resolveEffectiveHymnId() {
    final ServiceSetlist? activeSetlist =
        (widget.setlistController != null && widget.setlistId != null)
        ? widget.setlistController!.findById(widget.setlistId!)
        : null;
    if (activeSetlist != null && activeSetlist.entries.isNotEmpty) {
      final int safeIndex = _currentEntryIndex.clamp(
        0,
        activeSetlist.entries.length - 1,
      );
      return activeSetlist.entries[safeIndex].hymnId;
    }
    return widget.hymnId;
  }

  String? _signatureFor(Hymn? hymn) {
    if (hymn == null) {
      return null;
    }
    final String versesBody = hymn.verses
        .map((HymnVerse v) => '${v.label}:${v.lines.join('\n')}')
        .join('|');
    return '${hymn.id}|${hymn.musicalKey}|$versesBody';
  }

  void _handleCatalogChanged() {
    final String? nextSignature = _signatureFor(
      widget.controller.findById(_resolveEffectiveHymnId()),
    );
    if (nextSignature != _trackedHymnSignature) {
      _trackedHymnSignature = nextSignature;
      if (_transposeSemitones != 0 && mounted) {
        setState(() {
          _transposeSemitones = 0;
        });
      }
    }
  }

  void _shiftTranspose(int delta) {
    setState(() {
      _transposeSemitones = stepTransposeOffset(_transposeSemitones, delta);
    });
  }

  void _resetTranspose() {
    setState(() {
      _transposeSemitones = 0;
    });
  }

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

  Future<void> _showAddAudioSheet(Hymn hymn) async {
    if (!hymn.canAddAudioTrack) {
      return;
    }

    final HymnAudioTrack? created = await showModalBottomSheet<HymnAudioTrack>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) => AddAudioTrackSheet(
        hymnId: hymn.id,
        suggestedLabel: _suggestedLabel(hymn.audioTracks.length),
        audioPickerService: _audioPickerService,
      ),
    );

    if (created != null && mounted) {
      widget.controller.addAudioTrack(hymn.id, created);
    }
  }

  void _showPlaceholderTrackNotice() {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Sample placeholder track — attach a real .m4a or .mp3 file in Admin Mode to play.',
          ),
        ),
      );
  }

  void _stepToCue(int nextIndex) {
    unawaited(_audioPlayerService.stop());
    setState(() {
      _currentEntryIndex = nextIndex;
      _transposeSemitones = 0;
    });
    _trackedHymnSignature = _signatureFor(
      widget.controller.findById(_resolveEffectiveHymnId()),
    );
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
        final String activeMusicalKey = transposeKeyName(
          hymn.musicalKey,
          _transposeSemitones,
        );
        final List<HymnVerse> displayedVerses = transposeHymnVerses(
          hymn.verses,
          _transposeSemitones,
          sourceKey: hymn.musicalKey,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(
              hymn.displayReference.isNotEmpty
                  ? hymn.displayReference
                  : hymn.title,
              style: textTheme.titleLarge,
            ),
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
                _HymnHeaderCard(
                  hymn: hymn,
                  activeMusicalKey: activeMusicalKey,
                ),
                if (cueNote != null && cueNote.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  _SetlistChoirNoteBanner(
                    slotLabel: activeEntry!.slot.label,
                    note: cueNote,
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: <Widget>[
                      Padding(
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
                                Text(
                                  'Show Chords',
                                  style: textTheme.titleMedium,
                                ),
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
                      if (_showChords) ...<Widget>[
                        const Divider(height: 1),
                        _TransposeControlBar(
                          activeKey: activeMusicalKey,
                          semitones: _transposeSemitones,
                          onDecrease: () => _shiftTranspose(-1),
                          onIncrease: () => _shiftTranspose(1),
                          onReset: _resetTranspose,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...displayedVerses.map(
                  (HymnVerse verse) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _VerseSection(verse: verse, showChords: _showChords),
                  ),
                ),
                ReferenceAudiosCard(
                  hymn: hymn,
                  isAdminMode: widget.isAdminMode,
                  playerService: _audioPlayerService,
                  onAddTrack: () => _showAddAudioSheet(hymn),
                  onPlaceholderTap: _showPlaceholderTrackNotice,
                  onRemoveTrack: (String trackId) {
                    if (_audioPlayerService.activeTrackId == trackId) {
                      unawaited(_audioPlayerService.stop());
                    }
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
                      ? () => _stepToCue(safeCueIndex - 1)
                      : null,
                  onNext: safeCueIndex < activeSetlist.entries.length - 1
                      ? () => _stepToCue(safeCueIndex + 1)
                      : null,
                )
              : null,
        );
      },
    );
  }
}

class _HymnHeaderCard extends StatelessWidget {
  const _HymnHeaderCard({
    required this.hymn,
    required this.activeMusicalKey,
  });

  final Hymn hymn;
  final String activeMusicalKey;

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
            Row(
              children: <Widget>[
                Text(
                  hymn.category.label.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    letterSpacing: 0.8,
                  ),
                ),
                if (hymn.occasions.isNotEmpty) ...<Widget>[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hymn.occasions.join(' · '),
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.secondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(hymn.title, style: textTheme.displayMedium),
            if (hymn.authorOrTune.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 3),
              Text(hymn.authorOrTune, style: textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                if (hymn.hasBeats) _MetaPill(label: 'Beat ${hymn.beats}'),
                _MetaPill(label: '${hymn.tempoBpm} BPM'),
                if (hymn.counts.trim().isNotEmpty)
                  _MetaPill(label: hymn.counts),
                _MetaPill(label: 'Chord $activeMusicalKey', highlight: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransposeControlBar extends StatelessWidget {
  const _TransposeControlBar({
    required this.activeKey,
    required this.semitones,
    required this.onDecrease,
    required this.onIncrease,
    required this.onReset,
  });

  final String activeKey;
  final int semitones;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String offsetLabel = semitones == 0
        ? ''
        : semitones > 0
        ? ' (+$semitones)'
        : ' ($semitones)';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: <Widget>[
          Text(
            'Transpose',
            style: textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            key: const Key('transpose_down_button'),
            tooltip: 'Transpose down 1 semitone',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            style: IconButton.styleFrom(
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            onPressed: onDecrease,
            icon: const Icon(Icons.remove, size: 16),
          ),
          const SizedBox(width: 6),
          Container(
            key: const Key('transpose_key_pill'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: semitones == 0
                  ? colorScheme.surfaceContainer
                  : colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: semitones == 0
                    ? colorScheme.outlineVariant
                    : colorScheme.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              'Key: $activeKey$offsetLabel',
              style: AppTypography.chordStyle(
                semitones == 0
                    ? colorScheme.onSurface
                    : colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            key: const Key('transpose_up_button'),
            tooltip: 'Transpose up 1 semitone',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            style: IconButton.styleFrom(
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            onPressed: onIncrease,
            icon: const Icon(Icons.add, size: 16),
          ),
          const Spacer(),
          if (semitones != 0)
            TextButton(
              key: const Key('transpose_reset_button'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: onReset,
              child: const Text('Reset'),
            ),
        ],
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
    final bool isNamedSection =
        !verse.isChorus && !verse.label.toLowerCase().startsWith('verse');
    final Color? accentColor = verse.isChorus
        ? colorScheme.primary
        : isNamedSection
        ? colorScheme.secondary
        : null;

    return Container(
      decoration: BoxDecoration(
        color: verse.isChorus || isNamedSection
            ? colorScheme.surfaceContainer
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isNamedSection
              ? colorScheme.secondary.withValues(alpha: 0.35)
              : colorScheme.outlineVariant,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (accentColor != null)
                Container(
                  width: 3,
                  height: 13,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              Text(
                verse.label.toUpperCase(),
                style: textTheme.labelMedium?.copyWith(
                  color: accentColor ?? colorScheme.onSurfaceVariant,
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
      title: Text('Add #${widget.hymn.displayNumber} to Setlist'),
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
