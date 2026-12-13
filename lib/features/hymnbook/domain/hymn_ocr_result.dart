import 'package:material_ui/material_ui.dart';

/// Source used to acquire a hymn sheet image for OCR scanning.
enum HymnScanSource {
  camera('Take Photo (Camera)'),
  gallery('Choose from Gallery');

  const HymnScanSource(this.label);

  /// User-facing action label.
  final String label;
}

/// Outcome status for an OCR lyric scan attempt.
enum HymnOcrStatus {
  success,
  emptyText,
  permissionDenied,
  unsupportedPlatform,
  failure,
}

/// Strictly typed immutable result returned by `HymnOcrService.scanFromSource`.
typedef OcrRecognitionResult = HymnOcrResult;

/// Strictly typed immutable result returned by `HymnOcrService.scanFromSource`.
@immutable
final class HymnOcrResult {
  /// Creates an immutable [HymnOcrResult].
  const HymnOcrResult({
    required this.status,
    required this.rawText,
    required this.formattedVersesText,
    this.suggestedNumber = '',
    this.suggestedPageNumber = '',
    this.suggestedTitle = '',
    this.suggestedAuthorOrTune = '',
    this.errorMessage,
  });

  /// Creates a successful OCR result.
  const HymnOcrResult.success({
    required this.rawText,
    required this.formattedVersesText,
    this.suggestedNumber = '',
    this.suggestedPageNumber = '',
    this.suggestedTitle = '',
    this.suggestedAuthorOrTune = '',
  }) : status = HymnOcrStatus.success,
       errorMessage = null;

  /// Creates a non-success OCR result with a user-facing [errorMessage].
  const HymnOcrResult.error({
    required this.status,
    required this.errorMessage,
    this.rawText = '',
  }) : formattedVersesText = '',
       suggestedNumber = '',
       suggestedPageNumber = '',
       suggestedTitle = '',
       suggestedAuthorOrTune = '';

  /// Result status.
  final HymnOcrStatus status;

  /// Raw text extracted from the image before formatting.
  final String rawText;

  /// Cleaned verse blocks formatted for `HymnEditorScreen` / `parseHymnVerses`.
  final String formattedVersesText;

  /// Alias for [formattedVersesText].
  String get formattedLyrics => formattedVersesText;

  /// Optional hymn number extracted from a numbered top header line (e.g. `26`).
  final String suggestedNumber;

  /// Optional page number extracted from a trailing bottom page footer (e.g. `304`).
  final String suggestedPageNumber;

  /// Optional title candidate inferred from the top header (Title Cased if ALL-CAPS).
  final String suggestedTitle;

  /// Optional subtitle, alternate title, or author/tune line between header and first verse.
  final String suggestedAuthorOrTune;

  /// User-facing error message when [status] is not [HymnOcrStatus.success].
  final String? errorMessage;

  /// Whether usable lyric text was extracted.
  bool get hasLyrics =>
      status == HymnOcrStatus.success && formattedVersesText.trim().isNotEmpty;
}
