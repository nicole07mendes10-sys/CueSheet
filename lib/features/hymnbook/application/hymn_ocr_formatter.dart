import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/hymn.dart';
import '../domain/hymn_ocr_result.dart';

/// Lightweight layout line representation used to reconstruct visual paragraph
/// breaks from ML Kit `TextLine` bounding boxes.
@immutable
final class OcrLayoutLine {
  /// Creates an immutable [OcrLayoutLine].
  const OcrLayoutLine({
    required this.text,
    required this.boundingBox,
    this.blockIndex = 0,
  });

  /// Recognized line text.
  final String text;

  /// Bounding rectangle in image coordinates.
  final Rect boundingBox;

  /// Optional parent `TextBlock` index (ignored during layout reconstruction).
  final int blockIndex;
}

/// Reconstructs raw OCR text from [rawLines], preserving visual paragraph breaks
/// (`\n\n`) only when consecutive visual rows show both a significantly larger
/// vertical pitch jump and genuine blank vertical space compared to the page's
/// normal line spacing. ML Kit `TextBlock` boundaries are ignored.
String reconstructTextWithLayoutBreaks(List<OcrLayoutLine> rawLines) {
  final List<OcrLayoutLine> nonEmpty = rawLines
      .where((OcrLayoutLine line) => line.text.trim().isNotEmpty)
      .toList(growable: false);
  if (nonEmpty.isEmpty) {
    return '';
  }

  final double medianLineHeight = _median(
    nonEmpty
        .map((OcrLayoutLine line) => math.max(line.boundingBox.height, 8.0))
        .toList(growable: false),
  );

  final List<OcrLayoutLine> sorted = List<OcrLayoutLine>.of(nonEmpty)
    ..sort((OcrLayoutLine a, OcrLayoutLine b) {
      if (_isSameVisualRow(
        a.boundingBox,
        b.boundingBox,
        medianLineHeight: medianLineHeight,
      )) {
        return a.boundingBox.left.compareTo(b.boundingBox.left);
      }
      return a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy);
    });

  // Merge margin-aligned fragments on the same visual row (e.g. `26.`, `(a)` in
  // left margin + lyric text to its right) before computing row gaps.
  final List<OcrLayoutLine> visualRows = <OcrLayoutLine>[];
  for (final OcrLayoutLine line in sorted) {
    if (visualRows.isEmpty) {
      visualRows.add(line);
      continue;
    }
    final OcrLayoutLine prev = visualRows.last;
    if (_isSameVisualRow(
      prev.boundingBox,
      line.boundingBox,
      medianLineHeight: medianLineHeight,
    )) {
      final Rect mergedBox = prev.boundingBox.expandToInclude(line.boundingBox);
      final String mergedText = prev.boundingBox.left <= line.boundingBox.left
          ? '${prev.text.trim()} ${line.text.trim()}'
          : '${line.text.trim()} ${prev.text.trim()}';
      visualRows[visualRows.length - 1] = OcrLayoutLine(
        text: mergedText,
        boundingBox: mergedBox,
      );
    } else {
      visualRows.add(line);
    }
  }

  if (visualRows.length == 1) {
    return visualRows.first.text.trim();
  }

  final double rowMedianHeight = _median(
    visualRows
        .map((OcrLayoutLine row) => math.max(row.boundingBox.height, 8.0))
        .toList(growable: false),
  );

  final List<double> pitches = <double>[];
  final List<double> gaps = <double>[];
  for (int i = 1; i < visualRows.length; i++) {
    final Rect prevBox = visualRows[i - 1].boundingBox;
    final Rect nextBox = visualRows[i].boundingBox;
    final double pitch = nextBox.center.dy - prevBox.center.dy;
    if (pitch > 0) {
      pitches.add(pitch);
    }
    gaps.add(math.max(0.0, nextBox.top - prevBox.bottom));
  }

  // Use the ~40th percentile of consecutive centerY pitches so wider stanza
  // gaps do not inflate the page's baseline line-to-line pitch.
  final double normalPitch = pitches.isEmpty
      ? rowMedianHeight * 1.2
      : _lowerPercentile(pitches, 0.4);
  final double normalGap = _median(gaps);
  final double minVisibleBlankGap = math.max(
    normalGap * 1.5,
    rowMedianHeight * 0.65,
  );

  final StringBuffer buffer = StringBuffer()
    ..write(visualRows.first.text.trim());

  for (int i = 1; i < visualRows.length; i++) {
    final OcrLayoutLine prev = visualRows[i - 1];
    final OcrLayoutLine next = visualRows[i];
    final double rowPitch =
        next.boundingBox.center.dy - prev.boundingBox.center.dy;
    final double rowGap = next.boundingBox.top - prev.boundingBox.bottom;

    final bool isParagraphBreak =
        rowPitch > normalPitch * 1.45 && rowGap > minVisibleBlankGap;

    buffer.write(isParagraphBreak ? '\n\n' : '\n');
    buffer.write(next.text.trim());
  }

  return buffer.toString();
}

bool _isSameVisualRow(Rect a, Rect b, {double? medianLineHeight}) {
  final double minHeight = math.min(
    math.max(a.height, 8.0),
    math.max(b.height, 8.0),
  );
  final double effectiveHeight = medianLineHeight == null
      ? minHeight
      : math.max(minHeight, medianLineHeight);
  final double overlapTop = math.max(a.top, b.top);
  final double overlapBottom = math.min(a.bottom, b.bottom);
  final double overlap = overlapBottom - overlapTop;
  if (overlap >= minHeight * 0.45) {
    return true;
  }
  final double horizontalOverlap =
      math.min(a.right, b.right) - math.max(a.left, b.left);
  final double minWidth = math.min(math.max(a.width, 1.0), math.max(b.width, 1.0));
  final bool sideBySide = horizontalOverlap <= minWidth * 0.35;
  return sideBySide &&
      (a.center.dy - b.center.dy).abs() <= effectiveHeight * 0.65;
}

double _lowerPercentile(List<double> values, double percentile) {
  if (values.isEmpty) {
    return 0;
  }
  final List<double> sorted = List<double>.of(values)..sort();
  if (sorted.length == 1) {
    return sorted.first;
  }
  final int index = ((sorted.length - 1) * percentile).floor().clamp(
    0,
    sorted.length - 1,
  );
  return sorted[index];
}

double _median(List<double> values) {
  if (values.isEmpty) {
    return 0;
  }
  final List<double> sorted = List<double>.of(values)..sort();
  final int mid = sorted.length ~/ 2;
  if (sorted.length.isOdd) {
    return sorted[mid];
  }
  return (sorted[mid - 1] + sorted[mid]) / 2.0;
}

final RegExp _multiWhitespace = RegExp(r'[ \t]+');
final RegExp _strayArtifactLine = RegExp(r'^[\|\•\·\~\`\_\=\*\-\—]+$');
final RegExp _standalonePageNumber = RegExp(r'^\d{1,4}$');
final RegExp _standaloneHeaderNumber = RegExp(r'^#?(\d{1,4})[.\-:–—]?$');
final RegExp _numberedHeaderPattern = RegExp(
  r'^#?(\d{1,4})(?:\s*[.:\-–—]\s*|\s+)(.+)$',
);

// Chorus / Refrain markers (standalone or inline):
// Ch:, Ch., Ch -, Ch <text>, Chorus:, Chorus, (Chorus), (Ch), Ref:, Refrain:, (Refrain)
final RegExp _chorusMarkerPattern = RegExp(
  r'^(?:\(\s*(?:chorus|ch|refrain|ref)\s*\)|(?:chorus|ch|refrain|ref)\s*[:.\-–—]|(?:chorus|ch|refrain|ref)$|ch\s+)(.*)$',
  caseSensitive: false,
);

// Named non-chorus sections (standalone or inline):
// (bridge), Bridge:, Bridge, (pre-chorus), Pre-Chorus:, (coda), Coda:, (ending), Ending:, (intro), Intro:, (outro), Outro:
final RegExp _namedSectionPattern = RegExp(
  r'^(?:\(\s*(bridge|pre[-\s]?chorus|coda|ending|intro|outro|tag)\s*\)|(bridge|pre[-\s]?chorus|coda|ending|intro|outro|tag)\s*[:.\-–—]|(bridge|pre[-\s]?chorus|coda|ending|intro|outro|tag)$)(.*)$',
  caseSensitive: false,
);

// Explicit verse markers (standalone or inline):
// Verse 1:, Verse 1, V1:, V1., 1., 1), (1), (a)-(z), a)-z), a.-h.
final RegExp _verseWordPattern = RegExp(
  r'^(?:verse\s*\d+(?:\s*[:.\-–—]|\s+|$)|verse\s*[:.\-–—]|verse$|v\s*\d+(?:\s*[:.\-–—]|\s+|$))(.*)$',
  caseSensitive: false,
);
final RegExp _numberedVersePattern = RegExp(
  r'^(?:\(\s*\d{1,2}\s*\)|\d{1,2}\s*[.)])(?:\s+(.*)|$)$',
);
final RegExp _parenLetterVersePattern = RegExp(
  r'^\(\s*([a-z])\s*\)(?:\s*[:.\-–—]?\s*(.*)|$)$',
  caseSensitive: false,
);
final RegExp _suffixedLetterVersePattern = RegExp(
  r'^(?:([a-z])\s*\)|([a-h])\s*\.)(?:\s+(.*)|$)$',
  caseSensitive: false,
);

@immutable
final class _MatchedSectionMarker {
  const _MatchedSectionMarker({
    required this.normalizedLabel,
    required this.isVerse,
    required this.isChorus,
    required this.inlineRemainder,
  });

  final String normalizedLabel;
  final bool isVerse;
  final bool isChorus;
  final String inlineRemainder;
}

_MatchedSectionMarker? _matchSectionMarker(String rawLine) {
  final String line = rawLine.trim();
  if (line.isEmpty) {
    return null;
  }

  final RegExpMatch? chorusMatch = _chorusMarkerPattern.firstMatch(line);
  if (chorusMatch != null) {
    return _MatchedSectionMarker(
      normalizedLabel: 'Chorus',
      isVerse: false,
      isChorus: true,
      inlineRemainder: (chorusMatch.group(1) ?? '').trim(),
    );
  }

  final RegExpMatch? namedMatch = _namedSectionPattern.firstMatch(line);
  if (namedMatch != null) {
    final String rawKind =
        (namedMatch.group(1) ??
                namedMatch.group(2) ??
                namedMatch.group(3) ??
                '')
            .trim();
    return _MatchedSectionMarker(
      normalizedLabel: _formatSectionName(rawKind),
      isVerse: false,
      isChorus: false,
      inlineRemainder: (namedMatch.group(4) ?? '').trim(),
    );
  }

  final RegExpMatch? verseWordMatch = _verseWordPattern.firstMatch(line);
  if (verseWordMatch != null) {
    return _MatchedSectionMarker(
      normalizedLabel: 'Verse',
      isVerse: true,
      isChorus: false,
      inlineRemainder: (verseWordMatch.group(1) ?? '').trim(),
    );
  }

  final RegExpMatch? numberedMatch = _numberedVersePattern.firstMatch(line);
  if (numberedMatch != null) {
    return _MatchedSectionMarker(
      normalizedLabel: 'Verse',
      isVerse: true,
      isChorus: false,
      inlineRemainder: (numberedMatch.group(1) ?? '').trim(),
    );
  }

  final RegExpMatch? parenLetterMatch = _parenLetterVersePattern.firstMatch(
    line,
  );
  if (parenLetterMatch != null) {
    return _MatchedSectionMarker(
      normalizedLabel: 'Verse',
      isVerse: true,
      isChorus: false,
      inlineRemainder: (parenLetterMatch.group(2) ?? '').trim(),
    );
  }

  final RegExpMatch? letterMatch = _suffixedLetterVersePattern.firstMatch(line);
  if (letterMatch != null) {
    return _MatchedSectionMarker(
      normalizedLabel: 'Verse',
      isVerse: true,
      isChorus: false,
      inlineRemainder: (letterMatch.group(3) ?? '').trim(),
    );
  }

  return null;
}

String _formatSectionName(String raw) {
  final String lower = raw.toLowerCase().replaceAll(RegExp(r'\s+'), '-');
  if (lower == 'prechorus' || lower == 'pre-chorus') {
    return 'Pre-Chorus';
  }
  if (lower.isEmpty) {
    return 'Section';
  }
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}

/// Cleans raw OCR output into verse blocks compatible with `parseHymnVerses`
/// and automatically extracts hymn number, page number, title, and subtitle.
HymnOcrResult formatRecognizedHymnText(String rawText) {
  final List<String> workingLines = cleanOcrRawLines(
    rawText,
    stripPageNumbers: false,
  );
  if (workingLines.isEmpty) {
    return HymnOcrResult.error(
      status: HymnOcrStatus.emptyText,
      rawText: rawText,
      errorMessage: 'No readable lyrics were detected in that image.',
    );
  }

  // 1. Extract trailing standalone footer page number (e.g. `304`), keeping it
  // out of the lyric verses so it never becomes a trailing `Verse N` card.
  final ({String pageNumber, List<String> lines}) footerStripped =
      extractTrailingFooterPageNumber(workingLines);
  final String suggestedPageNumber = footerStripped.pageNumber;
  final List<String> linesWithoutFooter = footerStripped.lines;

  if (linesWithoutFooter.every(
    (String line) => line.isEmpty || _standalonePageNumber.hasMatch(line),
  )) {
    return HymnOcrResult.error(
      status: HymnOcrStatus.emptyText,
      rawText: rawText,
      errorMessage: 'No readable lyrics were detected in that image.',
    );
  }

  // 2. Extract top hymn number, title, and any subtitle/tune lines appearing
  // between the numbered title and the first explicit section marker.
  final ExtractedHeaderMetadata header = extractTopHeaderMetadata(
    linesWithoutFooter,
  );
  final List<String> bodyLines = removeMidBodyPageNumbers(
    header.remainingLines,
  );
  if (bodyLines.isEmpty) {
    return HymnOcrResult.error(
      status: HymnOcrStatus.emptyText,
      rawText: rawText,
      errorMessage: 'No readable lyrics were detected in that image.',
    );
  }

  final List<HymnVerse> sections = buildHymnSectionsFromLines(bodyLines);
  if (sections.isEmpty) {
    return HymnOcrResult.error(
      status: HymnOcrStatus.emptyText,
      rawText: rawText,
      errorMessage: 'No readable lyrics were detected in that image.',
    );
  }

  final String formattedVersesText = formatHymnSectionsText(sections);

  return HymnOcrResult.success(
    rawText: rawText,
    formattedVersesText: formattedVersesText,
    suggestedNumber: header.suggestedNumber,
    suggestedPageNumber: suggestedPageNumber,
    suggestedTitle: header.suggestedTitle,
    suggestedAuthorOrTune: header.suggestedAuthorOrTune,
  );
}

/// Formats [sections] into canonical `Label:\nlines` blocks separated by `\n\n`.
String formatHymnSectionsText(List<HymnVerse> sections) {
  return sections
      .map(
        (HymnVerse section) => '${section.label}:\n${section.lines.join('\n')}',
      )
      .join('\n\n')
      .trim();
}

/// Parses multi-line editor or OCR [input] into immutable [HymnVerse] cards,
/// handling both `Verse 1:`/`Chorus:`/`Bridge:` headings and shorthand markers
/// (`Ch:`, `(a)`, `(b)`, `(bridge)`, or unlabeled blank-line paragraphs).
List<HymnVerse> parseHymnSections(
  String input, {
  int startingVerseNumber = 1,
}) {
  final List<String> cleanedLines = cleanOcrRawLines(
    input,
    stripPageNumbers: false,
  );
  if (cleanedLines.isEmpty) {
    return const <HymnVerse>[];
  }
  return buildHymnSectionsFromLines(
    cleanedLines,
    startingVerseNumber: startingVerseNumber,
  );
}

/// Builds immutable [HymnVerse] cards from already-cleaned [lines], numbering
/// verses sequentially from [startingVerseNumber].
List<HymnVerse> buildHymnSectionsFromLines(
  List<String> lines, {
  int startingVerseNumber = 1,
}) {
  if (lines.isEmpty) {
    return const <HymnVerse>[];
  }
  final List<List<String>> rawBlocks = _splitIntoBlocks(lines);
  return _buildSectionsFromBlocks(
    rawBlocks,
    startingVerseNumber: startingVerseNumber,
  );
}

/// Normalizes whitespace and removes stray OCR punctuation artifacts while
/// optionally stripping standalone page numbers.
List<String> cleanOcrRawLines(String rawText, {bool stripPageNumbers = true}) {
  final String normalizedNewlines = rawText
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');

  final List<String> rawLines = normalizedNewlines.split('\n');
  final List<String> cleanedLines = <String>[];

  for (final String rawLine in rawLines) {
    final String line = rawLine.replaceAll(_multiWhitespace, ' ').trim();
    if (line.isEmpty) {
      if (cleanedLines.isNotEmpty && cleanedLines.last.isNotEmpty) {
        cleanedLines.add('');
      }
      continue;
    }
    if (_strayArtifactLine.hasMatch(line)) {
      continue;
    }
    if (stripPageNumbers && _standalonePageNumber.hasMatch(line)) {
      continue;
    }
    cleanedLines.add(line);
  }

  while (cleanedLines.isNotEmpty && cleanedLines.last.isEmpty) {
    cleanedLines.removeLast();
  }
  return cleanedLines;
}

/// Extracts a trailing standalone numeric footer (`^\d{1,4}$`, e.g. `304`)
/// from [lines] when present alongside content above it, returning the footer
/// string (`''` when none) and the remaining lines.
({String pageNumber, List<String> lines}) extractTrailingFooterPageNumber(
  List<String> lines,
) {
  final List<String> working = List<String>.of(lines);
  while (working.isNotEmpty && working.last.isEmpty) {
    working.removeLast();
  }
  final int lastNonEmptyIndex = working.lastIndexWhere(
    (String line) => line.isNotEmpty,
  );
  if (lastNonEmptyIndex > 0 &&
      _standalonePageNumber.hasMatch(working[lastNonEmptyIndex])) {
    final String footer = working[lastNonEmptyIndex];
    working.removeRange(lastNonEmptyIndex, working.length);
    while (working.isNotEmpty && working.last.isEmpty) {
      working.removeLast();
    }
    return (pageNumber: footer, lines: working);
  }
  return (pageNumber: '', lines: working);
}

/// Removes standalone `^\d{1,4}$` numbers inside the lyric body.
List<String> removeMidBodyPageNumbers(List<String> lines) =>
    _removeMidBodyPageNumbers(lines);

/// Returns `true` when [line] begins with an explicit section marker
/// (`Ch:`, `(a)`, `(b)`, `(bridge)`, `Verse 1:`, optionally `1.`, etc.).
bool hasOcrSectionMarker(String line, {bool allowNumbered = true}) =>
    _isExplicitSectionMarker(line, allowNumbered: allowNumbered);

/// Returns `true` when [line] is a standalone `^\d{1,4}$` token.
bool isStandalonePageNumberLine(String line) =>
    _standalonePageNumber.hasMatch(line.trim());

/// Matches a standalone top header number (`26.` or `26`) returning digits, or `null`.
String? matchStandaloneHeaderNumber(String line) =>
    _standaloneHeaderNumber.firstMatch(line.trim())?.group(1);

/// Matches a combined numbered title line (`26. SO THIS IS CHRISTMAS`), or `null`.
({String number, String title})? matchCombinedNumberedHeader(String line) {
  final RegExpMatch? match = _numberedHeaderPattern.firstMatch(line.trim());
  if (match == null) {
    return null;
  }
  return (number: match.group(1)!, title: match.group(2)!.trim());
}

/// Returns `true` if [line] looks like a valid hymn title string.
bool looksLikeOcrTitleText(String line) => _looksLikeTitleText(line);

/// Returns `true` if [text] contains >= 2 letters and all letters are uppercase.
bool isAllCapsOcrText(String text) => _isAllCapsText(text);

/// Converts ALL-CAPS titles to Title Case while preserving normal mixed-case titles.
String formatOcrTitleCasing(String rawTitle) => _formatTitleCasing(rawTitle);

/// Matches numbered verse marker lines (`1.`, `1)`, `(1)`).
bool isNumberedVerseMarkerLine(String line) =>
    _numberedVersePattern.hasMatch(line.trim());

/// Metadata and remaining body extracted from the top of a hymn page.
@immutable
final class ExtractedHeaderMetadata {
  /// Creates an immutable [ExtractedHeaderMetadata].
  const ExtractedHeaderMetadata({
    required this.suggestedNumber,
    required this.suggestedTitle,
    required this.suggestedAuthorOrTune,
    required this.remainingLines,
  });

  /// Extracted hymn number, or `''`.
  final String suggestedNumber;

  /// Extracted title (Title Cased if ALL-CAPS), or `''`.
  final String suggestedTitle;

  /// Extracted subtitle/author/tune before the first marker, or `''`.
  final String suggestedAuthorOrTune;

  /// Body lines following the extracted header metadata.
  final List<String> remainingLines;
}

/// Extracts top header metadata (`suggestedNumber`, `suggestedTitle`,
/// `suggestedAuthorOrTune`) starting at index `0` of [lines].
ExtractedHeaderMetadata extractTopHeaderMetadata(List<String> lines) =>
    _extractTopHeaderMetadata(lines);

List<List<String>> _splitIntoBlocks(List<String> lines) {
  final List<List<String>> blocks = <List<String>>[];
  List<String> current = <String>[];

  for (final String line in lines) {
    if (line.isEmpty) {
      if (current.isNotEmpty) {
        blocks.add(current);
        current = <String>[];
      }
      continue;
    }

    // Also start a new section when an explicit marker begins a line mid-block
    // (common when OCR places `(a)`, `Ch:`, `(b)` without extra blank lines).
    if (current.isNotEmpty && _matchSectionMarker(line) != null) {
      final bool prevWasStandaloneMarkerOnly =
          current.length == 1 &&
          _matchSectionMarker(current.first)?.inlineRemainder.isEmpty == true;
      if (!prevWasStandaloneMarkerOnly) {
        blocks.add(current);
        current = <String>[];
      }
    }
    current.add(line);
  }
  if (current.isNotEmpty) {
    blocks.add(current);
  }

  // Merge a standalone label-only block (e.g. `Ch:` followed by a blank line)
  // into the immediately following lyric block.
  final List<List<String>> merged = <List<String>>[];
  int index = 0;
  while (index < blocks.length) {
    final List<String> block = blocks[index];
    if (block.length == 1 && index + 1 < blocks.length) {
      final _MatchedSectionMarker? marker = _matchSectionMarker(block.first);
      if (marker != null && marker.inlineRemainder.isEmpty) {
        merged.add(<String>[block.first, ...blocks[index + 1]]);
        index += 2;
        continue;
      }
    }
    merged.add(block);
    index++;
  }
  return merged;
}

List<HymnVerse> _buildSectionsFromBlocks(
  List<List<String>> blocks, {
  int startingVerseNumber = 1,
}) {
  final List<HymnVerse> sections = <HymnVerse>[];
  int autoVerseNumber = startingVerseNumber;

  for (final List<String> block in blocks) {
    if (block.isEmpty) {
      continue;
    }

    final _MatchedSectionMarker? marker = _matchSectionMarker(block.first);
    if (marker != null) {
      final List<String> lyricLines = <String>[
        if (marker.inlineRemainder.isNotEmpty) marker.inlineRemainder,
        ...block.sublist(1),
      ];
      if (lyricLines.isEmpty) {
        continue;
      }

      if (marker.isVerse) {
        sections.add(
          HymnVerse(
            label: 'Verse $autoVerseNumber',
            lines: lyricLines,
            isChorus: false,
          ),
        );
        autoVerseNumber++;
      } else {
        sections.add(
          HymnVerse(
            label: marker.normalizedLabel,
            lines: lyricLines,
            isChorus: marker.isChorus,
          ),
        );
      }
      continue;
    }

    sections.add(
      HymnVerse(
        label: 'Verse $autoVerseNumber',
        lines: block,
        isChorus: false,
      ),
    );
    autoVerseNumber++;
  }

  return sections;
}

List<String> _removeMidBodyPageNumbers(List<String> lines) {
  final List<String> filtered = <String>[];
  for (final String line in lines) {
    if (line.isEmpty) {
      if (filtered.isNotEmpty && filtered.last.isNotEmpty) {
        filtered.add('');
      }
      continue;
    }
    if (_standalonePageNumber.hasMatch(line)) {
      continue;
    }
    filtered.add(line);
  }
  while (filtered.isNotEmpty && filtered.last.isEmpty) {
    filtered.removeLast();
  }
  return filtered;
}

ExtractedHeaderMetadata _extractTopHeaderMetadata(List<String> lines) {
  final List<String> remaining = List<String>.of(lines);
  while (remaining.isNotEmpty && remaining.first.isEmpty) {
    remaining.removeAt(0);
  }
  if (remaining.isEmpty) {
    return ExtractedHeaderMetadata(
      suggestedNumber: '',
      suggestedTitle: '',
      suggestedAuthorOrTune: '',
      remainingLines: remaining,
    );
  }

  String suggestedNumber = '';
  String suggestedTitle = '';
  String suggestedAuthorOrTune = '';

  final String firstLine = remaining.first;
  final bool hasNonNumericSectionMarkerLater = remaining
      .skip(1)
      .any((String line) => _isExplicitSectionMarker(line, allowNumbered: true));

  // Case A: Split header where line 1 is standalone `26.` or `26` and line 2 is title.
  final RegExpMatch? standaloneNumMatch = _standaloneHeaderNumber.firstMatch(
    firstLine,
  );
  if (standaloneNumMatch != null) {
    final int? parsedNum = int.tryParse(standaloneNumMatch.group(1)!);
    int nextIdx = 1;
    while (nextIdx < remaining.length && remaining[nextIdx].isEmpty) {
      nextIdx++;
    }
    if (nextIdx < remaining.length) {
      final String candidateTitle = remaining[nextIdx];
      final bool nextIsMarker = _matchSectionMarker(candidateTitle) != null;
      final bool looksLikeHeaderNumber =
          parsedNum != null &&
          (parsedNum > 1 ||
              hasNonNumericSectionMarkerLater ||
              _isAllCapsText(candidateTitle));
      if (!nextIsMarker &&
          looksLikeHeaderNumber &&
          _looksLikeTitleText(candidateTitle)) {
        suggestedNumber = standaloneNumMatch.group(1)!;
        suggestedTitle = _formatTitleCasing(candidateTitle);
        remaining.removeRange(0, nextIdx + 1);
      }
    }
  }

  // Case B: Combined header line such as `26. SO THIS IS CHRISTMAS` or `104. Be Thou My Vision`.
  if (suggestedTitle.isEmpty) {
    final RegExpMatch? numberedTitleMatch = _numberedHeaderPattern.firstMatch(
      firstLine,
    );
    if (numberedTitleMatch != null) {
      final String numStr = numberedTitleMatch.group(1)!;
      final int? parsedNum = int.tryParse(numStr);
      final String candidateTitle = numberedTitleMatch.group(2)!.trim();
      final bool hasBlankAfterLine0 =
          remaining.length >= 2 && remaining[1].isEmpty;
      final bool hasExplicitNonNumberMarker = remaining
          .skip(1)
          .any(
            (String line) =>
                _isExplicitSectionMarker(line, allowNumbered: false),
          );
      final bool hasNumberedVerseAfter = remaining
          .skip(1)
          .any((String line) => _numberedVersePattern.hasMatch(line));

      final bool qualifiesAsHeader =
          _looksLikeTitleText(candidateTitle) &&
          ((parsedNum != null && parsedNum > 1) ||
              _isAllCapsText(candidateTitle) ||
              hasBlankAfterLine0 ||
              hasExplicitNonNumberMarker ||
              hasNumberedVerseAfter);

      if (qualifiesAsHeader && remaining.length >= 2) {
        suggestedNumber = numStr;
        suggestedTitle = _formatTitleCasing(candidateTitle);
        remaining.removeAt(0);
      }
    }
  }

  // Case C: Unnumbered standalone title block (single short line followed by a blank line).
  if (suggestedTitle.isEmpty && remaining.length >= 3) {
    if (remaining[1].isEmpty &&
        _matchSectionMarker(firstLine) == null &&
        _looksLikeTitleText(firstLine)) {
      suggestedTitle = _formatTitleCasing(firstLine);
      remaining.removeAt(0);
    }
  }

  while (remaining.isNotEmpty && remaining.first.isEmpty) {
    remaining.removeAt(0);
  }

  // Case D: Unlabeled subtitle / author / tune line(s) sitting between the
  // extracted header and the first explicit section marker (`(a)`, `Ch:`, `1.`, `Verse 1:`).
  if (suggestedTitle.isNotEmpty || suggestedNumber.isNotEmpty) {
    final int firstExplicitMarkerIdx = remaining.indexWhere(
      (String line) => _isExplicitSectionMarker(line, allowNumbered: true),
    );
    if (firstExplicitMarkerIdx > 0) {
      final List<String> subtitleLines = remaining
          .sublist(0, firstExplicitMarkerIdx)
          .where((String line) => line.isNotEmpty)
          .toList(growable: false);
      if (subtitleLines.isNotEmpty && subtitleLines.length <= 3) {
        suggestedAuthorOrTune = subtitleLines.join(' · ');
        remaining.removeRange(0, firstExplicitMarkerIdx);
      }
    }
  }

  while (remaining.isNotEmpty && remaining.first.isEmpty) {
    remaining.removeAt(0);
  }

  return ExtractedHeaderMetadata(
    suggestedNumber: suggestedNumber,
    suggestedTitle: suggestedTitle,
    suggestedAuthorOrTune: suggestedAuthorOrTune,
    remainingLines: remaining,
  );
}

bool _isExplicitSectionMarker(String line, {required bool allowNumbered}) {
  if (line.trim().isEmpty) {
    return false;
  }
  final _MatchedSectionMarker? marker = _matchSectionMarker(line);
  if (marker == null) {
    return false;
  }
  if (!allowNumbered && _numberedVersePattern.hasMatch(line.trim())) {
    return false;
  }
  return true;
}

bool _looksLikeTitleText(String line) {
  final String trimmed = line.trim();
  if (trimmed.length < 3 || trimmed.length > 64) {
    return false;
  }
  if (!RegExp(r'[A-Za-z]').hasMatch(trimmed)) {
    return false;
  }
  if (trimmed.endsWith(',') || trimmed.endsWith(';')) {
    return false;
  }
  return true;
}

bool _isAllCapsText(String text) {
  final String letters = text.replaceAll(RegExp(r'[^A-Za-z]'), '');
  if (letters.length < 2) {
    return false;
  }
  return letters == letters.toUpperCase() && letters != letters.toLowerCase();
}

String _formatTitleCasing(String rawTitle) {
  final String trimmed = rawTitle.trim();
  if (!_isAllCapsText(trimmed)) {
    return trimmed;
  }
  return trimmed
      .split(RegExp(r'\s+'))
      .map((String word) {
        if (word.isEmpty) {
          return word;
        }
        final int firstLetter = word.indexOf(RegExp(r'[A-Za-z]'));
        if (firstLetter == -1) {
          return word;
        }
        final String prefix = word.substring(0, firstLetter);
        final String upperChar = word[firstLetter].toUpperCase();
        final String rest = word.substring(firstLetter + 1).toLowerCase();
        return '$prefix$upperChar$rest';
      })
      .join(' ');
}
