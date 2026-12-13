import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'json_parsing.dart';

/// Shared strictly typed JSON-file persistence helper for feature repositories.
final class LocalJsonListStore<T> {
  /// Creates a [LocalJsonListStore] persisting items to [fileName] inside the
  /// app documents directory (or [directoryProvider] in tests).
  LocalJsonListStore({
    required this.fileName,
    required this.fromJson,
    required this.toJson,
    required this.fallbackItems,
    this._directoryProvider,
  });

  /// Target file name inside the documents directory.
  final String fileName;

  /// Decoder converting a strictly typed JSON map into [T].
  final T Function(Map<String, Object?> json) fromJson;

  /// Encoder converting [T] into a strictly typed JSON map.
  final Map<String, Object?> Function(T item) toJson;

  /// Seed items used on first launch or when persisted data is corrupted.
  final List<T> Function() fallbackItems;

  final Future<Directory> Function()? _directoryProvider;

  /// Loads persisted items, falling back to [fallbackItems] if the file does
  /// not exist, is corrupted, or cannot be accessed on the current platform.
  Future<List<T>> load() async {
    try {
      final Directory dir = await _resolveDirectory();
      final File file = File('${dir.path}/$fileName');
      if (!await file.exists()) {
        return List<T>.of(fallbackItems());
      }
      final String raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return List<T>.of(fallbackItems());
      }
      final Object? decoded = jsonDecode(raw);
      final List<Map<String, Object?>> maps = JsonParsing.readObjectMapList(
        decoded,
        fileName,
      );
      return maps.map(fromJson).toList(growable: true);
    } on MissingPluginException {
      return List<T>.of(fallbackItems());
    } on FormatException {
      return List<T>.of(fallbackItems());
    } on FileSystemException {
      return List<T>.of(fallbackItems());
    } on Object {
      return List<T>.of(fallbackItems());
    }
  }

  /// Persists [items] to [fileName] as a compact JSON array.
  Future<void> save(List<T> items) async {
    try {
      final Directory dir = await _resolveDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final File file = File('${dir.path}/$fileName');
      final List<Map<String, Object?>> encodedList = items
          .map(toJson)
          .toList(growable: false);
      await file.writeAsString(jsonEncode(encodedList), flush: true);
    } on MissingPluginException {
      // Headless widget tests without path_provider binding skip disk writes.
    } on FileSystemException {
      // Ignore transient filesystem errors so in-memory state stays responsive.
    }
  }

  Future<Directory> _resolveDirectory() {
    final Future<Directory> Function()? custom = _directoryProvider;
    if (custom != null) {
      return custom();
    }
    return getApplicationDocumentsDirectory();
  }
}
