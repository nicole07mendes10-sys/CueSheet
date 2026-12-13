import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/json_parsing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/hymn_audio_service.dart';
import '../../domain/hymn.dart';

/// Inline card displaying attached reference audio clips (`X / 5`), storage
/// usage, playback controls, and Admin add/remove actions.
class ReferenceAudiosCard extends StatelessWidget {
  /// Creates a [ReferenceAudiosCard].
  const ReferenceAudiosCard({
    super.key,
    required this.hymn,
    required this.isAdminMode,
    required this.playerService,
    required this.onAddTrack,
    required this.onRemoveTrack,
    required this.onPlaceholderTap,
  });

  /// Hymn whose tracks are displayed.
  final Hymn hymn;

  /// Whether Admin add/remove controls are visible.
  final bool isAdminMode;

  /// Active playback controller for this reader screen.
  final HymnAudioPlayerService playerService;

  /// Opens the Admin audio upload sheet.
  final VoidCallback onAddTrack;

  /// Removes a track by ID (and deletes its local file from disk).
  final ValueChanged<String> onRemoveTrack;

  /// Called when the user taps play on a non-playable seed placeholder track.
  final VoidCallback onPlaceholderTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final int trackCount = hymn.audioTracks.length;
    final bool atLimit = !hymn.canAddAudioTrack;
    final int localBytes = hymn.totalLocalAudioBytes;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListenableBuilder(
          listenable: playerService,
          builder: (BuildContext context, Widget? child) {
            final String? playerError = playerService.errorMessage;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.headphones_outlined,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Reference Audios ($trackCount / ${Hymn.maxAudioTracks})',
                        style: textTheme.titleMedium,
                      ),
                    ),
                    if (localBytes > 0)
                      Container(
                        key: const Key('hymn_audio_storage_summary'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Text(
                          '${JsonParsing.formatByteSize(localBytes)} on device',
                          style: textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
                if (atLimit) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'Max 5 audio clips reached',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                ],
                if (playerError != null && playerError.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    playerError,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                if (hymn.audioTracks.isEmpty)
                  Text(
                    isAdminMode
                        ? 'No reference clips attached yet. Add up to ${Hymn.maxAudioTracks} lightweight .m4a or .mp3 clips below (max 10 MB each).'
                        : 'No reference audio clips attached for this hymn yet.',
                    style: textTheme.bodySmall,
                  )
                else
                  ...hymn.audioTracks.map(
                    (HymnAudioTrack track) => _AudioTrackTile(
                      track: track,
                      isAdminMode: isAdminMode,
                      playerService: playerService,
                      onRemove: () => onRemoveTrack(track.id),
                      onPlaceholderTap: onPlaceholderTap,
                    ),
                  ),
                if (isAdminMode) ...<Widget>[
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('add_audio_track_button'),
                      onPressed: atLimit ? null : onAddTrack,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(
                        atLimit
                            ? 'Max 5 audio clips reached'
                            : 'Add Audio Track',
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AudioTrackTile extends StatelessWidget {
  const _AudioTrackTile({
    required this.track,
    required this.isAdminMode,
    required this.playerService,
    required this.onRemove,
    required this.onPlaceholderTap,
  });

  final HymnAudioTrack track;
  final bool isAdminMode;
  final HymnAudioPlayerService playerService;
  final VoidCallback onRemove;
  final VoidCallback onPlaceholderTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final bool isActive = playerService.activeTrackId == track.id;
    final bool isPlaying = isActive && playerService.isPlaying;
    final bool isLoading = isActive && playerService.isLoading;
    final String sizeText = track.formattedFileSize;

    final int maxMs = playerService.duration.inMilliseconds;
    final int posMs = playerService.position.inMilliseconds;
    final double sliderMax = maxMs > 0 ? maxMs.toDouble() : 1;
    final double sliderVal = posMs.clamp(0, maxMs > 0 ? maxMs : 0).toDouble();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? colorScheme.primaryContainer.withAlpha(70)
              : colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? colorScheme.primary : colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  key: Key('play_audio_${track.id}'),
                  tooltip: !track.isPlayable
                      ? 'Sample placeholder'
                      : isPlaying
                      ? 'Pause'
                      : 'Play',
                  visualDensity: VisualDensity.compact,
                  onPressed: track.isPlayable
                      ? () => unawaited(playerService.togglePlayTrack(track))
                      : onPlaceholderTap,
                  icon: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_outline,
                          size: 26,
                          color: track.isPlayable
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              track.label,
                              style: textTheme.labelLarge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: track.scope == AudioTrackScope.choirShared
                                  ? colorScheme.secondaryContainer
                                  : colorScheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              track.scopeBadgeLabel,
                              style: AppTypography.chordStyle(
                                track.scope == AudioTrackScope.choirShared
                                    ? colorScheme.onSecondaryContainer
                                    : colorScheme.onSurfaceVariant,
                              ).copyWith(fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sizeText.isEmpty
                            ? track.fileNameOrUrl
                            : '${track.fileNameOrUrl} · $sizeText',
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(track.durationLabel, style: textTheme.labelMedium),
                if (isAdminMode) ...<Widget>[
                  const SizedBox(width: 2),
                  IconButton(
                    key: Key('remove_audio_${track.id}'),
                    tooltip: 'Remove clip',
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemove,
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
            if (isActive) ...<Widget>[
              const SizedBox(height: 4),
              Row(
                children: <Widget>[
                  Text(
                    formatPlaybackDuration(playerService.position),
                    style: textTheme.labelSmall,
                  ),
                  Expanded(
                    child: Slider(
                      value: sliderVal,
                      max: sliderMax,
                      onChanged: maxMs > 0
                          ? (double nextMs) {
                              unawaited(
                                playerService.seek(
                                  Duration(milliseconds: nextMs.round()),
                                ),
                              );
                            }
                          : null,
                    ),
                  ),
                  Text(
                    formatPlaybackDuration(playerService.duration),
                    style: textTheme.labelSmall,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet allowing an Admin to label a part, choose upload scope
/// (`This Device Only` vs. `Everyone in Choir`), and pick an audio file <= 10 MB.
class AddAudioTrackSheet extends StatefulWidget {
  /// Creates an [AddAudioTrackSheet].
  const AddAudioTrackSheet({
    super.key,
    required this.hymnId,
    required this.suggestedLabel,
    required this.audioPickerService,
  });

  /// Target hymn identifier.
  final String hymnId;

  /// Initial voice part suggestion (e.g. `Full Choir`, `Soprano`).
  final String suggestedLabel;

  /// Audio picker service handling validation and local copying.
  final HymnAudioPickerService audioPickerService;

  @override
  State<AddAudioTrackSheet> createState() => _AddAudioTrackSheetState();
}

class _AddAudioTrackSheetState extends State<AddAudioTrackSheet> {
  static const List<String> _presets = <String>[
    'Full Choir',
    'Soprano',
    'Alto',
    'Tenor',
    'Bass',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController = TextEditingController(
    text: widget.suggestedLabel,
  );

  AudioTrackScope? _selectedScope;
  PickedAudioClip? _pickedClip;
  String? _validationError;
  bool _isPicking = false;
  bool _saved = false;

  @override
  void dispose() {
    _labelController.dispose();
    if (!_saved && _pickedClip != null) {
      unawaited(
        widget.audioPickerService.deleteLocalAudioFile(
          _pickedClip!.localFilePath,
        ),
      );
    }
    super.dispose();
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _pickFile() async {
    if (_isPicking) {
      return;
    }
    _dismissKeyboard();
    setState(() {
      _isPicking = true;
      _validationError = null;
    });

    final AudioPickResult? result = await widget.audioPickerService
        .pickAudioForHymn(widget.hymnId);

    if (!mounted) {
      if (result?.clip != null) {
        unawaited(
          widget.audioPickerService.deleteLocalAudioFile(
            result!.clip!.localFilePath,
          ),
        );
      }
      return;
    }

    setState(() {
      _isPicking = false;
      if (result == null) {
        return;
      }
      if (!result.isSuccess) {
        _validationError = result.errorMessage;
        return;
      }
      final PickedAudioClip? previous = _pickedClip;
      if (previous != null) {
        unawaited(
          widget.audioPickerService.deleteLocalAudioFile(
            previous.localFilePath,
          ),
        );
      }
      _pickedClip = result.clip;
    });
  }

  void _submit() {
    final bool formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid) {
      return;
    }
    if (_selectedScope == null) {
      setState(() {
        _validationError = 'Please choose where to save this audio clip.';
      });
      return;
    }
    if (_pickedClip == null) {
      setState(() {
        _validationError = 'Please choose a lightweight .m4a or .mp3 file.';
      });
      return;
    }

    final AudioTrackScope scope = _selectedScope!;
    final PickedAudioClip clip = _pickedClip!;
    _saved = true;

    Navigator.of(context).pop(
      HymnAudioTrack(
        id: 'track-${DateTime.now().microsecondsSinceEpoch}',
        label: _labelController.text.trim(),
        fileNameOrUrl: clip.fileName,
        durationLabel: clip.durationLabel,
        scope: scope,
        syncStatus: scope == AudioTrackScope.choirShared
            ? AudioSyncStatus.pendingSync
            : AudioSyncStatus.localOnly,
        localFilePath: clip.localFilePath,
        fileSizeBytes: clip.fileSizeBytes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _dismissKeyboard,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(20, 18, 20, 24 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Add Reference Audio', style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Choose compressed .m4a or .mp3 clips (max 10 MB per track).',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Text('1. Voice Part or Label', style: textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _presets
                    .map(
                      (String preset) => ChoiceChip(
                        label: Text(preset),
                        selected: _labelController.text.trim() == preset,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (bool _) {
                          setState(() {
                            _labelController.text = preset;
                          });
                        },
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('audio_label_field'),
                controller: _labelController,
                decoration: const InputDecoration(
                  labelText: 'Track Label',
                  hintText: 'Full Choir, Soprano, Custom...',
                ),
                validator: (String? value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Track label is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Text('2. Upload Destination', style: textTheme.labelLarge),
              const SizedBox(height: 8),
              _ScopeChoiceCard(
                key: const Key('scope_local_only'),
                scope: AudioTrackScope.localOnly,
                icon: Icons.smartphone_outlined,
                selected: _selectedScope == AudioTrackScope.localOnly,
                onTap: () {
                  setState(() {
                    _selectedScope = AudioTrackScope.localOnly;
                    _validationError = null;
                  });
                },
              ),
              const SizedBox(height: 8),
              _ScopeChoiceCard(
                key: const Key('scope_choir_shared'),
                scope: AudioTrackScope.choirShared,
                icon: Icons.groups_outlined,
                selected: _selectedScope == AudioTrackScope.choirShared,
                onTap: () {
                  setState(() {
                    _selectedScope = AudioTrackScope.choirShared;
                    _validationError = null;
                  });
                },
              ),
              const SizedBox(height: 14),
              Text('3. Audio File', style: textTheme.labelLarge),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('choose_audio_file_button'),
                onPressed: _isPicking ? null : _pickFile,
                icon: _isPicking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.audio_file_outlined, size: 18),
                label: Text(
                  _isPicking
                      ? 'Copying audio...'
                      : _pickedClip == null
                      ? 'Choose Audio File'
                      : 'Change Audio File',
                ),
              ),
              if (_pickedClip != null) ...<Widget>[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_pickedClip!.fileName} · ${_pickedClip!.formattedSize} · ${_pickedClip!.durationLabel}',
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_validationError != null) ...<Widget>[
                const SizedBox(height: 8),
                Container(
                  key: const Key('audio_pick_error'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _validationError!,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: const Key('confirm_add_audio_button'),
                onPressed: _submit,
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Attach Audio Clip'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScopeChoiceCard extends StatelessWidget {
  const _ScopeChoiceCard({
    super.key,
    required this.scope,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final AudioTrackScope scope;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primaryContainer.withAlpha(90)
              : colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              icon,
              size: 20,
              color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(scope.title, style: textTheme.labelLarge),
                  const SizedBox(height: 2),
                  Text(scope.description, style: textTheme.bodySmall),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
