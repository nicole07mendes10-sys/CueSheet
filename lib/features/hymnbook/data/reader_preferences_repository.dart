import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/json_parsing.dart';

/// Immutable auto-scroll speed preset for `HymnReaderScreen`.
@immutable
final class AutoScrollSpeedPreset {
  /// Creates an [AutoScrollSpeedPreset].
  const AutoScrollSpeedPreset({
    required this.level,
    required this.label,
    required this.shortLabel,
    required this.pixelsPerSecond,
  });

  /// Preset index (`0..3`).
  final int level;

  /// Full preset display label (`Slow`, `Medium`, `Fast`, `Faster`).
  final String label;

  /// Compact button label (`Slow`, `Med`, `Fast`, `Faster`).
  final String shortLabel;

  /// Scroll velocity in logical pixels per second.
  final double pixelsPerSecond;
}

/// Persisted choir music-stand reading preferences (`fontScale` and scroll speed).
@immutable
final class ReaderPreferences {
  /// Creates immutable [ReaderPreferences] clamped to valid reader bounds.
  ReaderPreferences({
    double fontScale = defaultFontScale,
    int autoScrollSpeedLevel = defaultSpeedLevel,
  }) : fontScale = clampFontScale(fontScale),
       autoScrollSpeedLevel = clampSpeedLevel(autoScrollSpeedLevel);

  /// Minimum supported text scale factor (`85%`).
  static const double minFontScale = 0.85;

  /// Maximum supported text scale factor (`150%`).
  static const double maxFontScale = 1.50;

  /// Step size applied per `A-` / `A+` tap (`10%`).
  static const double fontScaleStep = 0.10;

  /// Default text scale factor (`100%`).
  static const double defaultFontScale = 1.0;

  /// Default auto-scroll speed preset index (`Medium`).
  static const int defaultSpeedLevel = 1;

  /// Ordered auto-scroll speed presets (`Slow`, `Medium`, `Fast`, `Faster`).
  static const List<AutoScrollSpeedPreset> speedPresets =
      <AutoScrollSpeedPreset>[
        AutoScrollSpeedPreset(
          level: 0,
          label: 'Slow',
          shortLabel: 'Slow',
          pixelsPerSecond: 16,
        ),
        AutoScrollSpeedPreset(
          level: 1,
          label: 'Medium',
          shortLabel: 'Med',
          pixelsPerSecond: 28,
        ),
        AutoScrollSpeedPreset(
          level: 2,
          label: 'Fast',
          shortLabel: 'Fast',
          pixelsPerSecond: 44,
        ),
        AutoScrollSpeedPreset(
          level: 3,
          label: 'Faster',
          shortLabel: 'Faster',
          pixelsPerSecond: 64,
        ),
      ];

  /// Saved lyric and chord text scale factor (`0.85..1.50`).
  final double fontScale;

  /// Saved auto-scroll speed preset index (`0..3`).
  final int autoScrollSpeedLevel;

  /// Active auto-scroll preset corresponding to [autoScrollSpeedLevel].
  AutoScrollSpeedPreset get speedPreset => speedPresets[autoScrollSpeedLevel];

  /// Percentage readout for [fontScale] (e.g., `100` for `1.0`).
  int get fontPercentage => (fontScale * 100).round();

  /// Whether [fontScale] can be decreased further.
  bool get canDecreaseFont => fontScale > minFontScale + 0.001;

  /// Whether [fontScale] can be increased further.
  bool get canIncreaseFont => fontScale < maxFontScale - 0.001;

  /// Clamps and rounds [value] cleanly to 2 decimal places within `[0.85, 1.50]`.
  static double clampFontScale(double value) {
    final double clamped = value.clamp(minFontScale, maxFontScale);
    return (clamped * 100).round() / 100.0;
  }

  /// Clamps [level] within valid speed preset indices (`0..3`).
  static int clampSpeedLevel(int level) {
    return level.clamp(0, speedPresets.length - 1);
  }

  /// Returns a copy with [fontScale] stepped by [deltaSteps] (`-1` or `+1`).
  ReaderPreferences stepFontScale(int deltaSteps) {
    return ReaderPreferences(
      fontScale: fontScale + (deltaSteps * fontScaleStep),
      autoScrollSpeedLevel: autoScrollSpeedLevel,
    );
  }

  /// Returns a copy cycling cleanly to the next auto-scroll speed preset.
  ReaderPreferences cycleSpeedLevel() {
    final int nextLevel = (autoScrollSpeedLevel + 1) % speedPresets.length;
    return ReaderPreferences(
      fontScale: fontScale,
      autoScrollSpeedLevel: nextLevel,
    );
  }

  /// Serializes preferences to strictly typed JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'fontScale': fontScale,
    'autoScrollSpeedLevel': autoScrollSpeedLevel,
  };

  /// Reconstructs [ReaderPreferences] from strictly typed JSON.
  factory ReaderPreferences.fromJson(Map<String, Object?> json) {
    final Object? rawScale = json['fontScale'];
    final double parsedScale = rawScale is num
        ? rawScale.toDouble()
        : defaultFontScale;
    final int parsedSpeed =
        JsonParsing.readOptionalInt(json, 'autoScrollSpeedLevel') ??
        defaultSpeedLevel;
    return ReaderPreferences(
      fontScale: parsedScale,
      autoScrollSpeedLevel: parsedSpeed,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ReaderPreferences &&
            other.fontScale == fontScale &&
            other.autoScrollSpeedLevel == autoScrollSpeedLevel;
  }

  @override
  int get hashCode => Object.hash(fontScale, autoScrollSpeedLevel);
}

/// Persistence contract for music-stand reading preferences.
abstract interface class ReaderPreferencesRepository {
  /// Loads saved preferences, falling back to defaults when unavailable.
  Future<ReaderPreferences> load();

  /// Persists [preferences] to storage.
  Future<void> save(ReaderPreferences preferences);
}

/// Offline JSON-file [ReaderPreferencesRepository] storing preferences in
/// `cuesheet_reader_prefs.json` beside the app documents catalog files.
class LocalJsonReaderPreferencesRepository
    implements ReaderPreferencesRepository {
  /// Creates a [LocalJsonReaderPreferencesRepository].
  LocalJsonReaderPreferencesRepository({this._directoryProvider});

  static const String _fileName = 'cuesheet_reader_prefs.json';
  final Future<Directory> Function()? _directoryProvider;

  @override
  Future<ReaderPreferences> load() async {
    try {
      final Directory dir = await _resolveDirectory();
      final File file = File('${dir.path}/$_fileName');
      if (!await file.exists()) {
        return ReaderPreferences();
      }
      final String raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return ReaderPreferences();
      }
      final Object? decoded = jsonDecode(raw);
      return ReaderPreferences.fromJson(
        JsonParsing.asObjectMap(decoded, 'ReaderPreferences'),
      );
    } on MissingPluginException {
      return ReaderPreferences();
    } on FormatException {
      return ReaderPreferences();
    } on FileSystemException {
      return ReaderPreferences();
    } on Object {
      return ReaderPreferences();
    }
  }

  @override
  Future<void> save(ReaderPreferences preferences) async {
    try {
      final Directory dir = await _resolveDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final File file = File('${dir.path}/$_fileName');
      final File tempFile = File('${dir.path}/$_fileName.tmp');
      await tempFile.writeAsString(
        jsonEncode(preferences.toJson()),
        flush: true,
      );
      if (await file.exists()) {
        await file.delete();
      }
      await tempFile.rename(file.path);
    } on MissingPluginException {
      // Ignore in widget tests without path_provider method channel.
    } on FileSystemException {
      // Ignore transient disk write errors so UI stays responsive.
    }
  }

  Future<Directory> _resolveDirectory() {
    if (_directoryProvider != null) {
      return _directoryProvider();
    }
    return getApplicationDocumentsDirectory();
  }
}

/// Pure in-memory [ReaderPreferencesRepository] for deterministic widget tests.
class InMemoryReaderPreferencesRepository
    implements ReaderPreferencesRepository {
  /// Creates an [InMemoryReaderPreferencesRepository].
  InMemoryReaderPreferencesRepository({ReaderPreferences? initialPreferences})
    : _preferences = initialPreferences ?? ReaderPreferences();

  ReaderPreferences _preferences;

  @override
  Future<ReaderPreferences> load() async => _preferences;

  @override
  Future<void> save(ReaderPreferences preferences) async {
    _preferences = preferences;
  }
}
