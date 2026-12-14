import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../core/constants/json_parsing.dart';
import '../../../core/services/pdf_export_service.dart';
import '../../../core/services/pdf_preview_action_service.dart';
import '../domain/setlist_pdf_generator.dart';

/// Optional builder override allowing tests to replace native [PdfPreview]
/// rasterization cleanly.
typedef PdfPreviewWidgetBuilder =
    Widget Function(BuildContext context, Uint8List bytes, String fileName);

/// Full-screen in-app PDF viewer displaying an exported setlist PDF with 1-tap
/// Forward (share) and Print controls.
class SetlistPdfPreviewScreen extends StatefulWidget {
  /// Creates a [SetlistPdfPreviewScreen].
  const SetlistPdfPreviewScreen({
    super.key,
    required this.setlistTitle,
    required this.exportResult,
    required this.pdfBytes,
    required this.options,
    this.actionService,
    this.previewBuilder,
  });

  /// Setlist title displayed in the app bar.
  final String setlistTitle;

  /// Saved file metadata produced by [PdfExportService].
  final PdfExportResult exportResult;

  /// Generated PDF bytes rendered and shared/printed cleanly without regeneration.
  final Uint8List pdfBytes;

  /// Export options used to create [pdfBytes].
  final SetlistPdfOptions options;

  /// Optional platform share/print service override for testing.
  final PdfPreviewActionService? actionService;

  /// Optional widget builder override for headless tests.
  final PdfPreviewWidgetBuilder? previewBuilder;

  @override
  State<SetlistPdfPreviewScreen> createState() =>
      _SetlistPdfPreviewScreenState();
}

class _SetlistPdfPreviewScreenState extends State<SetlistPdfPreviewScreen> {
  bool _isRunningAction = false;

  PdfPreviewActionService get _actionService =>
      widget.actionService ?? const PrintingPdfPreviewActionService();

  Future<void> _handleShare() async {
    await _runPlatformAction(
      action: () => _actionService.sharePdf(
        bytes: widget.pdfBytes,
        fileName: widget.exportResult.fileName,
      ),
      unavailableMessage: 'Sharing PDFs is not available on this device.',
      errorMessage: 'Could not open the share sheet. Please try again.',
    );
  }

  Future<void> _handlePrint() async {
    await _runPlatformAction(
      action: () => _actionService.printPdf(
        bytes: widget.pdfBytes,
        fileName: widget.exportResult.fileName,
      ),
      unavailableMessage: 'Printing is not available on this device.',
      errorMessage: 'Could not open the print dialog. Please try again.',
    );
  }

  Future<void> _runPlatformAction({
    required Future<void> Function() action,
    required String unavailableMessage,
    required String errorMessage,
  }) async {
    if (_isRunningAction) {
      return;
    }
    setState(() {
      _isRunningAction = true;
    });
    try {
      await action();
    } on MissingPluginException {
      _showSnackBar(unavailableMessage);
    } on PlatformException catch (error) {
      final String detail = (error.message ?? '').trim();
      _showSnackBar(detail.isEmpty ? errorMessage : detail);
    } on Object {
      _showSnackBar(errorMessage);
    } finally {
      if (mounted) {
        setState(() {
          _isRunningAction = false;
        });
      }
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String sizeLabel = JsonParsing.formatByteSize(
      widget.exportResult.byteLength,
    );

    return Scaffold(
      key: const Key('setlist_pdf_preview_screen'),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.setlistTitle,
              style: textTheme.titleLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              widget.options.version.label,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            key: const Key('pdf_preview_share_button'),
            tooltip: 'Forward PDF',
            onPressed: _isRunningAction ? null : _handleShare,
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            key: const Key('pdf_preview_print_button'),
            tooltip: 'Print PDF',
            onPressed: _isRunningAction ? null : _handlePrint,
            icon: const Icon(Icons.print_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              key: const Key('pdf_preview_saved_banner'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                border: Border(
                  bottom: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Saved ${widget.exportResult.fileName} ($sizeLabel) · Files > CueSheet',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: widget.previewBuilder != null
                  ? widget.previewBuilder!(
                      context,
                      widget.pdfBytes,
                      widget.exportResult.fileName,
                    )
                  : PdfPreview(
                      build: (PdfPageFormat _) async => widget.pdfBytes,
                      pdfFileName: widget.exportResult.fileName,
                      initialPageFormat: PdfPageFormat.a4,
                      useActions: false,
                      canChangePageFormat: false,
                      canChangeOrientation: false,
                      canDebug: false,
                      allowPrinting: false,
                      allowSharing: false,
                      scrollViewDecoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
