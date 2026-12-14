import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Platform action contract for sharing (Forward) and printing generated PDFs.
abstract interface class PdfPreviewActionService {
  /// Opens the native share sheet for forwarding [bytes] named [fileName].
  Future<void> sharePdf({required Uint8List bytes, required String fileName});

  /// Opens the native print dialog for [bytes] named [fileName].
  Future<void> printPdf({required Uint8List bytes, required String fileName});
}

/// Default [PdfPreviewActionService] powered by `package:printing`.
class PrintingPdfPreviewActionService implements PdfPreviewActionService {
  /// Creates a [PrintingPdfPreviewActionService].
  const PrintingPdfPreviewActionService();

  @override
  Future<void> sharePdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  @override
  Future<void> printPdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    await Printing.layoutPdf(
      name: fileName,
      onLayout: (PdfPageFormat _) async => bytes,
    );
  }
}
