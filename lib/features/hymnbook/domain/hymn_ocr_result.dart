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

/// Strictly typed immutable result returned by [HymnOcrService.scanFromSource].
@immutable
final class HymnOcrResult {
  /// Creates an immutable [HymnOcrResult].
  const HymnOcrResult({
    required this.status,
    required this.rawText,
    required this.formattedVersesText,
    this.suggestedTitle,
    this.errorMessage,
  });

  /// Creates a successful OCR result.
  const HymnOcrResult.success({
    required this.rawText,
    required this.formattedVersesText,
    this.suggestedTitle,
  }) : status = HymnOcrStatus.success,
       errorMessage = null;

  /// Creates a non-success OCR result with a user-facing [errorMessage].
  const HymnOcrResult.error({
    required this.status,
    required this.errorMessage,
    this.rawText = '',
  }) : formattedVersesText = '',
       suggestedTitle = null;

  /// Result status.
  final HymnOcrStatus status;

  /// Raw text extracted from the image before formatting.
  final String rawText;

  /// Cleaned verse blocks formatted for `HymnEditorScreen` / `parseHymnVerses`.
  final String formattedVersesText;

  /// Optional title candidate inferred from a standalone short header line.
  final String? suggestedTitle;

  /// User-facing error message when [status] is not [HymnOcrStatus.success].
  final String? errorMessage;

  /// Whether usable lyric text was extracted.
  bool get hasLyrics =>
      status == HymnOcrStatus.success && formattedVersesText.trim().isNotEmpty;
}
