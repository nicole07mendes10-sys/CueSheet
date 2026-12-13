import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../application/hymn_ocr_formatter.dart';
import '../application/hymnbook_controller.dart';
import '../data/hymn_ocr_service.dart';
import '../domain/hymn.dart';
import '../domain/hymn_ocr_result.dart';
import 'chord_editor_screen.dart';

/// Admin form screen for creating a new [Hymn] or editing an existing one.
class HymnEditorScreen extends StatefulWidget {
  /// Creates a [HymnEditorScreen]. When [existingHymn] is `null`, the screen
  /// operates in create mode.
  const HymnEditorScreen({
    super.key,
    required this.controller,
    this.existingHymn,
    this.ocrService,
  });

  /// Live hymnbook state controller.
  final HymnbookController controller;

  /// Hymn to edit, or `null` when creating a new hymn.
  final Hymn? existingHymn;

  /// Optional OCR service override (defaults to [MlKitHymnOcrService]).
  final HymnOcrService? ocrService;

  @override
  State<HymnEditorScreen> createState() => _HymnEditorScreenState();
}

class _HymnEditorScreenState extends State<HymnEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  final GlobalKey _numberFieldKey = GlobalKey();
  final GlobalKey _titleFieldKey = GlobalKey();
  final GlobalKey _tempoFieldKey = GlobalKey();
  final GlobalKey _beatsFieldKey = GlobalKey();
  final GlobalKey _countsFieldKey = GlobalKey();
  final GlobalKey _keyFieldKey = GlobalKey();
  final GlobalKey _versesFieldKey = GlobalKey();

  late final TextEditingController _numberController;
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _keyController;
  late final TextEditingController _tempoController;
  late final TextEditingController _beatsController;
  late final TextEditingController _countsController;
  late final TextEditingController _versesController;
  late HymnCategory _selectedCategory;
  late final HymnOcrService _ocrService =
      widget.ocrService ?? MlKitHymnOcrService();

  bool _isScanning = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingHymn != null;

  @override
  void initState() {
    super.initState();
    final Hymn? hymn = widget.existingHymn;
    _numberController = TextEditingController(
      text: hymn == null ? '' : hymn.displayNumber,
    );
    _titleController = TextEditingController(text: hymn?.title ?? '');
    _authorController = TextEditingController(text: hymn?.authorOrTune ?? '');
    _keyController = TextEditingController(text: hymn?.musicalKey ?? 'G');
    _tempoController = TextEditingController(
      text: hymn == null ? '76' : '${hymn.tempoBpm}',
    );
    _beatsController = TextEditingController(text: hymn?.beats ?? '4/4');
    _countsController = TextEditingController(
      text: hymn?.counts ?? '4-beat count-in',
    );
    _versesController = TextEditingController(
      text: hymn == null ? '' : formatHymnVerses(hymn.verses),
    );
    _selectedCategory = hymn?.category ?? HymnCategory.general;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _numberController.dispose();
    _titleController.dispose();
    _authorController.dispose();
    _keyController.dispose();
    _tempoController.dispose();
    _beatsController.dispose();
    _countsController.dispose();
    _versesController.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _openChordEditor() async {
    _dismissKeyboard();
    final String rawLyrics = _versesController.text.trim();
    if (rawLyrics.isEmpty) {
      _showFeedback('Enter or scan lyrics first before editing chords.');
      return;
    }

    final String? updatedLyrics = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (BuildContext context) => ChordEditorScreen(
          initialLyricsText: _versesController.text,
          musicalKey: _keyController.text,
          hymnTitle: _titleController.text,
        ),
      ),
    );

    if (updatedLyrics != null && mounted) {
      setState(() {
        _versesController.text = updatedLyrics;
      });
    }
  }

  Future<void> _openScanSourceSheet() async {
    if (_isScanning) {
      return;
    }
    _dismissKeyboard();

    final HymnScanSource? source = await showModalBottomSheet<HymnScanSource>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext sheetContext) {
        final TextTheme textTheme = Theme.of(sheetContext).textTheme;
        final ColorScheme colorScheme = Theme.of(sheetContext).colorScheme;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Scan Lyrics from Photo', style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Extract printed lyrics offline, then edit typos and add [Chord] brackets.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              ListTile(
                key: const Key('scan_source_camera'),
                leading: Icon(
                  Icons.photo_camera_outlined,
                  color: colorScheme.primary,
                ),
                title: Text(HymnScanSource.camera.label),
                subtitle: const Text('Photograph a printed hymnal or choir sheet'),
                onTap: () => Navigator.of(sheetContext).pop(HymnScanSource.camera),
              ),
              ListTile(
                key: const Key('scan_source_gallery'),
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: colorScheme.primary,
                ),
                title: Text(HymnScanSource.gallery.label),
                subtitle: const Text('Select a hymn photo from your library'),
                onTap: () => Navigator.of(sheetContext).pop(HymnScanSource.gallery),
              ),
            ],
          ),
        );
      },
    );

    if (source == null || !mounted) {
      return;
    }

    setState(() {
      _isScanning = true;
    });

    HymnOcrResult? result;
    try {
      result = await _ocrService.scanFromSource(source);
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }

    if (!mounted || result == null) {
      return;
    }

    if (!result.hasLyrics) {
      _showFeedback(
        result.errorMessage ?? 'No readable lyrics were detected in that photo.',
      );
      return;
    }

    final String? suggestedTitle = result.suggestedTitle;
    if (_titleController.text.trim().isEmpty &&
        suggestedTitle != null &&
        suggestedTitle.trim().isNotEmpty) {
      _titleController.text = suggestedTitle.trim();
    }

    final String existingLyrics = _versesController.text.trim();
    if (existingLyrics.isEmpty) {
      _versesController.text = result.formattedVersesText;
      _showFeedback('Scanned lyrics added. Review text and add [Chord] markers.');
      return;
    }

    final _OcrMergeAction? action = await showDialog<_OcrMergeAction>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Existing Lyrics Found'),
          content: const Text(
            'Do you want to append the newly scanned verses after your existing lyrics or replace them?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const Key('ocr_replace_button'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_OcrMergeAction.replace),
              child: const Text('Replace Lyrics'),
            ),
            ElevatedButton(
              key: const Key('ocr_append_button'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_OcrMergeAction.append),
              child: const Text('Append to Lyrics'),
            ),
          ],
        );
      },
    );

    if (!mounted || action == null) {
      return;
    }

    if (action == _OcrMergeAction.append) {
      _versesController.text =
          '${_versesController.text.trimRight()}\n\n${result.formattedVersesText}';
      _showFeedback('Scanned lyrics appended.');
    } else {
      _versesController.text = result.formattedVersesText;
      _showFeedback('Lyrics replaced with scanned text.');
    }
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
  }

  void _save() {
    if (_isSaving) {
      return;
    }
    _dismissKeyboard();

    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      _handleValidationFailure();
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final _ResolvedHymnNumber resolved = _resolveNumberAndCode(
      _numberController.text,
    );
    final int tempoBpm = int.parse(_tempoController.text.trim());
    final List<HymnVerse> parsedVerses = parseHymnVerses(
      _versesController.text,
    );

    final Hymn? existing = widget.existingHymn;
    final Hymn nextHymn = Hymn(
      id: existing?.id ??
          'hymn-${resolved.number}-${DateTime.now().microsecondsSinceEpoch}',
      number: resolved.number,
      code: resolved.code,
      title: _titleController.text.trim(),
      authorOrTune: _authorController.text.trim(),
      musicalKey: _keyController.text.trim(),
      tempoBpm: tempoBpm,
      beats: _beatsController.text.trim(),
      counts: _countsController.text.trim(),
      category: _selectedCategory,
      verses: parsedVerses,
      audioTracks: existing?.audioTracks ?? const <HymnAudioTrack>[],
    );

    if (_isEditing) {
      widget.controller.updateHymn(nextHymn);
    } else {
      widget.controller.addHymn(nextHymn);
    }

    Navigator.of(context).pop();
  }

  void _handleValidationFailure() {
    final _InvalidFieldTarget? firstInvalid = _findFirstInvalidField();
    if (firstInvalid != null) {
      final BuildContext? fieldContext = firstInvalid.key.currentContext;
      if (fieldContext != null) {
        unawaited(
          Scrollable.ensureVisible(
            fieldContext,
            duration: const Duration(milliseconds: 250),
            alignment: 0.15,
          ),
        );
      } else if (_scrollController.hasClients) {
        unawaited(
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          ),
        );
      }
      _showFeedback(firstInvalid.snackBarMessage);
      return;
    }

    if (_scrollController.hasClients) {
      unawaited(
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    }
    _showFeedback('Please fix the highlighted fields before saving.');
  }

  _InvalidFieldTarget? _findFirstInvalidField() {
    final String? numberError = _validateNumber(_numberController.text);
    if (numberError != null) {
      return _InvalidFieldTarget(_numberFieldKey, numberError);
    }
    if (_validateRequired(_titleController.text, 'Hymn Title') != null) {
      return _InvalidFieldTarget(
        _titleFieldKey,
        'Please enter a Hymn Title before saving',
      );
    }
    if (_validateTempo(_tempoController.text) != null) {
      return _InvalidFieldTarget(
        _tempoFieldKey,
        'Please enter a valid Tempo (20–260 BPM)',
      );
    }
    if (_validateRequired(_beatsController.text, 'Beats') != null) {
      return _InvalidFieldTarget(
        _beatsFieldKey,
        'Please enter Beats (e.g. 4/4) before saving',
      );
    }
    if (_validateRequired(_countsController.text, 'Counts') != null) {
      return _InvalidFieldTarget(
        _countsFieldKey,
        'Please enter Counts before saving',
      );
    }
    if (_validateRequired(_keyController.text, 'Musical key') != null) {
      return _InvalidFieldTarget(
        _keyFieldKey,
        'Please enter a Musical Key before saving',
      );
    }
    if (_validateVerses(_versesController.text) != null) {
      return _InvalidFieldTarget(
        _versesFieldKey,
        'Please enter or scan at least one lyric line',
      );
    }
    return null;
  }

  _ResolvedHymnNumber _resolveNumberAndCode(String rawInput) {
    final String trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      final Hymn? existing = widget.existingHymn;
      if (existing != null) {
        return _ResolvedHymnNumber(existing.number, null);
      }
      return _ResolvedHymnNumber(_nextAvailableNumber(), null);
    }

    final int? exactInt = int.tryParse(trimmed);
    if (exactInt != null && exactInt > 0) {
      return _ResolvedHymnNumber(exactInt, null);
    }

    final RegExpMatch? digitsMatch = RegExp(r'\d+').firstMatch(trimmed);
    final int? extractedDigits = digitsMatch == null
        ? null
        : int.tryParse(digitsMatch.group(0)!);
    final int sortNumber =
        (extractedDigits != null && extractedDigits > 0)
        ? extractedDigits
        : _nextAvailableNumber();
    return _ResolvedHymnNumber(sortNumber, trimmed);
  }

  int _nextAvailableNumber() {
    int maxNum = 0;
    for (final Hymn item in widget.controller.hymns) {
      if (item.number > maxNum) {
        maxNum = item.number;
      }
    }
    return maxNum + 1;
  }

  String? _validateNumber(String? value) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final bool duplicate = widget.controller.hymns.any(
      (Hymn item) =>
          item.displayNumber.toLowerCase() == trimmed.toLowerCase() &&
          item.id != widget.existingHymn?.id,
    );
    if (duplicate) {
      return 'Hymn #$trimmed already exists';
    }
    return null;
  }

  String? _validateRequired(String? value, String fieldLabel) {
    if ((value?.trim() ?? '').isEmpty) {
      return '$fieldLabel is required';
    }
    return null;
  }

  String? _validateTempo(String? value) {
    final int? parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < 20 || parsed > 260) {
      return 'Enter 20–260 BPM';
    }
    return null;
  }

  String? _validateVerses(String? value) {
    if (parseHymnVerses(value ?? '').isEmpty) {
      return 'Enter at least one lyric line';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Edit Hymn #${widget.existingHymn!.displayNumber}'
              : 'New Hymn',
          style: textTheme.titleLarge,
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              key: const Key('appbar_save_hymn_button'),
              onPressed: _isSaving ? null : _save,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _dismissKeyboard,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Hymn Metadata', style: textTheme.titleMedium),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                flex: 2,
                                child: Container(
                                  key: _numberFieldKey,
                                  child: TextFormField(
                                    key: const Key('editor_number_field'),
                                    controller: _numberController,
                                    keyboardType: TextInputType.text,
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Number (Opt.)',
                                      hintText: '42, 105A',
                                    ),
                                    validator: _validateNumber,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 3,
                                child: DropdownButtonFormField<HymnCategory>(
                                  key: const Key('editor_category_field'),
                                  initialValue: _selectedCategory,
                                  decoration: const InputDecoration(
                                    labelText: 'Category',
                                  ),
                                  items: HymnCategory.values
                                      .map(
                                        (HymnCategory category) =>
                                            DropdownMenuItem<HymnCategory>(
                                              value: category,
                                              child: Text(category.label),
                                            ),
                                      )
                                      .toList(growable: false),
                                  onChanged: (HymnCategory? next) {
                                    if (next != null) {
                                      setState(() {
                                        _selectedCategory = next;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            key: _titleFieldKey,
                            child: TextFormField(
                              key: const Key('editor_title_field'),
                              controller: _titleController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Hymn Title',
                                hintText: 'e.g. Come, Thou Fount of Every Blessing',
                              ),
                              validator: (String? value) =>
                                  _validateRequired(value, 'Hymn Title'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('editor_author_field'),
                            controller: _authorController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Author or Tune (Optional)',
                              hintText: 'e.g. Robert Robinson · NETTLETON',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    color: colorScheme.surfaceContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.tune,
                                size: 18,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Choir Cues: Tempo, Beats, Counts & Key',
                                style: textTheme.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                child: Container(
                                  key: _tempoFieldKey,
                                  child: TextFormField(
                                    key: const Key('editor_tempo_field'),
                                    controller: _tempoController,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Tempo (BPM)',
                                      hintText: '76',
                                    ),
                                    validator: _validateTempo,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  key: _beatsFieldKey,
                                  child: TextFormField(
                                    key: const Key('editor_beats_field'),
                                    controller: _beatsController,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Beats',
                                      hintText: '4/4, 3/4, 6/8',
                                    ),
                                    validator: (String? value) =>
                                        _validateRequired(value, 'Beats'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                flex: 3,
                                child: Container(
                                  key: _countsFieldKey,
                                  child: TextFormField(
                                    key: const Key('editor_counts_field'),
                                    controller: _countsController,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Counts / Entry Cue',
                                      hintText: '4-beat count-in',
                                    ),
                                    validator: (String? value) =>
                                        _validateRequired(value, 'Counts'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: Container(
                                  key: _keyFieldKey,
                                  child: TextFormField(
                                    key: const Key('editor_key_field'),
                                    controller: _keyController,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Musical Key',
                                      hintText: 'G, D, Eb',
                                    ),
                                    validator: (String? value) =>
                                        _validateRequired(value, 'Musical key'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Lyrics & Inline Chords',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Place chords in brackets before words or syllables, e.g. [G]Come, Thou [D/F#]Fount. Separate verses with a blank line; prefix a section with "Chorus:" to highlight it.',
                            style: textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: const Key('scan_lyrics_button'),
                              onPressed: _isScanning
                                  ? null
                                  : _openScanSourceSheet,
                              icon: _isScanning
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.document_scanner_outlined,
                                      size: 18,
                                    ),
                              label: Text(
                                _isScanning
                                    ? 'Scanning hymn...'
                                    : 'Scan Lyrics from Photo',
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: const Key('edit_chords_button'),
                              onPressed: _openChordEditor,
                              icon: const Icon(
                                Icons.music_note_outlined,
                                size: 18,
                              ),
                              label: const Text('Edit Chords'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            key: _versesFieldKey,
                            child: TextFormField(
                              key: const Key('editor_verses_field'),
                              controller: _versesController,
                              minLines: 7,
                              maxLines: 14,
                              decoration: const InputDecoration(
                                alignLabelWithHint: true,
                                hintText:
                                    'Verse 1:\n[G]Come, Thou [D]Fount of [Em]every [C]blessing,\n[G]Tune my [D]heart to sing Thy [G]grace.',
                              ),
                              validator: _validateVerses,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: ElevatedButton.icon(
              key: const Key('save_hymn_button'),
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_isEditing ? 'Save Changes' : 'Add Hymn'),
            ),
          ),
        ),
      ),
    );
  }
}

/// Formats [verses] into editable plain text preserving section headings.
String formatHymnVerses(List<HymnVerse> verses) {
  return verses
      .map(
        (HymnVerse verse) => '${verse.label}:\n${verse.lines.join('\n')}',
      )
      .join('\n\n');
}

/// Parses multi-line editor [input] into immutable [HymnVerse] blocks.
List<HymnVerse> parseHymnVerses(String input) => parseHymnSections(input);

enum _OcrMergeAction { append, replace }

@immutable
final class _ResolvedHymnNumber {
  const _ResolvedHymnNumber(this.number, this.code);

  final int number;
  final String? code;
}

@immutable
final class _InvalidFieldTarget {
  const _InvalidFieldTarget(this.key, this.snackBarMessage);

  final GlobalKey key;
  final String snackBarMessage;
}
