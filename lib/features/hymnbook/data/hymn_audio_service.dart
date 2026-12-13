import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/json_parsing.dart';
import '../domain/hymn.dart';

/// Resolves a persisted [storedPath] (either a portable relative path such as
/// `audio/<filename>.m4a` or a legacy absolute path whose iOS container UUID
/// may have rotated) to a concrete path inside the current Documents directory.
Future<String> resolveAudioFilePath(
  String storedPath, {
  Future<Directory> Function()? directoryProvider,
}) async {
  final String trimmed = storedPath.trim();
  if (trimmed.isEmpty) {
    return '';
  }

  final Directory docsDir = directoryProvider != null
      ? await directoryProvider()
      : await getApplicationDocumentsDirectory();
  final String normalized = trimmed.replaceAll('\\', '/');
  final bool isAbsolute =
      normalized.startsWith('/') || RegExp(r'^[A-Za-z]:/').hasMatch(normalized);

  if (!isAbsolute) {
    final String relativePath = normalized.startsWith('./')
        ? normalized.substring(2)
        : normalized;
    return '${docsDir.path}/$relativePath';
  }

  // Keep valid existing absolute paths (e.g. unchanged desktop/Android paths),
  // unless an iOS container UUID rotation invalidated the legacy absolute path.
  if (await File(trimmed).exists()) {
    return trimmed;
  }

  const String audioSegment = '/audio/';
  final int audioIdx = normalized.lastIndexOf(audioSegment);
  if (audioIdx != -1) {
    final String relativeAfterAudio = normalized.substring(
      audioIdx + audioSegment.length,
    );
    if (relativeAfterAudio.isNotEmpty) {
      return '${docsDir.path}/audio/$relativeAfterAudio';
    }
  }

  final int lastSlash = normalized.lastIndexOf('/');
  final String baseName = lastSlash == -1
      ? normalized
      : normalized.substring(lastSlash + 1);
  if (baseName.isEmpty) {
    return trimmed;
  }
  return '${docsDir.path}/audio/$baseName';
}

/// Allowed lightweight audio extensions for CueSheet reference clips.
const List<String> allowedAudioExtensions = <String>[
  'm4a',
  'mp3',
  'aac',
  'ogg',
  'wav',
];

/// Metadata for an audio file copied into CueSheet's persistent `audio/` folder.
@immutable
final class PickedAudioClip {
  /// Creates an immutable [PickedAudioClip].
  const PickedAudioClip({
    required this.fileName,
    required this.localFilePath,
    required this.fileSizeBytes,
    required this.durationLabel,
  });

  /// Original user-facing file name.
  final String fileName;

  /// App-managed persistent file path inside `<documents>/audio/`.
  final String localFilePath;

  /// Exact byte size on disk.
  final int fileSizeBytes;

  /// Formatted duration label (e.g. `2:45` or `Audio`).
  final String durationLabel;

  /// Human-readable size label (e.g. `2.4 MB`).
  String get formattedSize => JsonParsing.formatByteSize(fileSizeBytes);
}

/// Outcome returned by [HymnAudioPickerService.pickAudioForHymn].
@immutable
final class AudioPickResult {
  /// Creates a successful [AudioPickResult].
  const AudioPickResult.success(PickedAudioClip this.clip)
    : errorMessage = null,
      isTooLarge = false;

  /// Creates an error [AudioPickResult].
  const AudioPickResult.error(this.errorMessage, {this.isTooLarge = false})
    : clip = null;

  /// Copied audio clip metadata when selection succeeded.
  final PickedAudioClip? clip;

  /// User-facing validation or system error message.
  final String? errorMessage;

  /// Whether selection failed due to exceeding [HymnAudioTrack.maxFileSizeBytes].
  final bool isTooLarge;

  /// Whether a valid clip was copied and is ready to attach.
  bool get isSuccess => clip != null;
}

/// Abstraction for selecting, validating, copying, and deleting local audio clips.
abstract interface class HymnAudioPickerService {
  /// Prompts the user to pick an audio file for [hymnId], validates its size
  /// against [HymnAudioTrack.maxFileSizeBytes], and copies it into persistent
  /// app storage. Returns `null` silently if the user cancels.
  Future<AudioPickResult?> pickAudioForHymn(String hymnId);

  /// Deletes a locally managed audio file at [localFilePath] if it exists.
  Future<void> deleteLocalAudioFile(String localFilePath);
}

/// Lightweight descriptor returned by a file chooser before copying to disk.
@immutable
final class SelectedAudioFile {
  /// Creates an immutable [SelectedAudioFile].
  const SelectedAudioFile({
    required this.name,
    required this.path,
    this.sizeBytes,
  });

  /// Original file name including extension.
  final String name;

  /// Source file path on disk.
  final String path;

  /// Optional pre-reported byte length.
  final int? sizeBytes;
}

/// Concrete [HymnAudioPickerService] backed by `file_picker` and `path_provider`.
class LocalHymnAudioPickerService implements HymnAudioPickerService {
  /// Creates a [LocalHymnAudioPickerService] with optional test overrides.
  LocalHymnAudioPickerService({
    this._directoryProvider,
    this._fileChooser,
    this._durationProber,
  });

  final Future<Directory> Function()? _directoryProvider;
  final Future<SelectedAudioFile?> Function()? _fileChooser;
  final Future<Duration?> Function(String path)? _durationProber;

  @override
  Future<AudioPickResult?> pickAudioForHymn(String hymnId) async {
    if (kIsWeb && _fileChooser == null) {
      return const AudioPickResult.error(
        'Local audio file storage is not supported on web.',
      );
    }

    try {
      final SelectedAudioFile? picked = _fileChooser != null
          ? await _fileChooser()
          : await _pickWithFilePicker();

      if (picked == null) {
        return null;
      }

      if (picked.path.isEmpty) {
        return const AudioPickResult.error(
          'Selected file does not have a readable local path.',
        );
      }

      final File sourceFile = File(picked.path);
      if (!await sourceFile.exists()) {
        return const AudioPickResult.error(
          'Selected audio file could not be found on device.',
        );
      }

      final int byteLength =
          (picked.sizeBytes != null && picked.sizeBytes! > 0)
          ? picked.sizeBytes!
          : await sourceFile.length();
      if (byteLength > HymnAudioTrack.maxFileSizeBytes) {
        final String sizeText = JsonParsing.formatByteSize(byteLength);
        return AudioPickResult.error(
          'File is $sizeText, which exceeds the 10 MB limit. Please choose a compressed .m4a or .mp3 clip so choir phones stay light on storage.',
          isTooLarge: true,
        );
      }

      final Directory docsDir = _directoryProvider != null
          ? await _directoryProvider()
          : await getApplicationDocumentsDirectory();
      final Directory audioDir = Directory('${docsDir.path}/audio');
      if (!await audioDir.exists()) {
        await audioDir.create(recursive: true);
      }

      final String safeName = _sanitizeFileName(
        picked.name,
        fallbackPath: picked.path,
      );
      final String safeHymnPrefix = hymnId.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );
      final String relativePath =
          'audio/${safeHymnPrefix}_${DateTime.now().microsecondsSinceEpoch}_$safeName';
      final String targetPath = '${docsDir.path}/$relativePath';
      final File copiedFile = await sourceFile.copy(targetPath);

      if (!await copiedFile.exists()) {
        return const AudioPickResult.error(
          'Could not verify the copied audio file on this device.',
        );
      }
      final int copiedBytes = await copiedFile.length();
      if (copiedBytes <= 0) {
        await deleteLocalAudioFile(relativePath);
        return const AudioPickResult.error(
          'The selected audio file appears to be empty (0 bytes).',
        );
      }

      final Duration? probedDuration = await _probeDuration(targetPath);
      final String durationLabel = probedDuration == null
          ? 'Audio'
          : formatPlaybackDuration(probedDuration);

      return AudioPickResult.success(
        PickedAudioClip(
          fileName: picked.name,
          localFilePath: relativePath,
          fileSizeBytes: copiedBytes,
          durationLabel: durationLabel,
        ),
      );
    } on PlatformException catch (error) {
      return AudioPickResult.error(
        error.message ?? 'Could not access device files for audio selection.',
      );
    } on FileSystemException catch (error) {
      return AudioPickResult.error('Could not save audio file: ${error.message}');
    } on Object {
      return const AudioPickResult.error(
        'Unexpected error while preparing the selected audio file.',
      );
    }
  }

  @override
  Future<void> deleteLocalAudioFile(String localFilePath) async {
    try {
      final String resolvedPath = await resolveAudioFilePath(
        localFilePath,
        directoryProvider: _directoryProvider,
      );
      if (resolvedPath.isEmpty) {
        return;
      }
      final File file = File(resolvedPath);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Ignore cleanup errors so UI interactions stay responsive.
    }
  }

  Future<SelectedAudioFile?> _pickWithFilePicker() async {
    final PlatformFile? file = await FilePicker.pickFile(
      dialogTitle: 'Choose Audio (.m4a or .mp3 recommended)',
      type: FileType.custom,
      allowedExtensions: allowedAudioExtensions,
    );
    if (file == null) {
      return null;
    }
    final int? reportedSize = file.lengthSync() ?? await file.length();
    return SelectedAudioFile(
      name: file.name,
      path: file.path ?? '',
      sizeBytes: reportedSize,
    );
  }

  Future<Duration?> _probeDuration(String filePath) async {
    if (_durationProber != null) {
      return _durationProber(filePath);
    }
    final AudioPlayer probePlayer = AudioPlayer();
    try {
      return await probePlayer.setAudioSource(
        AudioSource.file(filePath),
        preload: true,
      );
    } on Object {
      return null;
    } finally {
      await probePlayer.dispose();
    }
  }

  String _sanitizeFileName(String rawName, {String fallbackPath = ''}) {
    final String extension = _resolveLowercaseExtension(
      rawName,
      fallbackPath: fallbackPath,
    );
    final int lastDot = rawName.lastIndexOf('.');
    final String rawStem = lastDot > 0 ? rawName.substring(0, lastDot) : rawName;
    final String cleanedStem = rawStem
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^[_-]+|[_-]+$'), '');
    final String safeStem = cleanedStem.isEmpty ? 'clip' : cleanedStem;
    return '$safeStem.$extension';
  }

  String _resolveLowercaseExtension(
    String rawName, {
    String fallbackPath = '',
  }) {
    for (final String candidate in <String>[rawName, fallbackPath]) {
      final int dotIndex = candidate.lastIndexOf('.');
      if (dotIndex != -1 && dotIndex < candidate.length - 1) {
        final String ext = candidate.substring(dotIndex + 1).toLowerCase();
        if (allowedAudioExtensions.contains(ext)) {
          return ext;
        }
      }
    }
    return 'm4a';
  }
}

/// Strictly typed audio playback controller interface for [HymnReaderScreen].
abstract class HymnAudioPlayerService extends ChangeNotifier {
  /// Identifier of the currently loaded/active [HymnAudioTrack], or `null`.
  String? get activeTrackId;

  /// Whether audio is currently playing.
  bool get isPlaying;

  /// Whether an audio source is currently loading or buffering.
  bool get isLoading;

  /// Current playback position.
  Duration get position;

  /// Total duration of the active track.
  Duration get duration;

  /// User-facing playback error message, if any.
  String? get errorMessage;

  /// Plays, pauses, or switches playback to [track].
  Future<void> togglePlayTrack(HymnAudioTrack track);

  /// Seeks to [target] within the active track.
  Future<void> seek(Duration target);

  /// Stops active playback and clears the active track.
  Future<void> stop();
}

/// `just_audio` implementation of [HymnAudioPlayerService] playing one track
/// at a time and cleaning up subscriptions on [dispose].
class JustAudioPlayerService extends HymnAudioPlayerService {
  /// Creates a [JustAudioPlayerService].
  JustAudioPlayerService({
    AudioPlayer? player,
    this._directoryProvider,
  }) : _injectedPlayer = player;

  final AudioPlayer? _injectedPlayer;
  final Future<Directory> Function()? _directoryProvider;
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;

  String? _activeTrackId;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _errorMessage;
  bool _disposed = false;

  @override
  String? get activeTrackId => _activeTrackId;

  @override
  bool get isPlaying => _isPlaying;

  @override
  bool get isLoading => _isLoading;

  @override
  Duration get position => _position;

  @override
  Duration get duration => _duration;

  @override
  String? get errorMessage => _errorMessage;

  AudioPlayer _ensurePlayer() {
    if (_player != null) {
      return _player!;
    }
    final AudioPlayer player = _injectedPlayer ?? AudioPlayer();
    _player = player;
    _stateSub = player.playerStateStream.listen(
      (PlayerState state) {
        if (_disposed) {
          return;
        }
        final bool completed =
            state.processingState == ProcessingState.completed;
        _isPlaying = state.playing && !completed;
        _isLoading =
            state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering;
        if (completed) {
          _position = _duration;
        }
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_disposed) {
          return;
        }
        if (kDebugMode) {
          debugPrint('JustAudio stream error: $error');
        }
        _resetFailedPlayback(
          'Playback interrupted ($error). Try re-attaching a .m4a or .mp3 clip.',
        );
      },
    );
    _positionSub = player.positionStream.listen((Duration nextPos) {
      if (_disposed) {
        return;
      }
      _position = nextPos;
      notifyListeners();
    });
    _durationSub = player.durationStream.listen((Duration? nextDuration) {
      if (_disposed || nextDuration == null) {
        return;
      }
      _duration = nextDuration;
      notifyListeners();
    });
    return player;
  }

  void _resetFailedPlayback(String message) {
    _activeTrackId = null;
    _isLoading = false;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _errorMessage = message;
    notifyListeners();
  }

  @override
  Future<void> togglePlayTrack(HymnAudioTrack track) async {
    if (!track.isPlayable) {
      _errorMessage =
          'This sample track is a placeholder. Attach a real .m4a or .mp3 file in Admin Mode to play audio.';
      notifyListeners();
      return;
    }

    final AudioPlayer player = _ensurePlayer();
    _errorMessage = null;

    if (_activeTrackId == track.id) {
      try {
        if (_isPlaying) {
          await player.pause();
          return;
        }
        if (player.processingState == ProcessingState.completed) {
          await player.seek(Duration.zero);
        }
        await player.play();
      } on PlayerException catch (error) {
        if (kDebugMode) {
          debugPrint(
            'JustAudio PlayerException [${error.code}]: ${error.message}',
          );
        }
        _resetFailedPlayback(
          'Unable to play "${track.fileNameOrUrl}" (${error.message ?? 'code ${error.code}'}). Try re-attaching a .m4a or .mp3 clip.',
        );
      } on PlatformException catch (error) {
        if (kDebugMode) {
          debugPrint(
            'JustAudio PlatformException [${error.code}]: ${error.message}',
          );
        }
        _resetFailedPlayback(
          'Could not play "${track.fileNameOrUrl}" (${error.message ?? error.code}).',
        );
      } on Object catch (error) {
        if (kDebugMode) {
          debugPrint('JustAudio unexpected play error: $error');
        }
        _resetFailedPlayback('Could not resume "${track.fileNameOrUrl}".');
      }
      return;
    }

    _activeTrackId = track.id;
    _isLoading = true;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    notifyListeners();

    try {
      await player.stop();
      final String? localPath = track.localFilePath;
      final String? remoteUrl = track.remoteUrl;
      Duration? loadedDuration;
      if (localPath != null && localPath.isNotEmpty) {
        final String resolvedPath = await resolveAudioFilePath(
          localPath,
          directoryProvider: _directoryProvider,
        );
        final File localFile = File(resolvedPath);
        if (resolvedPath.isEmpty || !await localFile.exists()) {
          if (kDebugMode) {
            debugPrint(
              'JustAudio missing file for "${track.fileNameOrUrl}": stored="$localPath", resolved="$resolvedPath"',
            );
          }
          _resetFailedPlayback(
            'Audio file "${track.fileNameOrUrl}" is missing from this device. Remove this slot and re-attach a .m4a or .mp3 clip.',
          );
          return;
        }
        if (await localFile.length() == 0) {
          _resetFailedPlayback(
            'Audio file "${track.fileNameOrUrl}" is empty (0 bytes) and cannot be played.',
          );
          return;
        }
        loadedDuration = await player.setAudioSource(
          AudioSource.file(resolvedPath),
          preload: true,
        );
      } else if (remoteUrl != null && remoteUrl.isNotEmpty) {
        loadedDuration = await player.setAudioSource(
          AudioSource.uri(Uri.parse(remoteUrl)),
          preload: true,
        );
      }
      if (_disposed) {
        return;
      }
      if (loadedDuration != null) {
        _duration = loadedDuration;
      }
      _isLoading = false;
      notifyListeners();
      await player.play();
    } on PlayerException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'JustAudio PlayerException [${error.code}]: ${error.message}',
        );
      }
      _resetFailedPlayback(
        'Unable to play "${track.fileNameOrUrl}" (${error.message ?? 'code ${error.code}'}). Try converting it to a standard .m4a or .mp3 file.',
      );
    } on PlatformException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'JustAudio PlatformException [${error.code}]: ${error.message} (${error.details})',
        );
      }
      _resetFailedPlayback(
        'Could not decode "${track.fileNameOrUrl}" (${error.message ?? error.code}). Please try a standard .m4a or .mp3 file.',
      );
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('JustAudio unexpected load error: $error');
      }
      _resetFailedPlayback(
        'Could not load "${track.fileNameOrUrl}". Try re-attaching a .m4a or .mp3 file.',
      );
    }
  }

  @override
  Future<void> seek(Duration target) async {
    final AudioPlayer? player = _player;
    if (player == null || _activeTrackId == null) {
      return;
    }
    await player.seek(target);
  }

  @override
  Future<void> stop() async {
    final AudioPlayer? player = _player;
    _activeTrackId = null;
    _isPlaying = false;
    _isLoading = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _errorMessage = null;
    notifyListeners();
    if (player != null) {
      await player.stop();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_stateSub?.cancel());
    unawaited(_positionSub?.cancel());
    unawaited(_durationSub?.cancel());
    final AudioPlayer? player = _player;
    if (player != null) {
      unawaited(player.dispose());
    }
    super.dispose();
  }
}

/// Formats a [Duration] as `m:ss` (or `h:mm:ss` for long tracks).
String formatPlaybackDuration(Duration value) {
  final int totalSeconds = value.inSeconds < 0 ? 0 : value.inSeconds;
  final int hours = totalSeconds ~/ 3600;
  final int minutes = (totalSeconds % 3600) ~/ 60;
  final int seconds = totalSeconds % 60;
  final String secStr = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final String minStr = minutes.toString().padLeft(2, '0');
    return '$hours:$minStr:$secStr';
  }
  return '$minutes:$secStr';
}
