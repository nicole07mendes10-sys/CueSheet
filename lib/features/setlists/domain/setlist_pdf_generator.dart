import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../hymnbook/application/chord_word_editor.dart';
import '../../hymnbook/domain/hymn.dart';
import '../../hymnbook/presentation/widgets/chord_lyric_line.dart';
import 'setlist.dart';

/// Export layout version selected when downloading a setlist PDF.
enum SetlistPdfVersion {
  lyricsOnly('Lyrics Only'),
  chordsAndLyrics('Chords & Lyrics');

  const SetlistPdfVersion(this.label);

  /// Human-readable version label displayed in PDF headers and UI sheets.
  final String label;
}

/// Strictly typed configuration for generating a downloadable setlist PDF.
@immutable
final class SetlistPdfOptions {
  /// Creates immutable [SetlistPdfOptions].
  const SetlistPdfOptions({
    this.version = SetlistPdfVersion.chordsAndLyrics,
    this.includeMusicalCues = true,
  });

  /// Whether inline chords appear above lyrics or only clean lyrics are printed.
  final SetlistPdfVersion version;

  /// Whether Beat, Tempo, Count, and Key/Chord cues appear below each hymn header.
  final bool includeMusicalCues;
}

/// Pure-Dart generator rendering a [ServiceSetlist] into print-ready A4 PDF bytes.
class SetlistPdfGenerator {
  /// Creates a [SetlistPdfGenerator].
  const SetlistPdfGenerator();

  static const PdfColor _inkPrimary = PdfColor.fromInt(0xFF2B211B);
  static const PdfColor _inkSecondary = PdfColor.fromInt(0xFF6B5B50);
  static const PdfColor _accentPrimary = PdfColor.fromInt(0xFF7A3E2D);
  static const PdfColor _surfaceTint = PdfColor.fromInt(0xFFF6EFE6);
  static const PdfColor _accentTint = PdfColor.fromInt(0xFFF2E2D8);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFDCD0C0);

  /// Builds a clean, filesystem-safe PDF filename for [setlist] and [options].
  String buildPdfFileName(ServiceSetlist setlist, SetlistPdfOptions options) {
    final String cleanedTitle = setlist.title
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final String base = cleanedTitle.isEmpty
        ? 'CueSheet_Setlist'
        : cleanedTitle;
    final String suffix = options.version == SetlistPdfVersion.chordsAndLyrics
        ? 'Chords'
        : 'Lyrics';
    return '${base}_$suffix.pdf';
  }

  /// Replaces characters unsupported by built-in Helvetica WinAnsi encoding
  /// with clean ASCII equivalents so PDF generation never drops or boxes glyphs.
  static String sanitizePdfText(String input) {
    final String normalized = input
        .replaceAll('\u266D', 'b') // ♭
        .replaceAll('\u266F', '#') // ♯
        .replaceAll('\u266E', '') // ♮
        .replaceAll('\u2014', '-') // —
        .replaceAll('\u2013', '-') // –
        .replaceAll('\u2018', "'") // ‘
        .replaceAll('\u2019', "'") // ’
        .replaceAll('\u201C', '"') // “
        .replaceAll('\u201D', '"') // ”
        .replaceAll('\u2026', '...') // …
        .replaceAll('\u00B7', '|') // ·
        .replaceAll('\u2022', '-') // •
        .replaceAll('\u00A0', ' ');

    final StringBuffer buffer = StringBuffer();
    for (final int rune in normalized.runes) {
      if (rune == 0x09 ||
          rune == 0x0A ||
          rune == 0x0D ||
          (rune >= 0x20 && rune <= 0x7E) ||
          (rune >= 0xA0 && rune <= 0xFF)) {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// Generates print-ready A4 PDF bytes for [setlist] resolving hymns from [hymnsById].
  Future<Uint8List> generate({
    required ServiceSetlist setlist,
    required Map<String, Hymn> hymnsById,
    required SetlistPdfOptions options,
  }) async {
    final pw.Font baseFont = pw.Font.helvetica();
    final pw.Font boldFont = pw.Font.helveticaBold();

    final pw.Document document = pw.Document(
      title: sanitizePdfText(setlist.title),
      author: 'CueSheet',
      theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
    );

    final pw.TextStyle baseStyle = pw.TextStyle(
      font: baseFont,
      fontSize: 10.5,
      color: _inkPrimary,
      lineSpacing: 2,
    );
    final pw.TextStyle boldStyle = pw.TextStyle(
      font: boldFont,
      fontSize: 10.5,
      color: _inkPrimary,
    );
    final pw.TextStyle chordStyle = pw.TextStyle(
      font: boldFont,
      fontSize: 8.5,
      color: _accentPrimary,
    );
    final pw.TextStyle mutedStyle = pw.TextStyle(
      font: baseFont,
      fontSize: 9,
      color: _inkSecondary,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(34, 34, 34, 38),
        footer: (pw.Context context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _borderColor, width: 0.6),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              pw.Text(
                'CueSheet',
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 8.5,
                  color: _inkSecondary,
                ),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(
                  font: baseFont,
                  fontSize: 8.5,
                  color: _inkSecondary,
                ),
              ),
            ],
          ),
        ),
        build: (pw.Context context) {
          final List<pw.Widget> content = <pw.Widget>[
            _buildHeaderBanner(
              setlist: setlist,
              options: options,
              baseFont: baseFont,
              boldFont: boldFont,
            ),
            pw.SizedBox(height: 12),
            _buildOrderOfServiceSummary(
              setlist: setlist,
              hymnsById: hymnsById,
              baseFont: baseFont,
              boldFont: boldFont,
            ),
            pw.SizedBox(height: 16),
          ];

          for (int i = 0; i < setlist.entries.length; i++) {
            final SetlistEntry entry = setlist.entries[i];
            final Hymn? hymn = hymnsById[entry.hymnId];
            content.add(
              _buildHymnBlock(
                index: i,
                entry: entry,
                hymn: hymn,
                options: options,
                baseStyle: baseStyle,
                boldStyle: boldStyle,
                chordStyle: chordStyle,
                mutedStyle: mutedStyle,
                boldFont: boldFont,
              ),
            );
            if (i < setlist.entries.length - 1) {
              content.add(pw.SizedBox(height: 14));
            }
          }

          return content;
        },
      ),
    );

    return document.save();
  }

  pw.Widget _buildHeaderBanner({
    required ServiceSetlist setlist,
    required SetlistPdfOptions options,
    required pw.Font baseFont,
    required pw.Font boldFont,
  }) {
    final String safeTitle = sanitizePdfText(
      setlist.title.trim().isEmpty ? 'CueSheet Setlist' : setlist.title.trim(),
    );
    final String safeDate = sanitizePdfText(setlist.serviceDate.trim());

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _surfaceTint,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: _borderColor, width: 0.8),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  safeTitle,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 18,
                    color: _inkPrimary,
                  ),
                ),
                if (safeDate.isNotEmpty) ...<pw.Widget>[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    safeDate,
                    style: pw.TextStyle(
                      font: baseFont,
                      fontSize: 10,
                      color: _inkSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 4,
            ),
            decoration: pw.BoxDecoration(
              color: _accentTint,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(999)),
              border: pw.Border.all(color: _accentPrimary, width: 0.6),
            ),
            child: pw.Text(
              sanitizePdfText(options.version.label),
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 8.5,
                color: _accentPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildOrderOfServiceSummary({
    required ServiceSetlist setlist,
    required Map<String, Hymn> hymnsById,
    required pw.Font baseFont,
    required pw.Font boldFont,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(11),
      decoration: pw.BoxDecoration(
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: _borderColor, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            'ORDER OF SERVICE',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 8.5,
              color: _accentPrimary,
              letterSpacing: 0.6,
            ),
          ),
          pw.SizedBox(height: 6),
          ...List<pw.Widget>.generate(setlist.entries.length, (int index) {
            final SetlistEntry entry = setlist.entries[index];
            final Hymn? hymn = hymnsById[entry.hymnId];
            final String proper = sanitizePdfText(entry.slot.label);
            final String numPrefix = (hymn != null && hymn.hasHymnNumber)
                ? '#${sanitizePdfText(hymn.displayNumber)} '
                : '';
            final String title = hymn != null
                ? sanitizePdfText(hymn.title)
                : 'Hymn unavailable (${sanitizePdfText(entry.hymnId)})';
            final String pageSuffix = (hymn != null && hymn.hasPageNumber)
                ? ' (p. ${sanitizePdfText(hymn.pageNumber.trim())})'
                : '';

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.SizedBox(
                    width: 18,
                    child: pw.Text(
                      '${index + 1}.',
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 9.5,
                        color: _inkSecondary,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.RichText(
                      text: pw.TextSpan(
                        children: <pw.TextSpan>[
                          pw.TextSpan(
                            text: '$proper - ',
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 9.5,
                              color: _inkPrimary,
                            ),
                          ),
                          pw.TextSpan(
                            text: '$numPrefix$title$pageSuffix',
                            style: pw.TextStyle(
                              font: baseFont,
                              fontSize: 9.5,
                              color: _inkPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  pw.Widget _buildHymnBlock({
    required int index,
    required SetlistEntry entry,
    required Hymn? hymn,
    required SetlistPdfOptions options,
    required pw.TextStyle baseStyle,
    required pw.TextStyle boldStyle,
    required pw.TextStyle chordStyle,
    required pw.TextStyle mutedStyle,
    required pw.Font boldFont,
  }) {
    final String properLabel = sanitizePdfText(entry.slot.label.toUpperCase());

    if (hymn == null) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          border: pw.Border.all(color: _borderColor, width: 0.6),
        ),
        child: pw.Text(
          '${index + 1}. $properLabel - Hymn unavailable (${sanitizePdfText(entry.hymnId)})',
          style: mutedStyle,
        ),
      );
    }

    final String numberPart = hymn.hasHymnNumber
        ? '#${sanitizePdfText(hymn.displayNumber)} '
        : '';
    final String pagePart = hymn.hasPageNumber
        ? 'p. ${sanitizePdfText(hymn.pageNumber.trim())}'
        : '';

    final List<String> cueParts = <String>[];
    if (options.includeMusicalCues) {
      if (hymn.hasBeats) {
        cueParts.add('Beat ${sanitizePdfText(hymn.beats)}');
      }
      if (hymn.tempoBpm > 0) {
        cueParts.add('${hymn.tempoBpm} BPM');
      }
      if (hymn.counts.trim().isNotEmpty) {
        cueParts.add(sanitizePdfText(hymn.counts.trim()));
      }
      final String effectiveKey = resolveEffectiveKeyLabel(
        hymn,
        entry.transposeSemitones,
      );
      if (effectiveKey.isNotEmpty) {
        cueParts.add('Key: ${sanitizePdfText(effectiveKey)}');
      }
    }

    final String note = (entry.choirNote ?? '').trim();
    final List<HymnVerse> renderedVerses =
        options.version == SetlistPdfVersion.chordsAndLyrics
        ? transposeHymnVerses(
            hymn.verses,
            entry.transposeSemitones,
            sourceKey: hymn.musicalKey,
          )
        : hymn.verses;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: pw.BoxDecoration(
            color: _surfaceTint,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: _borderColor, width: 0.6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: <pw.Widget>[
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: const pw.BoxDecoration(
                      color: _accentTint,
                      borderRadius: pw.BorderRadius.all(
                        pw.Radius.circular(4),
                      ),
                    ),
                    child: pw.Text(
                      properLabel,
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 8,
                        color: _accentPrimary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  if (pagePart.isNotEmpty)
                    pw.Text(pagePart, style: mutedStyle),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '$numberPart${sanitizePdfText(hymn.title)}',
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 13,
                  color: _inkPrimary,
                ),
              ),
              if (cueParts.isNotEmpty) ...<pw.Widget>[
                pw.SizedBox(height: 3),
                pw.Text(
                  cueParts.join('  |  '),
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 8.5,
                    color: _inkSecondary,
                  ),
                ),
              ],
              if (options.includeMusicalCues && note.isNotEmpty) ...<pw.Widget>[
                pw.SizedBox(height: 2),
                pw.Text(
                  'Note: ${sanitizePdfText(note)}',
                  style: mutedStyle,
                ),
              ],
            ],
          ),
        ),
        pw.SizedBox(height: 8),
        ...renderedVerses.map(
          (HymnVerse verse) => pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  sanitizePdfText(verse.label.toUpperCase()),
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 8.5,
                    color: verse.isChorus ? _accentPrimary : _inkSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
                pw.SizedBox(height: 3),
                ...verse.lines.map(
                  (String line) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: _buildPdfLine(
                      line: line,
                      version: options.version,
                      baseStyle: baseStyle,
                      chordStyle: chordStyle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildPdfLine({
    required String line,
    required SetlistPdfVersion version,
    required pw.TextStyle baseStyle,
    required pw.TextStyle chordStyle,
  }) {
    if (version == SetlistPdfVersion.lyricsOnly) {
      return pw.Text(
        sanitizePdfText(stripInlineChords(line)),
        style: baseStyle,
      );
    }

    final List<ChordWord> words = parseChordLyricWords(line);
    final bool hasAnyChords = words.any(
      (ChordWord word) =>
          word.pieces.any((ChordPiece piece) => piece.chord.isNotEmpty),
    );
    if (!hasAnyChords) {
      return pw.Text(sanitizePdfText(line), style: baseStyle);
    }

    return pw.Wrap(
      runSpacing: 4,
      crossAxisAlignment: pw.WrapCrossAlignment.end,
      children: words
          .map(
            (ChordWord word) => pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: word.pieces
                  .map(
                    (ChordPiece piece) => pw.Column(
                      mainAxisSize: pw.MainAxisSize.min,
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: <pw.Widget>[
                        pw.Text(
                          piece.chord.isEmpty
                              ? ' '
                              : sanitizePdfText(piece.chord),
                          style: chordStyle,
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(sanitizePdfText(piece.text), style: baseStyle),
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
