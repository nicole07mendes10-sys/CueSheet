import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Built-in preset Count options shown in `HymnEditorScreen`'s Count dropdown.
const List<String> defaultCountOptions = <String>[
  '1 Count',
  '2 Count',
  '3 Count',
  '4 Count',
  '2/4',
  '3/4',
  '4/4',
  '6/8',
];

/// Persistence contract for Admin-defined custom Count dropdown options.
abstract interface class CountOptionsRepository {
  /// Loads all saved custom count strings (excluding built-in presets).
  Future<List<String>> loadCustomCounts();

  /// Persists [customCounts] to storage.
  Future<void> saveCustomCounts(List<String> customCounts);
}

/// Offline JSON-file [CountOptionsRepository] storing custom Count strings in
/// `cuesheet_custom_counts.json` inside the documents directory.
class LocalJsonCountOptionsRepository implements CountOptionsRepository {
  /// Creates a [LocalJsonCountOptionsRepository].
  LocalJsonCountOptionsRepository({this._directoryProvider});

  static const String _fileName = 'cuesheet_custom_counts.json';
  final Future<Directory> Function()? _directoryProvider;

  @override
  Future<List<String>> loadCustomCounts() async {
    try {
      final Directory dir = await _resolveDirectory();
      final File file = File('${dir.path}/$_fileName');
      if (!await file.exists()) {
        return const <String>[];
      }
      final String raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return const <String>[];
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return const <String>[];
      }
      final List<String> results = <String>[];
      for (final Object? entry in decoded) {
        if (entry is String && entry.trim().isNotEmpty) {
          results.add(entry.trim());
        }
      }
      return results;
    } on MissingPluginException {
      return const <String>[];
    } on FormatException {
      return const <String>[];
    } on FileSystemException {
      return const <String>[];
    } on Object {
      return const <String>[];
    }
  }

  @override
  Future<void> saveCustomCounts(List<String> customCounts) async {
    try {
      final Directory dir = await _resolveDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final File file = File('${dir.path}/$_fileName');
      final File tempFile = File('${dir.path}/$_fileName.tmp');
      await tempFile.writeAsString(jsonEncode(customCounts), flush: true);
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

/// Pure in-memory [CountOptionsRepository] for isolated widget and unit tests.
class InMemoryCountOptionsRepository implements CountOptionsRepository {
  /// Creates an [InMemoryCountOptionsRepository].
  InMemoryCountOptionsRepository({List<String>? initialCounts})
    : _items = List<String>.of(initialCounts ?? const <String>[]);

  List<String> _items;

  @override
  Future<List<String>> loadCustomCounts() async => List<String>.of(_items);

  @override
  Future<void> saveCustomCounts(List<String> customCounts) async {
    _items = List<String>.of(customCounts);
  }
}
