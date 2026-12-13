import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/hymn.dart';

/// A single chord-above-syllable pair within a word.
@immutable
final class ChordPiece {
  /// Creates an immutable [ChordPiece].
  const ChordPiece({required this.chord, required this.text});

  /// Chord symbol above [text], or empty when no chord starts here.
  final String chord;

  /// Lyric syllable or word fragment rendered below [chord].
  final String text;
}

/// A whitespace-delimited word composed of one or more [ChordPiece]s so
/// mid-word chord changes never break across lines.
@immutable
final class ChordWord {
  /// Creates an immutable [ChordWord].
  const ChordWord(this.pieces);

  /// Ordered chord/syllable pieces forming one unbreakable word.
  final List<ChordPiece> pieces;
}

final RegExp _chordMarkerPattern = RegExp(r'\[([^\]]+)\]');

/// Parses a lyric [line] containing `[Chord]` annotations into unbreakable
/// [ChordWord]s for aligned chord-over-lyric rendering.
List<ChordWord> parseChordLyricWords(String line) {
  final List<_RawChunk> chunks = <_RawChunk>[];
  int scanPos = 0;
  String activeChord = '';

  for (final RegExpMatch match in _chordMarkerPattern.allMatches(line)) {
    if (match.start > scanPos || activeChord.isNotEmpty) {
      chunks.add(_RawChunk(activeChord, line.substring(scanPos, match.start)));
    }
    activeChord = match.group(1)?.trim() ?? '';
    scanPos = match.end;
  }
  if (scanPos < line.length || activeChord.isNotEmpty) {
    chunks.add(_RawChunk(activeChord, line.substring(scanPos)));
  }

  final List<ChordWord> words = <ChordWord>[];
  List<ChordPiece> currentWord = <ChordPiece>[];

  void flushWord() {
    if (currentWord.isNotEmpty) {
      words.add(ChordWord(List<ChordPiece>.unmodifiable(currentWord)));
      currentWord = <ChordPiece>[];
    }
  }

  for (final _RawChunk chunk in chunks) {
    String pendingChord = chunk.chord;
    final String text = chunk.text;

    if (text.isEmpty && pendingChord.isNotEmpty) {
      currentWord.add(ChordPiece(chord: pendingChord, text: ' '));
      continue;
    }

    int index = 0;
    while (index < text.length) {
      if (text[index] == ' ') {
        int spaceEnd = index;
        while (spaceEnd < text.length && text[spaceEnd] == ' ') {
          spaceEnd++;
        }
        final String spaces = text.substring(index, spaceEnd);
        if (currentWord.isNotEmpty) {
          final ChordPiece last = currentWord.removeLast();
          currentWord.add(
            ChordPiece(chord: last.chord, text: '${last.text}$spaces'),
          );
        } else {
          currentWord.add(ChordPiece(chord: pendingChord, text: spaces));
          pendingChord = '';
        }
        flushWord();
        index = spaceEnd;
      } else {
        int tokenEnd = index;
        while (tokenEnd < text.length && text[tokenEnd] != ' ') {
          tokenEnd++;
        }
        final String token = text.substring(index, tokenEnd);
        currentWord.add(ChordPiece(chord: pendingChord, text: token));
        pendingChord = '';
        index = tokenEnd;
      }
    }
  }

  flushWord();
  return words;
}

@immutable
final class _RawChunk {
  const _RawChunk(this.chord, this.text);

  final String chord;
  final String text;
}

/// Renders one hymn lyric [line] with optional inline chord alignment above
/// the corresponding words or syllables.
class ChordLyricLine extends StatelessWidget {
  /// Creates a [ChordLyricLine].
  const ChordLyricLine({
    super.key,
    required this.line,
    required this.showChords,
    this.fontScale = 1.0,
  });

  /// Raw lyric line possibly containing `[Chord]` annotations.
  final String line;

  /// When `true`, renders chord labels aligned above the lyric line.
  final bool showChords;

  /// Scale factor applied proportionally to both lyric text and chord labels.
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextStyle baseLyricStyle =
        theme.textTheme.bodyLarge?.copyWith(height: 1.55) ??
        const TextStyle(fontSize: 16, height: 1.55);
    final double baseLyricSize = baseLyricStyle.fontSize ?? 15;
    final TextStyle lyricStyle = baseLyricStyle.copyWith(
      fontSize: baseLyricSize * fontScale,
    );

    if (!showChords) {
      return Text(stripInlineChords(line), style: lyricStyle);
    }

    final List<ChordWord> words = parseChordLyricWords(line);
    final bool hasAnyChords = words.any(
      (ChordWord word) =>
          word.pieces.any((ChordPiece piece) => piece.chord.isNotEmpty),
    );

    if (!hasAnyChords) {
      return Text(line, style: lyricStyle);
    }

    final TextStyle baseChordStyle = AppTypography.chordStyle(
      colorScheme.primary,
    );
    final double baseChordSize = baseChordStyle.fontSize ?? 12;
    final TextStyle chordStyle = baseChordStyle.copyWith(
      fontSize: baseChordSize * fontScale,
    );

    return Wrap(
      runSpacing: 6 * fontScale,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: words
          .map(
            (ChordWord word) => Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: word.pieces
                  .map(
                    (ChordPiece piece) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          piece.chord.isEmpty ? ' ' : piece.chord,
                          style: chordStyle,
                        ),
                        const SizedBox(height: 1),
                        Text(piece.text, style: lyricStyle),
                      ],
                    ),
                  )
                  .toList(growable: false),
            ),
          )
          .toList(growable: false),
    );
  }
}
