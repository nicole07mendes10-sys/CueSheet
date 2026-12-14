import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../setlists/domain/hymn_usage_history.dart';
import '../../../setlists/domain/setlist.dart';
import '../../domain/hymn.dart';

/// Compact history icon button child displaying an optional usage count badge.
class SetlistHistoryIconBadge extends StatelessWidget {
  /// Creates a [SetlistHistoryIconBadge].
  const SetlistHistoryIconBadge({
    super.key,
    required this.usageCount,
    required this.badgeBorderColor,
  });

  /// Number of distinct setlists referencing the current hymn.
  final int usageCount;

  /// Border color separating the badge cleanly from the toolbar background.
  final Color badgeBorderColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        const Icon(Icons.history_rounded),
        if (usageCount > 0)
          Positioned(
            right: -6,
            top: -5,
            child: Container(
              key: const Key('reader_setlist_history_badge'),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: badgeBorderColor, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '$usageCount',
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  height: 1.0,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Modal bottom sheet displaying every [ServiceSetlist] and date where [hymn]
/// was scheduled, letting users jump directly into any [SetlistDetailScreen].
class HymnSetlistHistorySheet extends StatelessWidget {
  /// Creates a [HymnSetlistHistorySheet].
  const HymnSetlistHistorySheet({
    super.key,
    required this.hymn,
    required this.records,
    required this.onSelectSetlist,
  });

  /// Hymn whose service usage history is being viewed.
  final Hymn hymn;

  /// Chronologically sorted setlist usage records (most recent date first).
  final List<HymnUsageRecord> records;

  /// Callback invoked when the user taps a setlist row.
  final ValueChanged<ServiceSetlist> onSelectSetlist;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final double maxSheetHeight = MediaQuery.sizeOf(context).height * 0.72;
    final String usageSummary = records.isEmpty
        ? 'Not used in any setlist yet'
        : 'Used in ${records.length} ${records.length == 1 ? 'setlist' : 'setlists'}';

    return SafeArea(
      key: const Key('hymn_setlist_history_sheet'),
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Setlist History', style: textTheme.titleLarge),
                        const SizedBox(height: 3),
                        Text(
                          '${hymn.title} · $usageSummary',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (records.isEmpty)
                _EmptySetlistHistoryCard(
                  colorScheme: colorScheme,
                  textTheme: textTheme,
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: records.length,
                    separatorBuilder: (BuildContext context, int index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int index) {
                      final HymnUsageRecord record = records[index];
                      return _HymnUsageHistoryCard(
                        hymn: hymn,
                        record: record,
                        onTap: () => onSelectSetlist(record.setlist),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySetlistHistoryCard extends StatelessWidget {
  const _EmptySetlistHistoryCard({
    required this.colorScheme,
    required this.textTheme,
  });

  final ColorScheme colorScheme;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.event_busy_rounded,
            size: 34,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            "This hymn hasn't been added to any setlist yet.",
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _HymnUsageHistoryCard extends StatelessWidget {
  const _HymnUsageHistoryCard({
    required this.hymn,
    required this.record,
    required this.onTap,
  });

  final Hymn hymn;
  final HymnUsageRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String dateLabel = record.setlist.serviceDate.trim().isNotEmpty
        ? record.setlist.serviceDate
        : 'Date not set';

    return Card(
      key: Key('hymn_history_item_${record.setlist.id}'),
      color: colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.calendar_today_rounded,
                  size: 18,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      record.setlist.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (record.matchingEntries.length > 1)
                          _HistoryPill(
                            label: '${record.matchingEntries.length}x',
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                          ),
                        for (final SetlistEntry entry
                            in record.matchingEntries) ...<Widget>[
                          _HistoryPill(
                            label: entry.slot.label,
                            backgroundColor: colorScheme.surfaceContainer,
                            foregroundColor: colorScheme.onSurfaceVariant,
                            borderColor: colorScheme.outlineVariant,
                          ),
                          if (entry.transposeSemitones != 0)
                            _HistoryPill(
                              label:
                                  'Key: ${resolveEffectiveKeyLabel(hymn, entry.transposeSemitones)}',
                              backgroundColor: colorScheme.secondaryContainer,
                              foregroundColor: colorScheme.onSecondaryContainer,
                              useChordStyle: true,
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryPill extends StatelessWidget {
  const _HistoryPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
    this.useChordStyle = false,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final bool useChordStyle;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Text(
        label,
        style: useChordStyle
            ? AppTypography.chordStyle(foregroundColor)
            : textTheme.labelSmall?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
      ),
    );
  }
}
