import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/pdf_export_service.dart';
import '../../../../core/services/pdf_preview_action_service.dart';
import '../../../../core/theme/app_typography.dart';
import '../../hymnbook/application/hymnbook_controller.dart';
import '../../hymnbook/domain/hymn.dart';
import '../../hymnbook/presentation/hymn_reader_screen.dart';
import '../application/setlist_controller.dart';
import '../domain/setlist.dart';
import '../domain/setlist_pdf_generator.dart';
import 'setlist_pdf_preview_screen.dart';
import 'widgets/setlist_entry_picker_sheet.dart';

/// Detail screen for a single [ServiceSetlist], displaying ordered hymn cues,
/// Admin reorder/add/remove controls, PDF export, and [HymnReaderScreen] cue stepping.
class SetlistDetailScreen extends StatelessWidget {
  /// Creates a [SetlistDetailScreen].
  const SetlistDetailScreen({
    super.key,
    required this.setlistId,
    required this.setlistController,
    required this.hymnbookController,
    required this.isAdminMode,
    this.pdfGenerator,
    this.pdfExportService,
    this.pdfPreviewActionService,
    this.pdfPreviewBuilder,
  });

  /// Identifier of the setlist being viewed.
  final String setlistId;

  /// Shared setlist state controller.
  final SetlistController setlistController;

  /// Shared hymnbook controller used to resolve live hymn metadata and lyrics.
  final HymnbookController hymnbookController;

  /// Whether Admin editing controls are enabled.
  final bool isAdminMode;

  /// Optional PDF generator override for testing.
  final SetlistPdfGenerator? pdfGenerator;

  /// Optional PDF file storage override for testing.
  final PdfExportService? pdfExportService;

  /// Optional share/print platform service override forwarded to [SetlistPdfPreviewScreen].
  final PdfPreviewActionService? pdfPreviewActionService;

  /// Optional PDF viewer widget builder override forwarded to [SetlistPdfPreviewScreen].
  final PdfPreviewWidgetBuilder? pdfPreviewBuilder;

  Future<void> _openPdfExportSheet(
    BuildContext context,
    ServiceSetlist setlist,
  ) async {
    if (setlist.entries.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Add at least one hymn before downloading a PDF.'),
          ),
        );
      return;
    }

    final SetlistPdfGenerator generator =
        pdfGenerator ?? const SetlistPdfGenerator();
    final PdfExportService exporter =
        pdfExportService ?? const LocalPdfExportService();
    final Map<String, Hymn> hymnsById = <String, Hymn>{
      for (final Hymn hymn in hymnbookController.hymns) hymn.id: hymn,
    };

    final _PdfExportPayload? payload =
        await showModalBottomSheet<_PdfExportPayload>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (BuildContext sheetContext) => _SetlistPdfExportSheet(
            setlistTitle: setlist.title,
            hymnCount: setlist.entries.length,
            onGenerateAndSave: (SetlistPdfOptions options) async {
              final Uint8List pdfBytes = await generator.generate(
                setlist: setlist,
                hymnsById: hymnsById,
                options: options,
              );
              final String fileName = generator.buildPdfFileName(
                setlist,
                options,
              );
              final PdfExportResult result = await exporter.savePdf(
                fileName: fileName,
                bytes: pdfBytes,
              );
              return _PdfExportPayload(
                result: result,
                pdfBytes: pdfBytes,
                options: options,
              );
            },
          ),
        );

    if (payload == null || !context.mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SetlistPdfPreviewScreen(
          setlistTitle: setlist.title,
          exportResult: payload.result,
          pdfBytes: payload.pdfBytes,
          options: payload.options,
          actionService: pdfPreviewActionService,
          previewBuilder: pdfPreviewBuilder,
        ),
      ),
    );
  }

  void _openPicker(BuildContext context, ServiceSetlist setlist) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) => SetlistEntryPickerSheet(
        hymnbookController: hymnbookController,
        onSelectEntry: (Hymn hymn, LiturgicalSlot slot, String? choirNote) {
          setlistController.addEntry(
            setlist.id,
            SetlistEntry(
              id: 'entry-${DateTime.now().microsecondsSinceEpoch}',
              hymnId: hymn.id,
              slot: slot,
              choirNote: choirNote,
            ),
          );
        },
      ),
    );
  }

  void _openReaderAt(
    BuildContext context,
    ServiceSetlist setlist,
    int index,
    Hymn hymn,
  ) {
    final SetlistEntry entry = setlist.entries[index];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => HymnReaderScreen(
          hymnId: hymn.id,
          controller: hymnbookController,
          setlistController: setlistController,
          setlistId: setlist.id,
          initialEntryIndex: index,
          isAdminMode: isAdminMode,
          initialTransposeSemitones: entry.transposeSemitones,
          setlistContextName: setlist.title,
          onSaveSetlistTranspose: (int semitones) =>
              setlistController.updateEntryTranspose(
                setlist.id,
                entry.id,
                semitones,
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        setlistController,
        hymnbookController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final ServiceSetlist? setlist = setlistController.findById(setlistId);
        if (setlist == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Setlist Unavailable')),
            body: const Center(
              child: Text('This setlist is no longer available.'),
            ),
          );
        }

        final ThemeData theme = Theme.of(context);
        final ColorScheme colorScheme = theme.colorScheme;
        final TextTheme textTheme = theme.textTheme;

        return Scaffold(
          appBar: AppBar(
            title: Text(setlist.serviceDate, style: textTheme.titleLarge),
            actions: <Widget>[
              IconButton(
                key: const Key('setlist_export_pdf_button'),
                tooltip: 'Download PDF',
                onPressed: () => _openPdfExportSheet(context, setlist),
                icon: const Icon(Icons.picture_as_pdf_rounded),
              ),
              if (isAdminMode)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    key: const Key('setlist_add_hymn_button'),
                    onPressed: () => _openPicker(context, setlist),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Hymn'),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: _SetlistHeaderCard(setlist: setlist),
                ),
                Expanded(
                  child: setlist.entries.isEmpty
                      ? _EmptySetlistState(
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                          isAdminMode: isAdminMode,
                          onAddHymn: () => _openPicker(context, setlist),
                        )
                      : isAdminMode
                      ? ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                          buildDefaultDragHandles: false,
                          itemCount: setlist.entries.length,
                          onReorderItem: (int oldIndex, int newIndex) {
                            setlistController.reorderEntry(
                              setlist.id,
                              oldIndex,
                              newIndex,
                            );
                          },
                          itemBuilder: (BuildContext context, int index) {
                            final SetlistEntry entry = setlist.entries[index];
                            final Hymn? hymn = hymnbookController.findById(
                              entry.hymnId,
                            );
                            return Padding(
                              key: ValueKey<String>(entry.id),
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _SetlistEntryRow(
                                index: index,
                                entry: entry,
                                hymn: hymn,
                                isAdminMode: true,
                                onTap: hymn == null
                                    ? null
                                    : () => _openReaderAt(
                                        context,
                                        setlist,
                                        index,
                                        hymn,
                                      ),
                                onRemove: () {
                                  setlistController.removeEntry(
                                    setlist.id,
                                    entry.id,
                                  );
                                },
                              ),
                            );
                          },
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                          itemCount: setlist.entries.length,
                          separatorBuilder: (BuildContext context, int index) =>
                              const SizedBox(height: 8),
                          itemBuilder: (BuildContext context, int index) {
                            final SetlistEntry entry = setlist.entries[index];
                            final Hymn? hymn = hymnbookController.findById(
                              entry.hymnId,
                            );
                            return _SetlistEntryRow(
                              index: index,
                              entry: entry,
                              hymn: hymn,
                              isAdminMode: false,
                              onTap: hymn == null
                                  ? null
                                  : () => _openReaderAt(
                                      context,
                                      setlist,
                                      index,
                                      hymn,
                                    ),
                              onRemove: null,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SetlistHeaderCard extends StatelessWidget {
  const _SetlistHeaderCard({required this.setlist});

  final ServiceSetlist setlist;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final int count = setlist.entries.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  setlist.serviceDate.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    letterSpacing: 0.7,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count ${count == 1 ? 'hymn' : 'hymns'}',
                    style: AppTypography.chordStyle(
                      colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(setlist.title, style: textTheme.displayMedium),
            if (setlist.subtitle.isNotEmpty) ...<Widget>[
              const SizedBox(height: 3),
              Text(setlist.subtitle, style: textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _SetlistEntryRow extends StatelessWidget {
  const _SetlistEntryRow({
    required this.index,
    required this.entry,
    required this.hymn,
    required this.isAdminMode,
    required this.onTap,
    required this.onRemove,
  });

  final int index;
  final SetlistEntry entry;
  final Hymn? hymn;
  final bool isAdminMode;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String? note = entry.choirNote;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (isAdminMode)
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 8),
                  child: ReorderableDragStartListener(
                    index: index,
                    child: Icon(
                      Icons.drag_handle,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.only(top: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  '${index + 1}',
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            entry.slot.label,
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        if (hymn != null &&
                            hymn!.displayReference.isNotEmpty)
                          Text(
                            hymn!.displayReference,
                            style: textTheme.labelMedium,
                          ),
                        if (hymn != null && entry.transposeSemitones != 0)
                          Container(
                            key: Key('setlist_entry_key_badge_$index'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Key: ${resolveEffectiveKeyLabel(hymn!, entry.transposeSemitones)}',
                              style: AppTypography.chordStyle(
                                colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hymn?.title ?? 'Hymn unavailable (${entry.hymnId})',
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: 16,
                        height: 1.22,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (hymn != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        <String>[
                          if (hymn!.hasBeats) 'Beat ${hymn!.beats}',
                          if (hymn!.tempoBpm > 0) '${hymn!.tempoBpm} BPM',
                          if (hymn!.counts.trim().isNotEmpty)
                            hymn!.counts.trim(),
                          if (hymn!.musicalKey.trim().isNotEmpty)
                            'Chord ${hymn!.musicalKey.trim()}',
                        ].join(' · '),
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (note != null && note.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.sticky_note_2_outlined,
                              size: 14,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                note,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isAdminMode && onRemove != null)
                IconButton(
                  key: Key('remove_entry_${entry.id}'),
                  tooltip: 'Remove from setlist',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: colorScheme.error,
                  ),
                )
              else if (hymn != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10, left: 4),
                  child: Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySetlistState extends StatelessWidget {
  const _EmptySetlistState({
    required this.colorScheme,
    required this.textTheme,
    required this.isAdminMode,
    required this.onAddHymn,
  });

  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final bool isAdminMode;
  final VoidCallback onAddHymn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.queue_music_outlined,
              size: 40,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No hymns in this setlist yet',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isAdminMode
                  ? 'Add hymns from your catalog and arrange them for the service.'
                  : 'An admin has not added hymns to this service lineup yet.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (isAdminMode) ...<Widget>[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onAddHymn,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Hymn'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

@immutable
final class _PdfExportPayload {
  const _PdfExportPayload({
    required this.result,
    required this.pdfBytes,
    required this.options,
  });

  final PdfExportResult result;
  final Uint8List pdfBytes;
  final SetlistPdfOptions options;
}

class _SetlistPdfExportSheet extends StatefulWidget {
  const _SetlistPdfExportSheet({
    required this.setlistTitle,
    required this.hymnCount,
    required this.onGenerateAndSave,
  });

  final String setlistTitle;
  final int hymnCount;
  final Future<_PdfExportPayload> Function(SetlistPdfOptions options)
  onGenerateAndSave;

  @override
  State<_SetlistPdfExportSheet> createState() => _SetlistPdfExportSheetState();
}

class _SetlistPdfExportSheetState extends State<_SetlistPdfExportSheet> {
  SetlistPdfVersion _version = SetlistPdfVersion.chordsAndLyrics;
  bool _includeMusicalCues = true;
  bool _isExporting = false;
  String? _errorMessage;

  Future<void> _confirmDownload() async {
    if (_isExporting) {
      return;
    }
    setState(() {
      _isExporting = true;
      _errorMessage = null;
    });
    try {
      final _PdfExportPayload payload = await widget.onGenerateAndSave(
        SetlistPdfOptions(
          version: _version,
          includeMusicalCues: _includeMusicalCues,
        ),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(payload);
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _isExporting = false;
        _errorMessage = 'Could not generate PDF. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SingleChildScrollView(
      key: const Key('setlist_pdf_export_sheet'),
      padding: EdgeInsets.fromLTRB(20, 18, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Download Setlist PDF', style: textTheme.titleLarge),
          const SizedBox(height: 3),
          Text(
            '${widget.setlistTitle} · ${widget.hymnCount} ${widget.hymnCount == 1 ? 'hymn' : 'hymns'}',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Sheet Version',
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          _PdfVersionOptionCard(
            key: const Key('pdf_version_lyrics_only'),
            title: 'Lyrics Only',
            subtitle: 'Clean verses & choruses for singers',
            icon: Icons.subject_rounded,
            selected: _version == SetlistPdfVersion.lyricsOnly,
            onTap: _isExporting
                ? null
                : () {
                    setState(() {
                      _version = SetlistPdfVersion.lyricsOnly;
                    });
                  },
          ),
          const SizedBox(height: 8),
          _PdfVersionOptionCard(
            key: const Key('pdf_version_chords_and_lyrics'),
            title: 'Chords & Lyrics',
            subtitle:
                "Inline chords transposed to this setlist's saved keys",
            icon: Icons.music_note_rounded,
            selected: _version == SetlistPdfVersion.chordsAndLyrics,
            onTap: _isExporting
                ? null
                : () {
                    setState(() {
                      _version = SetlistPdfVersion.chordsAndLyrics;
                    });
                  },
          ),
          const SizedBox(height: 12),
          Card(
            color: colorScheme.surfaceContainer,
            child: SwitchListTile.adaptive(
              key: const Key('pdf_include_cues_switch'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 2,
              ),
              title: Text(
                'Include Musical Cues',
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              subtitle: Text(
                'Include Beat, Tempo, Count & Key',
                style: textTheme.bodySmall,
              ),
              value: _includeMusicalCues,
              activeTrackColor: colorScheme.primary,
              onChanged: _isExporting
                  ? null
                  : (bool value) {
                      setState(() {
                        _includeMusicalCues = value;
                      });
                    },
            ),
          ),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              style: textTheme.bodySmall?.copyWith(color: colorScheme.error),
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton.icon(
            key: const Key('pdf_download_confirm_button'),
            onPressed: _isExporting ? null : _confirmDownload,
            icon: _isExporting
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onPrimary,
                    ),
                  )
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(
              _isExporting ? 'Generating PDF...' : 'Download & Preview PDF',
            ),
          ),
        ],
      ),
    );
  }
}

class _PdfVersionOptionCard extends StatelessWidget {
  const _PdfVersionOptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Material(
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? colorScheme.primary : colorScheme.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: <Widget>[
              Icon(
                icon,
                size: 20,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: selected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: selected
                            ? colorScheme.onPrimaryContainer.withValues(
                                alpha: 0.85,
                              )
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 20,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
