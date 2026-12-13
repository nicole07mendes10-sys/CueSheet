import '../domain/hymn_ocr_result.dart';

final RegExp _multiWhitespace = RegExp(r'[ \t]+');
final RegExp _strayArtifactLine = RegExp(r'^[\|\•\·\~\`\_\=\*\-\—]+$');
final RegExp _standalonePageNumber = RegExp(r'^\d{1,3}$');
final RegExp _leadingNumberedStanza = RegExp(r'^(\d{1,2})[.)]\s+(.+)$');
final RegExp _titleNumberPrefix = RegExp(r'^\d{1,4}[.\-:\s]+(.+)$');
final RegExp _sectionHeadingLine = RegExp(
  r'^(verse\s*\d*|chorus|refrain|bridge|intro|outro)\s*:?$',
  caseSensitive: false,
);

/// Cleans raw OCR output into verse blocks compatible with `parseHymnVerses`
/// and optionally extracts a clean title suggestion.
HymnOcrResult formatRecognizedHymnText(String rawText) {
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
    if (_strayArtifactLine.hasMatch(line) ||
        _standalonePageNumber.hasMatch(line)) {
      continue;
    }
    cleanedLines.add(line);
  }

  while (cleanedLines.isNotEmpty && cleanedLines.last.isEmpty) {
    cleanedLines.removeLast();
  }

  if (cleanedLines.isEmpty) {
    return HymnOcrResult.error(
      status: HymnOcrStatus.emptyText,
      rawText: rawText,
      errorMessage: 'No readable lyrics were detected in that image.',
    );
  }

  final List<List<String>> blocks = _splitIntoBlocks(cleanedLines);
  String? suggestedTitle;

  if (blocks.length >= 2 && _looksLikeStandaloneTitle(blocks.first)) {
    final List<String> titleBlock = blocks.removeAt(0);
    suggestedTitle = _cleanTitleCandidate(titleBlock.first);
  }

  final List<String> formattedBlocks = <String>[];
  int autoVerseNumber = 1;

  for (final List<String> block in blocks) {
    if (block.isEmpty) {
      continue;
    }
    final List<String> formattedLines = List<String>.of(block);
    final String first = formattedLines.first;

    if (_sectionHeadingLine.hasMatch(first)) {
      final String normalizedHeading = first.endsWith(':')
          ? first
          : '$first:';
      formattedLines[0] = _capitalizeHeading(normalizedHeading);
      if (formattedLines.length > 1) {
        formattedBlocks.add(formattedLines.join('\n'));
      }
      continue;
    }

    final RegExpMatch? numberedMatch = _leadingNumberedStanza.firstMatch(first);
    if (numberedMatch != null) {
      final String stanzaNum = numberedMatch.group(1)!;
      final String rest = numberedMatch.group(2)!.trim();
      formattedLines[0] = rest;
      formattedBlocks.add('Verse $stanzaNum:\n${formattedLines.join('\n')}');
      autoVerseNumber = (int.tryParse(stanzaNum) ?? autoVerseNumber) + 1;
      continue;
    }

    formattedBlocks.add(
      'Verse $autoVerseNumber:\n${formattedLines.join('\n')}',
    );
    autoVerseNumber++;
  }

  final String formattedVersesText = formattedBlocks.join('\n\n').trim();
  if (formattedVersesText.isEmpty) {
    return HymnOcrResult.error(
      status: HymnOcrStatus.emptyText,
      rawText: rawText,
      errorMessage: 'No readable lyrics were detected in that image.',
    );
  }

  return HymnOcrResult.success(
    rawText: rawText,
    formattedVersesText: formattedVersesText,
    suggestedTitle: suggestedTitle,
  );
}

List<List<String>> _splitIntoBlocks(List<String> lines) {
  final List<List<String>> blocks = <List<String>>[];
  List<String> current = <String>[];

  for (final String line in lines) {
    if (line.isEmpty) {
      if (current.isNotEmpty) {
        blocks.add(current);
        current = <String>[];
      }
    } else {
      current.add(line);
    }
  }
  if (current.isNotEmpty) {
    blocks.add(current);
  }
  return blocks;
}

bool _looksLikeStandaloneTitle(List<String> block) {
  if (block.length != 1) {
    return false;
  }
  final String line = block.first;
  if (line.length < 3 || line.length > 48) {
    return false;
  }
  if (_sectionHeadingLine.hasMatch(line) ||
      _leadingNumberedStanza.hasMatch(line)) {
    return false;
  }
  if (line.endsWith(',') || line.endsWith(';')) {
    return false;
  }
  return true;
}

String _cleanTitleCandidate(String line) {
  final RegExpMatch? match = _titleNumberPrefix.firstMatch(line);
  if (match != null) {
    final String candidate = match.group(1)!.trim();
    if (candidate.length >= 3) {
      return candidate;
    }
  }
  return line.trim();
}

String _capitalizeHeading(String heading) {
  if (heading.isEmpty) {
    return heading;
  }
  return '${heading[0].toUpperCase()}${heading.substring(1)}';
}
