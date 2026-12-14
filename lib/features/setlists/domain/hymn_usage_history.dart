import 'package:material_ui/material_ui.dart';

import 'setlist.dart';

/// Immutable record describing every entry of a hymn within a [ServiceSetlist].
@immutable
final class HymnUsageRecord {
  /// Creates an immutable [HymnUsageRecord].
  HymnUsageRecord({
    required this.setlist,
    required List<SetlistEntry> matchingEntries,
    required this.parsedServiceDate,
  }) : matchingEntries = List<SetlistEntry>.unmodifiable(matchingEntries);

  /// Setlist in which the hymn appears.
  final ServiceSetlist setlist;

  /// Ordered entries within [setlist] matching the queried hymn ID
  /// (usually 1, or more when repeated across different service slots).
  final List<SetlistEntry> matchingEntries;

  /// Parsed local calendar date from [ServiceSetlist.serviceDate], or `null`
  /// when the date string is unparseable.
  final DateTime? parsedServiceDate;
}

const Map<String, int> _monthNumbersByName = <String, int>{
  'jan': 1,
  'january': 1,
  'feb': 2,
  'february': 2,
  'mar': 3,
  'march': 3,
  'apr': 4,
  'april': 4,
  'may': 5,
  'jun': 6,
  'june': 6,
  'jul': 7,
  'july': 7,
  'aug': 8,
  'august': 8,
  'sep': 9,
  'sept': 9,
  'september': 9,
  'oct': 10,
  'october': 10,
  'nov': 11,
  'november': 11,
  'dec': 12,
  'december': 12,
};

final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$');

final RegExp _leadingWeekdayPattern = RegExp(
  r'^(?:mon(?:day)?|tue(?:sday)?|wed(?:nesday)?|thu(?:rsday)?|fri(?:day)?|sat(?:urday)?|sun(?:day)?)(?:\s*,\s*|\s+)',
  caseSensitive: false,
);

final RegExp _namedMonthDatePattern = RegExp(
  r'^([a-zA-Z]+)\s+(\d{1,2})(?:\s*,?\s*(\d{4}))?$',
);

/// Parses [ServiceSetlist.serviceDate] into a local [DateTime] without external
/// packages.
///
/// Supports:
/// - Standard picker dates such as `Sun, Dec 20, 2026` or `December 20, 2026`
/// - Legacy yearless dates such as `Sun, Dec 13` or `Fri, Dec 11` (using
///   [defaultYear], or `DateTime.now().year` when omitted)
/// - ISO calendar strings such as `2026-12-20`
///
/// Returns `null` when [rawDate] is blank, invalid, or cannot be parsed.
DateTime? parseSetlistServiceDate(String rawDate, {int? defaultYear}) {
  final String trimmed = rawDate.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  final RegExpMatch? isoMatch = _isoDatePattern.firstMatch(trimmed);
  if (isoMatch != null) {
    final int? year = int.tryParse(isoMatch.group(1)!);
    final int? month = int.tryParse(isoMatch.group(2)!);
    final int? day = int.tryParse(isoMatch.group(3)!);
    return _validatedCalendarDate(year: year, month: month, day: day);
  }

  final String withoutWeekday = trimmed
      .replaceFirst(_leadingWeekdayPattern, '')
      .trim();
  final RegExpMatch? namedMatch = _namedMonthDatePattern.firstMatch(
    withoutWeekday,
  );
  if (namedMatch == null) {
    return null;
  }

  final String monthToken = namedMatch.group(1)!.toLowerCase();
  final int? month = _monthNumbersByName[monthToken];
  final int? day = int.tryParse(namedMatch.group(2)!);
  final String? yearGroup = namedMatch.group(3);
  final int? year = yearGroup != null
      ? int.tryParse(yearGroup)
      : (defaultYear ?? DateTime.now().year);

  return _validatedCalendarDate(year: year, month: month, day: day);
}

DateTime? _validatedCalendarDate({
  required int? year,
  required int? month,
  required int? day,
}) {
  if (year == null || month == null || day == null) {
    return null;
  }
  if (year < 1900 || year > 2199 || month < 1 || month > 12 || day < 1) {
    return null;
  }
  final DateTime candidate = DateTime(year, month, day);
  if (candidate.year != year ||
      candidate.month != month ||
      candidate.day != day) {
    return null;
  }
  return candidate;
}

/// Returns every [ServiceSetlist] containing [hymnId], sorted with the most
/// recent [HymnUsageRecord.parsedServiceDate] first.
///
/// When dates are equal or unparseable (`null`), falls back cleanly to the
/// original order inside [setlists] so newly created setlists (inserted at the
/// front by [SetlistController.createSetlist]) remain near the top.
List<HymnUsageRecord> buildHymnUsageHistory({
  required String hymnId,
  required List<ServiceSetlist> setlists,
  int? defaultYear,
}) {
  final String normalizedId = hymnId.trim();
  if (normalizedId.isEmpty || setlists.isEmpty) {
    return const <HymnUsageRecord>[];
  }

  final List<_IndexedUsageRecord> matches = <_IndexedUsageRecord>[];
  for (int index = 0; index < setlists.length; index++) {
    final ServiceSetlist setlist = setlists[index];
    final List<SetlistEntry> entries = setlist.entries
        .where((SetlistEntry entry) => entry.hymnId == normalizedId)
        .toList(growable: false);
    if (entries.isEmpty) {
      continue;
    }
    matches.add(
      _IndexedUsageRecord(
        originalIndex: index,
        record: HymnUsageRecord(
          setlist: setlist,
          matchingEntries: entries,
          parsedServiceDate: parseSetlistServiceDate(
            setlist.serviceDate,
            defaultYear: defaultYear,
          ),
        ),
      ),
    );
  }

  matches.sort((_IndexedUsageRecord a, _IndexedUsageRecord b) {
    final DateTime? dateA = a.record.parsedServiceDate;
    final DateTime? dateB = b.record.parsedServiceDate;
    if (dateA != null && dateB != null) {
      final int dateComparison = dateB.compareTo(dateA);
      if (dateComparison != 0) {
        return dateComparison;
      }
      return a.originalIndex.compareTo(b.originalIndex);
    }
    if (dateA != null && dateB == null) {
      return -1;
    }
    if (dateA == null && dateB != null) {
      return 1;
    }
    return a.originalIndex.compareTo(b.originalIndex);
  });

  return List<HymnUsageRecord>.unmodifiable(
    matches.map((_IndexedUsageRecord item) => item.record),
  );
}

final class _IndexedUsageRecord {
  const _IndexedUsageRecord({
    required this.originalIndex,
    required this.record,
  });

  final int originalIndex;
  final HymnUsageRecord record;
}
