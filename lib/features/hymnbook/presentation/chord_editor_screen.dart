import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../application/chord_word_editor.dart';

/// Strongly typed result returned from [ChordEditorScreen] when the Admin
/// taps **Apply Chords**.
@immutable
final class ChordEditorResult {
  /// Creates an immutable [ChordEditorResult].
  const ChordEditorResult({
    required this.lyricsText,
    required this.musicalKey,
  });

  /// Updated inline-chord lyrics text.
  final String lyricsText;

  /// Updated musical key (reflecting any permanent transposition performed).
  final String musicalKey;
}

/// Interactive tap-a-word chord placement screen launched from
/// [HymnEditorScreen]. Returns a [ChordEditorResult] when the Admin taps
/// **Apply Chords**, or `null` if cancelled.
class ChordEditorScreen extends StatefulWidget {
  /// Creates a [ChordEditorScreen].
  const ChordEditorScreen({
    super.key,
    required this.initialLyricsText,
    required this.musicalKey,
    this.hymnTitle,
  });

  /// Current lyrics/chords text from [HymnEditorScreen].
  final String initialLyricsText;

  /// Current musical key used for default chord roots and diatonic quick picks.
  final String musicalKey;

  /// Optional hymn title displayed in the header.
  final String? hymnTitle;

  @override
  State<ChordEditorScreen> createState() => _ChordEditorScreenState();
}

class _ChordEditorScreenState extends State<ChordEditorScreen> {
  late ChordDocument _document = parseChordDocument(widget.initialLyricsText);
  late String _musicalKey = widget.musicalKey.trim().isEmpty
      ? 'G'
      : widget.musicalKey.trim();
  int _netSemitones = 0;

  void _transposePermanent(int delta) {
    final String nextKey = transposeKeyName(_musicalKey, delta);
    final bool preferFlats = prefersFlatsForKey(nextKey);
    setState(() {
      _document = _document.transposed(delta, preferFlats: preferFlats);
      _musicalKey = nextKey;
      _netSemitones = stepTransposeOffset(_netSemitones, delta);
    });
  }

  Future<void> _editWordChord({
    required int sectionIndex,
    required int lineIndex,
    required int tokenIndex,
    required ChordWordToken token,
  }) async {
    final _ChordSheetAction? action =
        await showModalBottomSheet<_ChordSheetAction>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (BuildContext sheetContext) => _ChordPickerSheet(
            wordLabel: token.word,
            existingChord: token.chord,
            musicalKey: _musicalKey,
          ),
        );

    if (action == null || !mounted) {
      return;
    }

    setState(() {
      _document = _document.withTokenChord(
        sectionIndex: sectionIndex,
        lineIndex: lineIndex,
        tokenIndex: tokenIndex,
        chord: action.shouldRemove ? null : action.chordSymbol,
      );
    });
  }

  void _applyAndClose() {
    Navigator.of(context).pop(
      ChordEditorResult(
        lyricsText: _document.serialize(),
        musicalKey: _musicalKey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String keyRoot = normalizeMusicalKeyRoot(_musicalKey);
    final String offsetSuffix = _netSemitones == 0
        ? ''
        : _netSemitones > 0
        ? ' (+$_netSemitones)'
        : ' ($_netSemitones)';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Edit Chords', style: textTheme.titleLarge),
            Text(
              (widget.hymnTitle != null && widget.hymnTitle!.trim().isNotEmpty)
                  ? '${widget.hymnTitle!.trim()} · Key of $keyRoot'
                  : 'Key of $keyRoot · Tap any word',
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              key: const Key('chord_editor_done_button'),
              onPressed: _applyAndClose,
              child: const Text('Apply Chords'),
            ),
          ),
        ],
      ),
      body: _document.sections.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No lyric words found to place chords on yet.',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            'Transpose:',
                            style: textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            key: const Key('editor_transpose_down_button'),
                            tooltip: 'Transpose down 1 semitone',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            style: IconButton.styleFrom(
                              side: BorderSide(
                                color: colorScheme.outlineVariant,
                              ),
                            ),
                            onPressed: () => _transposePermanent(-1),
                            icon: const Icon(Icons.remove, size: 16),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            key: const Key('editor_transpose_key_pill'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _netSemitones == 0
                                  ? colorScheme.surfaceContainerLow
                                  : colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _netSemitones == 0
                                    ? colorScheme.outlineVariant
                                    : colorScheme.primary.withValues(
                                        alpha: 0.35,
                                      ),
                              ),
                            ),
                            child: Text(
                              'Key: $_musicalKey$offsetSuffix',
                              style: AppTypography.chordStyle(
                                _netSemitones == 0
                                    ? colorScheme.onSurface
                                    : colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            key: const Key('editor_transpose_up_button'),
                            tooltip: 'Transpose up 1 semitone',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            style: IconButton.styleFrom(
                              side: BorderSide(
                                color: colorScheme.outlineVariant,
                              ),
                            ),
                            onPressed: () => _transposePermanent(1),
                            icon: const Icon(Icons.add, size: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.touch_app_outlined,
                            size: 16,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Tap any word to add, change, or remove a chord above it.',
                              style: textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (int s = 0; s < _document.sections.length; s++) ...<Widget>[
                  _ChordSectionCard(
                    sectionIndex: s,
                    section: _document.sections[s],
                    onTapToken:
                        (int lineIndex, int tokenIndex, ChordWordToken token) =>
                            _editWordChord(
                              sectionIndex: s,
                              lineIndex: lineIndex,
                              tokenIndex: tokenIndex,
                              token: token,
                            ),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
    );
  }
}

class _ChordSectionCard extends StatelessWidget {
  const _ChordSectionCard({
    required this.sectionIndex,
    required this.section,
    required this.onTapToken,
  });

  final int sectionIndex;
  final ChordSection section;
  final void Function(int lineIndex, int tokenIndex, ChordWordToken token)
  onTapToken;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final bool isNamedSection =
        !section.isChorus && !section.label.toLowerCase().startsWith('verse');
    final Color? accentColor = section.isChorus
        ? colorScheme.primary
        : isNamedSection
        ? colorScheme.secondary
        : null;

    return Container(
      decoration: BoxDecoration(
        color: section.isChorus || isNamedSection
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
                section.label.toUpperCase(),
                style: textTheme.labelMedium?.copyWith(
                  color: accentColor ?? colorScheme.onSurfaceVariant,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (int l = 0; l < section.lines.length; l++) ...<Widget>[
            _InteractiveChordLine(
              sectionIndex: sectionIndex,
              lineIndex: l,
              line: section.lines[l],
              onTapToken: (int tokenIndex, ChordWordToken token) =>
                  onTapToken(l, tokenIndex, token),
            ),
            if (l < section.lines.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _InteractiveChordLine extends StatelessWidget {
  const _InteractiveChordLine({
    required this.sectionIndex,
    required this.lineIndex,
    required this.line,
    required this.onTapToken,
  });

  final int sectionIndex;
  final int lineIndex;
  final ChordLine line;
  final void Function(int tokenIndex, ChordWordToken token) onTapToken;

  @override
  Widget build(BuildContext context) {
    final List<List<int>> wordGroups = line.groupedTokenIndices();

    return Wrap(
      spacing: 5,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: wordGroups
          .map((List<int> tokenIndices) {
            final bool isCompoundWord = tokenIndices.length > 1;
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: tokenIndices
                  .map((int tokenIndex) {
                    final ChordWordToken token = line.tokens[tokenIndex];
                    return _TappableWordTile(
                      key: Key(
                        'chord_word_${sectionIndex}_${lineIndex}_$tokenIndex',
                      ),
                      token: token,
                      compactHorizontal: isCompoundWord,
                      onTap: () => onTapToken(tokenIndex, token),
                    );
                  })
                  .toList(growable: false),
            );
          })
          .toList(growable: false),
    );
  }
}

class _TappableWordTile extends StatelessWidget {
  const _TappableWordTile({
    super.key,
    required this.token,
    required this.compactHorizontal,
    required this.onTap,
  });

  final ChordWordToken token;
  final bool compactHorizontal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextStyle lyricStyle =
        theme.textTheme.bodyLarge?.copyWith(height: 1.35) ??
        const TextStyle(fontSize: 16, height: 1.35);
    final TextStyle chordStyle = AppTypography.chordStyle(colorScheme.primary);
    final bool hasChord = token.hasChord;
    final String displayWord = token.word.isEmpty ? '·' : token.word;

    return Material(
      color: hasChord
          ? colorScheme.primary.withValues(alpha: 0.1)
          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.42),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compactHorizontal ? 4 : 7,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: hasChord
                  ? colorScheme.primary.withValues(alpha: 0.35)
                  : colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                hasChord ? token.chord! : ' ',
                style: chordStyle,
              ),
              const SizedBox(height: 1),
              Text(displayWord, style: lyricStyle),
            ],
          ),
        ),
      ),
    );
  }
}

@immutable
final class _ChordSheetAction {
  const _ChordSheetAction.set(String this.chordSymbol) : shouldRemove = false;

  const _ChordSheetAction.remove() : chordSymbol = null, shouldRemove = true;

  final String? chordSymbol;
  final bool shouldRemove;
}

class _ChordPickerSheet extends StatefulWidget {
  const _ChordPickerSheet({
    required this.wordLabel,
    required this.existingChord,
    required this.musicalKey,
  });

  final String wordLabel;
  final String? existingChord;
  final String musicalKey;

  @override
  State<_ChordPickerSheet> createState() => _ChordPickerSheetState();
}

class _ChordPickerSheetState extends State<_ChordPickerSheet> {
  late String _root;
  late String _qualitySuffix;
  late String _bassNote;
  late final List<ChordQualityOption> _qualityItems;

  bool get _hasExistingChord =>
      widget.existingChord != null && widget.existingChord!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    final ParsedChord? parsed = _hasExistingChord
        ? parseChordSymbol(widget.existingChord!)
        : null;

    if (parsed != null) {
      _root = parsed.root;
      _qualitySuffix = parsed.qualitySuffix;
      _bassNote = parsed.bassNote ?? '';
    } else {
      _root = normalizeMusicalKeyRoot(widget.musicalKey);
      _qualitySuffix = '';
      _bassNote = '';
    }

    final bool hasPresetQuality = chordQualityOptions.any(
      (ChordQualityOption opt) => opt.suffix == _qualitySuffix,
    );
    _qualityItems = hasPresetQuality
        ? chordQualityOptions
        : <ChordQualityOption>[
            ...chordQualityOptions,
            ChordQualityOption(
              label: 'Custom ($_qualitySuffix)',
              suffix: _qualitySuffix,
            ),
          ];
  }

  String get _previewSymbol => buildChordSymbol(
    root: _root,
    qualitySuffix: _qualitySuffix,
    bassNote: _bassNote.isEmpty ? null : _bassNote,
  );

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String keyRoot = normalizeMusicalKeyRoot(widget.musicalKey);
    final List<String> quickPicks = diatonicQuickPicksForKey(widget.musicalKey);
    final String wordHeading = widget.wordLabel.trim().isEmpty
        ? 'Selected space'
        : '"${widget.wordLabel.trim()}"';

    return SingleChildScrollView(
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
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _hasExistingChord ? 'Edit Chord' : 'Add Chord',
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      wordHeading,
                      style: textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                key: const Key('chord_preview_pill'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _previewSymbol,
                  style: AppTypography.chordStyle(
                    colorScheme.onPrimaryContainer,
                  ).copyWith(fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  key: const Key('chord_root_dropdown'),
                  initialValue: _root,
                  menuMaxHeight: 320,
                  decoration: const InputDecoration(labelText: 'Key / Root'),
                  items: chordRootNotes
                      .map(
                        (String note) => DropdownMenuItem<String>(
                          value: note,
                          child: Text(note),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (String? next) {
                    if (next != null) {
                      setState(() {
                        _root = next;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  key: const Key('chord_quality_dropdown'),
                  initialValue: _qualitySuffix,
                  menuMaxHeight: 320,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Chord Type'),
                  items: _qualityItems
                      .map(
                        (ChordQualityOption option) => DropdownMenuItem<String>(
                          value: option.suffix,
                          child: Text(
                            option.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (String? next) {
                    if (next != null) {
                      setState(() {
                        _qualitySuffix = next;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('chord_bass_dropdown'),
            initialValue: _bassNote,
            menuMaxHeight: 320,
            decoration: const InputDecoration(
              labelText: 'Bass Note (Slash, optional)',
            ),
            items: <DropdownMenuItem<String>>[
              const DropdownMenuItem<String>(
                value: '',
                child: Text('None'),
              ),
              ...chordRootNotes.map(
                (String note) => DropdownMenuItem<String>(
                  value: note,
                  child: Text('/$note'),
                ),
              ),
            ],
            onChanged: (String? next) {
              if (next != null) {
                setState(() {
                  _bassNote = next;
                });
              }
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Quick Picks in Key of $keyRoot (tap to apply)',
            style: textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: quickPicks
                .map(
                  (String chord) => ActionChip(
                    key: Key('quick_pick_$chord'),
                    label: Text(
                      chord,
                      style: AppTypography.chordStyle(colorScheme.onSurface),
                    ),
                    onPressed: () {
                      Navigator.of(
                        context,
                      ).pop(_ChordSheetAction.set(chord));
                    },
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              if (_hasExistingChord) ...<Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('remove_chord_button'),
                    onPressed: () {
                      Navigator.of(
                        context,
                      ).pop(const _ChordSheetAction.remove());
                    },
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Remove Chord'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('apply_chord_button'),
                  onPressed: () {
                    Navigator.of(
                      context,
                    ).pop(_ChordSheetAction.set(_previewSymbol));
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Apply Chord'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
