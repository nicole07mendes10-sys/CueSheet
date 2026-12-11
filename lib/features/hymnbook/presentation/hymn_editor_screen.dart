import 'package:material_ui/material_ui.dart';

import '../application/hymnbook_controller.dart';
import '../domain/hymn.dart';

/// Admin form screen for creating a new [Hymn] or editing an existing one.
class HymnEditorScreen extends StatefulWidget {
  /// Creates a [HymnEditorScreen]. When [existingHymn] is `null`, the screen
  /// operates in create mode.
  const HymnEditorScreen({
    super.key,
    required this.controller,
    this.existingHymn,
  });

  /// Live hymnbook state controller.
  final HymnbookController controller;

  /// Hymn to edit, or `null` when creating a new hymn.
  final Hymn? existingHymn;

  @override
  State<HymnEditorScreen> createState() => _HymnEditorScreenState();
}

class _HymnEditorScreenState extends State<HymnEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _numberController;
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _keyController;
  late final TextEditingController _tempoController;
  late final TextEditingController _beatsController;
  late final TextEditingController _countsController;
  late final TextEditingController _versesController;
  late HymnCategory _selectedCategory;

  bool get _isEditing => widget.existingHymn != null;

  @override
  void initState() {
    super.initState();
    final Hymn? hymn = widget.existingHymn;
    _numberController = TextEditingController(
      text: hymn == null ? '' : '${hymn.number}',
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

  void _save() {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final int number = int.parse(_numberController.text.trim());
    final int tempoBpm = int.parse(_tempoController.text.trim());
    final List<HymnVerse> parsedVerses = parseHymnVerses(
      _versesController.text,
    );

    final Hymn? existing = widget.existingHymn;
    final Hymn nextHymn = Hymn(
      id: existing?.id ?? 'hymn-$number-${DateTime.now().microsecondsSinceEpoch}',
      number: number,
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

  String? _validateNumber(String? value) {
    final String trimmed = value?.trim() ?? '';
    final int? parsed = int.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid hymn number';
    }
    final bool duplicate = widget.controller.hymns.any(
      (Hymn item) =>
          item.number == parsed && item.id != widget.existingHymn?.id,
    );
    if (duplicate) {
      return 'Hymn #$parsed already exists';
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

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _dismissKeyboard,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isEditing ? 'Edit Hymn #${widget.existingHymn!.number}' : 'New Hymn',
            style: textTheme.titleLarge,
          ),
          actions: <Widget>[
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                onPressed: _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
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
                          SizedBox(
                            width: 108,
                            child: TextFormField(
                              key: const Key('editor_number_field'),
                              controller: _numberController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Number',
                                hintText: '105',
                              ),
                              validator: _validateNumber,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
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
                      TextFormField(
                        key: const Key('editor_title_field'),
                        controller: _titleController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Hymn Title',
                          hintText: 'e.g. Come, Thou Fount of Every Blessing',
                        ),
                        validator: (String? value) =>
                            _validateRequired(value, 'Title'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('editor_author_field'),
                        controller: _authorController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Author or Tune',
                          hintText: 'e.g. Robert Robinson · NETTLETON',
                        ),
                        validator: (String? value) =>
                            _validateRequired(value, 'Author or tune'),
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
                            child: TextFormField(
                              key: const Key('editor_tempo_field'),
                              controller: _tempoController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Tempo (BPM)',
                                hintText: '76',
                              ),
                              validator: _validateTempo,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              key: const Key('editor_beats_field'),
                              controller: _beatsController,
                              decoration: const InputDecoration(
                                labelText: 'Beats',
                                hintText: '4/4, 3/4, 6/8',
                              ),
                              validator: (String? value) =>
                                  _validateRequired(value, 'Beats'),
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
                            child: TextFormField(
                              key: const Key('editor_counts_field'),
                              controller: _countsController,
                              decoration: const InputDecoration(
                                labelText: 'Counts / Entry Cue',
                                hintText: '4-beat count-in',
                              ),
                              validator: (String? value) =>
                                  _validateRequired(value, 'Counts'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              key: const Key('editor_key_field'),
                              controller: _keyController,
                              decoration: const InputDecoration(
                                labelText: 'Musical Key',
                                hintText: 'G, D, Eb',
                              ),
                              validator: (String? value) =>
                                  _validateRequired(value, 'Musical key'),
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
                      const SizedBox(height: 12),
                      TextFormField(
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                key: const Key('save_hymn_button'),
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: Text(_isEditing ? 'Save Changes' : 'Add Hymn'),
              ),
              ],
            ),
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
List<HymnVerse> parseHymnVerses(String input) {
  final String normalized = input.replaceAll('\r\n', '\n').trim();
  if (normalized.isEmpty) {
    return const <HymnVerse>[];
  }

  final List<String> blocks = normalized.split(RegExp(r'\n\s*\n'));
  final List<HymnVerse> parsed = <HymnVerse>[];
  int verseCounter = 1;

  for (final String rawBlock in blocks) {
    final List<String> rawLines = rawBlock
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList(growable: false);

    if (rawLines.isEmpty) {
      continue;
    }

    String label = 'Verse $verseCounter';
    List<String> lyricLines = rawLines;

    final String firstLine = rawLines.first;
    if (firstLine.endsWith(':') && firstLine.length > 1) {
      label = firstLine.substring(0, firstLine.length - 1).trim();
      lyricLines = rawLines.sublist(1);
    } else {
      verseCounter++;
    }

    if (lyricLines.isEmpty) {
      continue;
    }

    final bool isChorus = label.toLowerCase().contains('chorus');
    parsed.add(
      HymnVerse(label: label, lines: lyricLines, isChorus: isChorus),
    );
  }

  return parsed;
}
