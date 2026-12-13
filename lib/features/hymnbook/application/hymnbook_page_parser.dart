import 'package:material_ui/material_ui.dart';

import '../domain/hymn.dart';
import 'hymn_ocr_formatter.dart';

/// Raw OCR or extracted PDF text for a single hymnbook page.
@immutable
final class RawHymnbookPage {
  /// Creates an immutable [RawHymnbookPage].
  const RawHymnbookPage({required this.rawText, this.explicitPageNumber});

  /// Full extracted text of this page in reading order.
  final String rawText;

  /// Optional external page number (used when no bottom footer number is found).
  final String? explicitPageNumber;
}

/// Draft hymn produced by parsing one or more pages of a hymnbook.
@immutable
final class ParsedHymnDraft {
  /// Creates an immutable [ParsedHymnDraft].
  const ParsedHymnDraft({
    required this.number,
    required this.pageNumber,
    required this.title,
    required this.authorOrTune,
    required this.formattedLyrics,
  });

  /// Extracted hymn number from the title page (e.g. `26`), or `''`.
  final String number;

  /// Starting page number where this hymn's title first appeared (e.g. `304`).
  final String pageNumber;

  /// Extracted hymn title (Title Cased if source was all-caps).
  final String title;

  /// Extracted subtitle, alternate title, or author/tune line, or `''`.
  final String authorOrTune;

  /// Formatted lyrics organized into `Verse 1:` / `Chorus:` / `Verse 2:` blocks.
  final String formattedLyrics;
}

/// Parses an ordered sequence of [pages] from a hymnbook PDF or multi-page
/// photo scan into discrete [ParsedHymnDraft]s, keeping hymns that span
/// multiple pages unified under their starting hymn number and page number.
List<ParsedHymnDraft> parseMultiPageHymnbook(List<RawHymnbookPage> pages) {
  final List<ParsedHymnDraft> drafts = <ParsedHymnDraft>[];
  _ActiveHymnDraft? active;

  void finalizeActive() {
    final _ActiveHymnDraft? current = active;
    if (current == null) {
      return;
    }
    final List<String> cleanedBody = removeMidBodyPageNumbers(
      current.rawBodyLines,
    );
    if (cleanedBody.isEmpty) {
      active = null;
      return;
    }
    final List<HymnVerse> sections = buildHymnSectionsFromLines(cleanedBody);
    if (sections.isEmpty) {
      active = null;
      return;
    }
    drafts.add(
      ParsedHymnDraft(
        number: current.number,
        pageNumber: current.pageNumber,
        title: current.title,
        authorOrTune: current.authorOrTune,
        formattedLyrics: formatHymnSectionsText(sections),
      ),
    );
    active = null;
  }

  for (final RawHymnbookPage page in pages) {
    final List<String> rawLines = cleanOcrRawLines(
      page.rawText,
      stripPageNumbers: false,
    );
    if (rawLines.isEmpty) {
      continue;
    }

    // 1. Strip bottom footer page number, falling back to explicitPageNumber.
    final ({String pageNumber, List<String> lines}) stripped =
        extractTrailingFooterPageNumber(rawLines);
    final String pageNumber = stripped.pageNumber.isNotEmpty
        ? stripped.pageNumber
        : (page.explicitPageNumber?.trim() ?? '');
    final List<String> lines = stripped.lines;
    if (lines.isEmpty || lines.every(isStandalonePageNumberLine)) {
      continue;
    }

    bool atPageStart = true;
    bool mergingSplitLeadingParagraph = false;
    int index = 0;

    while (index < lines.length) {
      final String line = lines[index];
      if (line.isEmpty) {
        if (active != null &&
            active!.rawBodyLines.isNotEmpty &&
            active!.rawBodyLines.last.isNotEmpty) {
          active!.rawBodyLines.add('');
        }
        mergingSplitLeadingParagraph = false;
        index++;
        continue;
      }

      final _DetectedPageHeader? header = _tryDetectHymnHeaderAt(
        lines,
        index,
        activeHymn: active,
      );
      if (header != null) {
        finalizeActive();
        active = _ActiveHymnDraft(
          number: header.number,
          pageNumber: pageNumber,
          title: header.title,
          authorOrTune: header.authorOrTune,
        );
        index = header.nextIndex;
        atPageStart = false;
        mergingSplitLeadingParagraph = false;
        continue;
      }

      if (isStandalonePageNumberLine(line)) {
        index++;
        continue;
      }

      // Continuation content before any header (or orphan top lines).
      active ??= _ActiveHymnDraft(
        number: '',
        pageNumber: pageNumber,
        title: '',
        authorOrTune: '',
      );

      if (atPageStart) {
        atPageStart = false;
        final bool startsWithMarker = hasOcrSectionMarker(line);
        if (!startsWithMarker && active!.rawBodyLines.isNotEmpty) {
          // Unlabeled leading lines on a continuation page belong to the last
          // open verse from the previous page: remove any trailing blank line so
          // they merge cleanly into that verse instead of creating Verse 1.
          while (active!.rawBodyLines.isNotEmpty &&
              active!.rawBodyLines.last.isEmpty) {
            active!.rawBodyLines.removeLast();
          }
          mergingSplitLeadingParagraph = true;
        } else if (startsWithMarker &&
            active!.rawBodyLines.isNotEmpty &&
            active!.rawBodyLines.last.isNotEmpty) {
          active!.rawBodyLines.add('');
        }
      } else if (mergingSplitLeadingParagraph && hasOcrSectionMarker(line)) {
        mergingSplitLeadingParagraph = false;
        if (active!.rawBodyLines.isNotEmpty &&
            active!.rawBodyLines.last.isNotEmpty) {
          active!.rawBodyLines.add('');
        }
      }

      active!.rawBodyLines.add(line);
      index++;
    }
  }

  finalizeActive();
  return List<ParsedHymnDraft>.unmodifiable(drafts);
}

/// Appends [nextPageRawText] onto [existingLyrics] while stripping any trailing
/// page footer from the continuation page, merging leading unlabeled split
/// lines into the final existing section, and continuing sequential `Verse N`
/// numbering cleanly across explicit markers like `(c)` or `(d)`.
String appendContinuationPageLyrics({
  required String existingLyrics,
  required String nextPageRawText,
}) {
  final List<HymnVerse> existingSections = parseHymnSections(existingLyrics);
  final List<String> cleanedNext = cleanOcrRawLines(
    nextPageRawText,
    stripPageNumbers: false,
  );
  if (cleanedNext.isEmpty) {
    return existingLyrics.trim();
  }

  final ({String pageNumber, List<String> lines}) stripped =
      extractTrailingFooterPageNumber(cleanedNext);
  final List<String> nextLines = removeMidBodyPageNumbers(stripped.lines);
  if (nextLines.isEmpty) {
    return existingLyrics.trim();
  }

  if (existingSections.isEmpty) {
    return formatRecognizedHymnText(nextPageRawText).formattedVersesText;
  }

  final List<HymnVerse> merged = List<HymnVerse>.of(existingSections);

  int consumeIdx = 0;
  while (consumeIdx < nextLines.length && nextLines[consumeIdx].isEmpty) {
    consumeIdx++;
  }

  // If page 2 starts with unlabeled lines (verse split across the page break),
  // attach them directly onto the last existing section before continuing.
  if (consumeIdx < nextLines.length &&
      !hasOcrSectionMarker(nextLines[consumeIdx])) {
    final List<String> leadingLines = <String>[];
    while (consumeIdx < nextLines.length) {
      final String candidate = nextLines[consumeIdx];
      if (candidate.isEmpty || hasOcrSectionMarker(candidate)) {
        break;
      }
      leadingLines.add(candidate);
      consumeIdx++;
    }
    if (leadingLines.isNotEmpty) {
      final HymnVerse last = merged.removeLast();
      merged.add(
        HymnVerse(
          label: last.label,
          isChorus: last.isChorus,
          lines: <String>[...last.lines, ...leadingLines],
        ),
      );
    }
  }

  final int nextVerseNumber = _nextVerseNumberAfter(merged);
  final List<String> remaining = nextLines.sublist(consumeIdx);
  if (remaining.isNotEmpty) {
    merged.addAll(
      buildHymnSectionsFromLines(
        remaining,
        startingVerseNumber: nextVerseNumber,
      ),
    );
  }

  return formatHymnSectionsText(merged);
}

int _nextVerseNumberAfter(List<HymnVerse> sections) {
  int maxVerse = 0;
  final RegExp verseNumRegex = RegExp(r'^verse\s+(\d+)$', caseSensitive: false);
  for (final HymnVerse section in sections) {
    final RegExpMatch? match = verseNumRegex.firstMatch(section.label.trim());
    if (match != null) {
      final int? n = int.tryParse(match.group(1)!);
      if (n != null && n > maxVerse) {
        maxVerse = n;
      }
    }
  }
  return maxVerse + 1;
}

class _ActiveHymnDraft {
  _ActiveHymnDraft({
    required this.number,
    required this.pageNumber,
    required this.title,
    required this.authorOrTune,
  });

  final String number;
  final String pageNumber;
  final String title;
  final String authorOrTune;
  final List<String> rawBodyLines = <String>[];
}

@immutable
final class _DetectedPageHeader {
  const _DetectedPageHeader({
    required this.number,
    required this.title,
    required this.authorOrTune,
    required this.nextIndex,
  });

  final String number;
  final String title;
  final String authorOrTune;
  final int nextIndex;
}

_DetectedPageHeader? _tryDetectHymnHeaderAt(
  List<String> lines,
  int startIndex, {
  required _ActiveHymnDraft? activeHymn,
}) {
  final String firstLine = lines[startIndex];
  final bool hasActiveLyrics =
      activeHymn != null &&
      activeHymn.rawBodyLines.any((String l) => l.isNotEmpty);
  final bool precededByBlankOrStart =
      startIndex == 0 || lines[startIndex - 1].isEmpty;

  String headerNumber = '';
  String headerTitle = '';
  int bodyStartIndex = -1;

  // 1. Split header: standalone number (`26.` or `26`) followed by title line.
  final String? standaloneNum = matchStandaloneHeaderNumber(firstLine);
  if (standaloneNum != null) {
    final int? parsedNum = int.tryParse(standaloneNum);
    int titleIdx = startIndex + 1;
    while (titleIdx < lines.length && lines[titleIdx].isEmpty) {
      titleIdx++;
    }
    if (titleIdx < lines.length) {
      final String candidateTitle = lines[titleIdx];
      final bool isMarker = hasOcrSectionMarker(candidateTitle);
      final bool allowed =
          !isMarker &&
          looksLikeOcrTitleText(candidateTitle) &&
          (isAllCapsOcrText(candidateTitle) ||
              (parsedNum != null && parsedNum > 1 && !hasActiveLyrics) ||
              (!hasActiveLyrics &&
                  lines
                      .skip(titleIdx + 1)
                      .any((String l) => hasOcrSectionMarker(l))));
      if (allowed) {
        headerNumber = standaloneNum;
        headerTitle = formatOcrTitleCasing(candidateTitle);
        bodyStartIndex = titleIdx + 1;
      }
    }
  }

  // 2. Combined numbered header (`26. SO THIS IS CHRISTMAS`, `27 - JOY TO THE WORLD`).
  if (bodyStartIndex == -1) {
    final ({String number, String title})? combined =
        matchCombinedNumberedHeader(firstLine);
    if (combined != null && looksLikeOcrTitleText(combined.title)) {
      final int? parsedNum = int.tryParse(combined.number);
      final bool isAllCaps = isAllCapsOcrText(combined.title);
      final bool hasNextLine = startIndex + 1 < lines.length;
      final bool hasBlankAfter =
          hasNextLine && lines[startIndex + 1].isEmpty;
      final bool hasMarkerAfter = lines
          .skip(startIndex + 1)
          .take(4)
          .any((String l) => hasOcrSectionMarker(l));

      final bool qualifiesWhenFresh =
          !hasActiveLyrics &&
          hasNextLine &&
          ((parsedNum != null && parsedNum > 1) ||
              isAllCaps ||
              hasBlankAfter ||
              hasMarkerAfter);

      final bool qualifiesMidPage =
          hasActiveLyrics &&
          precededByBlankOrStart &&
          (isAllCaps ||
              ((parsedNum != null && parsedNum > 6) &&
                  (hasBlankAfter || hasMarkerAfter)));

      if (qualifiesWhenFresh || qualifiesMidPage) {
        headerNumber = combined.number;
        headerTitle = formatOcrTitleCasing(combined.title);
        bodyStartIndex = startIndex + 1;
      }
    }
  }

  // 3. Unnumbered standalone title:
  // - At start of hymnbook: short line followed by blank line + lyrics
  // - Mid-page after prior verse content: unmistakable ALL-CAPS title after blank line.
  if (bodyStartIndex == -1 &&
      !hasOcrSectionMarker(firstLine) &&
      looksLikeOcrTitleText(firstLine)) {
    final bool hasBlankAfter =
        startIndex + 1 < lines.length && lines[startIndex + 1].isEmpty;
    if (!hasActiveLyrics && hasBlankAfter && startIndex + 2 < lines.length) {
      headerTitle = formatOcrTitleCasing(firstLine);
      bodyStartIndex = startIndex + 1;
    } else if (hasActiveLyrics &&
        precededByBlankOrStart &&
        isAllCapsOcrText(firstLine) &&
        firstLine.split(RegExp(r'\s+')).length >= 2 &&
        startIndex + 1 < lines.length) {
      headerTitle = formatOcrTitleCasing(firstLine);
      bodyStartIndex = startIndex + 1;
    }
  }

  if (bodyStartIndex == -1) {
    return null;
  }

  while (bodyStartIndex < lines.length && lines[bodyStartIndex].isEmpty) {
    bodyStartIndex++;
  }

  // Check for optional subtitle / author / tune lines between header and first
  // explicit section marker (`(a)`, `Ch:`, `1.`, `Verse 1:`).
  String authorOrTune = '';
  final int relMarkerIdx = lines
      .skip(bodyStartIndex)
      .toList(growable: false)
      .indexWhere((String l) => hasOcrSectionMarker(l));
  if (relMarkerIdx > 0) {
    final int absMarkerIdx = bodyStartIndex + relMarkerIdx;
    final List<String> between = lines
        .sublist(bodyStartIndex, absMarkerIdx)
        .where((String l) => l.isNotEmpty)
        .toList(growable: false);
    // Stop before extracting if another hymn header starts inside this span.
    final bool hasNestedHeader = lines
        .sublist(bodyStartIndex, absMarkerIdx)
        .any((String l) => matchCombinedNumberedHeader(l) != null);
    if (!hasNestedHeader && between.isNotEmpty && between.length <= 3) {
      authorOrTune = between.join(' · ');
      bodyStartIndex = absMarkerIdx;
    }
  }

  return _DetectedPageHeader(
    number: headerNumber,
    title: headerTitle,
    authorOrTune: authorOrTune,
    nextIndex: bodyStartIndex,
  );
}
