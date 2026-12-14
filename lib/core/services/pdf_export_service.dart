import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// Metadata returned after writing a generated PDF document to local storage.
@immutable
final class PdfExportResult {
  /// Creates an immutable [PdfExportResult].
  const PdfExportResult({
    required this.fileName,
    required this.filePath,
    required this.byteLength,
  });

  /// Final PDF filename saved inside the exports folder.
  final String fileName;

  /// Full local filesystem path where the PDF was written.
  final String filePath;

  /// Written PDF byte size.
  final int byteLength;
}

/// Persistence contract for saving generated PDF documents locally.
abstract interface class PdfExportService {
  /// Saves [bytes] as [fileName] and returns its [PdfExportResult].
  Future<PdfExportResult> savePdf({
    required String fileName,
    required Uint8List bytes,
  });
}

/// Default [PdfExportService] saving PDFs inside
/// `<applicationDocumentsDirectory>/CueSheet_PDFs/<fileName>` so exported files
/// are accessible in the iOS Files app (`On My iPhone > CueSheet`).
class LocalPdfExportService implements PdfExportService {
  /// Creates a [LocalPdfExportService] with an optional [directoryProvider]
  /// for isolated tests.
  const LocalPdfExportService({this.directoryProvider});

  /// Subfolder created under the documents directory for downloaded PDFs.
  static const String exportsFolderName = 'CueSheet_PDFs';

  /// Optional directory override used in isolated unit tests.
  final Future<Directory> Function()? directoryProvider;

  @override
  Future<PdfExportResult> savePdf({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final Directory baseDir = directoryProvider != null
        ? await directoryProvider!()
        : await getApplicationDocumentsDirectory();
    final Directory exportDir = Directory('${baseDir.path}/$exportsFolderName');
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    final String safeFileName = _sanitizeFileName(fileName);
    final File targetFile = File('${exportDir.path}/$safeFileName');
    await targetFile.writeAsBytes(bytes, flush: true);

    return PdfExportResult(
      fileName: safeFileName,
      filePath: targetFile.path,
      byteLength: bytes.length,
    );
  }

  static String _sanitizeFileName(String rawName) {
    final String trimmed = rawName.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final String base = trimmed.isEmpty ? 'CueSheet_Setlist.pdf' : trimmed;
    return base.toLowerCase().endsWith('.pdf') ? base : '$base.pdf';
  }
}
