import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../domain/hymn.dart';
import 'widgets/chord_lyric_line.dart';

/// Dedicated hymn sheet reader formatted for choir music stands and rehearsals.
class HymnReaderScreen extends StatefulWidget {
  /// Creates a [HymnReaderScreen] displaying [hymn].
  const HymnReaderScreen({
    super.key,
    required this.hymn,
    this.initialShowChords = true,
  });

  /// Hymn to display.
  final Hymn hymn;

  /// Initial visibility for inline chords above lyrics.
  final bool initialShowChords;

  @override
  State<HymnReaderScreen> createState() => _HymnReaderScreenState();
}

class _HymnReaderScreenState extends State<HymnReaderScreen> {
  late bool _showChords = widget.initialShowChords;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final Hymn hymn = widget.hymn;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hymn #${hymn.number}', style: textTheme.titleLarge),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
          children: <Widget>[
            _HymnHeaderCard(hymn: hymn),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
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
            const SizedBox(height: 20),
            ...hymn.verses.map(
              (HymnVerse verse) => Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: _VerseSection(verse: verse, showChords: _showChords),
              ),
            ),
          ],
        ),
      ),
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
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              hymn.category.label.toUpperCase(),
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            Text(hymn.title, style: textTheme.displayMedium),
            const SizedBox(height: 4),
            Text(hymn.authorOrTune, style: textTheme.bodySmall),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _MetaPill(label: 'Hymn #${hymn.number}'),
                _MetaPill(label: 'Key of ${hymn.musicalKey}', highlight: true),
                _MetaPill(label: hymn.timeSignature),
                _MetaPill(label: '${hymn.tempoBpm} BPM'),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (verse.isChorus)
                Container(
                  width: 3,
                  height: 14,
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
          const SizedBox(height: 12),
          ...verse.lines.map(
            (String line) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ChordLyricLine(line: line, showChords: showChords),
            ),
          ),
        ],
      ),
    );
  }
}
