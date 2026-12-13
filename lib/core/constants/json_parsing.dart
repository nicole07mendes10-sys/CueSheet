/// Strict JSON decoding helpers using `Object?` with zero `dynamic`.
abstract final class JsonParsing {
  /// Extracts a required [String] from [json] at [key], throwing a
  /// [FormatException] when missing or invalid.
  static String readRequiredString(Map<String, Object?> json, String key) {
    final Object? value = json[key];
    if (value is String) {
      return value;
    }
    throw FormatException('Expected String for key "$key".');
  }

  /// Extracts an optional [String] from [json] at [key].
  static String? readOptionalString(Map<String, Object?> json, String key) {
    final Object? value = json[key];
    if (value == null) {
      return null;
    }
    if (value is String) {
      return value;
    }
    throw FormatException('Expected String? for key "$key".');
  }

  /// Extracts a required [int] from [json] at [key].
  static int readRequiredInt(Map<String, Object?> json, String key) {
    final Object? value = json[key];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    throw FormatException('Expected int for key "$key".');
  }

  /// Extracts an optional [int] from [json] at [key].
  static int? readOptionalInt(Map<String, Object?> json, String key) {
    final Object? value = json[key];
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    throw FormatException('Expected int? for key "$key".');
  }

  /// Extracts a [bool] from [json] at [key], defaulting to [fallback].
  static bool readBool(
    Map<String, Object?> json,
    String key, {
    bool fallback = false,
  }) {
    final Object? value = json[key];
    if (value == null) {
      return fallback;
    }
    if (value is bool) {
      return value;
    }
    throw FormatException('Expected bool for key "$key".');
  }

  /// Extracts a list of [String] values from [json] at [key].
  static List<String> readStringList(Map<String, Object?> json, String key) {
    final Object? raw = json[key];
    if (raw is! List<Object?>) {
      throw FormatException('Expected List<String> for key "$key".');
    }
    final List<String> result = <String>[];
    for (final Object? item in raw) {
      if (item is! String) {
        throw FormatException('Expected String element in "$key".');
      }
      result.add(item);
    }
    return result;
  }

  /// Converts a raw decoded JSON list into strictly typed object maps.
  static List<Map<String, Object?>> readObjectMapList(
    Object? raw,
    String contextLabel,
  ) {
    if (raw is! List<Object?>) {
      throw FormatException('Expected JSON array for $contextLabel.');
    }
    final List<Map<String, Object?>> maps = <Map<String, Object?>>[];
    for (final Object? entry in raw) {
      maps.add(asObjectMap(entry, contextLabel));
    }
    return maps;
  }

  /// Casts a decoded JSON object into `Map<String, Object?>`.
  static Map<String, Object?> asObjectMap(Object? raw, String contextLabel) {
    if (raw is! Map<Object?, Object?>) {
      throw FormatException('Expected JSON object for $contextLabel.');
    }
    final Map<String, Object?> typed = <String, Object?>{};
    for (final MapEntry<Object?, Object?> pair in raw.entries) {
      final Object? k = pair.key;
      if (k is! String) {
        throw FormatException('Expected String keys in $contextLabel.');
      }
      typed[k] = pair.value;
    }
    return typed;
  }

  /// Formats [bytes] into a compact human-readable file size string.
  static String formatByteSize(int bytes) {
    if (bytes <= 0) {
      return '0 KB';
    }
    const int oneMb = 1024 * 1024;
    if (bytes >= oneMb) {
      return '${(bytes / oneMb).toStringAsFixed(1)} MB';
    }
    final int kb = (bytes / 1024).ceil();
    return '$kb KB';
  }
}
