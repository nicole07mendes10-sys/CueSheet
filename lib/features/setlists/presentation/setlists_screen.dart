import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../hymnbook/application/hymnbook_controller.dart';
import '../application/setlist_controller.dart';
import '../domain/setlist.dart';
import 'setlist_detail_screen.dart';

/// Compact overview screen listing Mass and rehearsal setlists.
class SetlistsScreen extends StatelessWidget {
  /// Creates the [SetlistsScreen].
  const SetlistsScreen({
    super.key,
    required this.setlistController,
    required this.hymnbookController,
    required this.isAdminMode,
  });

  /// Shared setlist state controller.
  final SetlistController setlistController;

  /// Shared hymnbook controller forwarded to setlist detail and reader views.
  final HymnbookController hymnbookController;

  /// Whether Admin creation and deletion controls are enabled.
  final bool isAdminMode;

  void _openCreateSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) => _NewSetlistSheet(
        onCreate: ({required String title, required String serviceDate}) {
          setlistController.createSetlist(
            title: title,
            serviceDate: serviceDate,
            subtitle: '',
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ServiceSetlist setlist,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete Setlist?'),
          content: Text('Remove "${setlist.title}" from your setlists?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('confirm_delete_setlist_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed ?? false) {
      setlistController.deleteSetlist(setlist.id);
    }
  }

  void _openSetlist(BuildContext context, ServiceSetlist setlist) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SetlistDetailScreen(
          setlistId: setlist.id,
          setlistController: setlistController,
          hymnbookController: hymnbookController,
          isAdminMode: isAdminMode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return ListenableBuilder(
      listenable: setlistController,
      builder: (BuildContext context, Widget? child) {
        final List<ServiceSetlist> setlists = setlistController.setlists;

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '${setlists.length} ${setlists.length == 1 ? 'setlist' : 'setlists'}',
                    style: textTheme.labelMedium,
                  ),
                  if (isAdminMode)
                    ElevatedButton.icon(
                      key: const Key('new_setlist_button'),
                      onPressed: () => _openCreateSheet(context),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        textStyle: textTheme.labelMedium,
                      ),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('New Setlist'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: setlists.isEmpty
                  ? _EmptySetlistsView(
                      colorScheme: colorScheme,
                      textTheme: textTheme,
                      isAdminMode: isAdminMode,
                      onCreate: () => _openCreateSheet(context),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                      itemCount: setlists.length,
                      separatorBuilder: (BuildContext context, int index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final ServiceSetlist setlist = setlists[index];
                        return _SetlistSummaryCard(
                          setlist: setlist,
                          isAdminMode: isAdminMode,
                          onTap: () => _openSetlist(context, setlist),
                          onDelete: () => _confirmDelete(context, setlist),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SetlistSummaryCard extends StatelessWidget {
  const _SetlistSummaryCard({
    required this.setlist,
    required this.isAdminMode,
    required this.onTap,
    required this.onDelete,
  });

  final ServiceSetlist setlist;
  final bool isAdminMode;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final int entryCount = setlist.entries.length;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      setlist.serviceDate,
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$entryCount ${entryCount == 1 ? 'hymn' : 'hymns'}',
                      style: AppTypography.chordStyle(
                        colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (isAdminMode)
                    IconButton(
                      key: Key('delete_setlist_${setlist.id}'),
                      tooltip: 'Delete setlist',
                      visualDensity: VisualDensity.compact,
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: colorScheme.error,
                      ),
                    )
                  else
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                setlist.title,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 17,
                  height: 1.22,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (setlist.subtitle.isNotEmpty) ...<Widget>[
                const SizedBox(height: 3),
                Text(
                  setlist.subtitle,
                  style: textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySetlistsView extends StatelessWidget {
  const _EmptySetlistsView({
    required this.colorScheme,
    required this.textTheme,
    required this.isAdminMode,
    required this.onCreate,
  });

  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final bool isAdminMode;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.queue_music_outlined,
              size: 40,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No setlists yet',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isAdminMode
                  ? 'Create a Mass or rehearsal lineup to organize choir cues.'
                  : 'No service lineups have been published yet.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (isAdminMode) ...<Widget>[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New Setlist'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Returns the upcoming Sunday (or today if today is Sunday) for default setlists.
DateTime defaultNextServiceDate([DateTime? reference]) {
  final DateTime now = reference ?? DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final int daysUntilSunday = (DateTime.sunday - today.weekday) % 7;
  return today.add(Duration(days: daysUntilSunday));
}

/// Formats [date] cleanly without external dependencies (e.g., `Sun, Dec 20, 2026`).
String formatSetlistServiceDate(DateTime date) {
  const List<String> weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  const List<String> months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final String weekday = weekdays[date.weekday - 1];
  final String month = months[date.month - 1];
  return '$weekday, $month ${date.day}, ${date.year}';
}

class _NewSetlistSheet extends StatefulWidget {
  const _NewSetlistSheet({required this.onCreate});

  final void Function({required String title, required String serviceDate})
  onCreate;

  @override
  State<_NewSetlistSheet> createState() => _NewSetlistSheetState();
}

class _NewSetlistSheetState extends State<_NewSetlistSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  late DateTime _selectedDate = defaultNextServiceDate();
  late final TextEditingController _dateController = TextEditingController(
    text: formatSetlistServiceDate(_selectedDate),
  );

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _pickServiceDate() async {
    _dismissKeyboard();
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (BuildContext pickerContext, Widget? child) {
        return Theme(
          data: theme.copyWith(
            datePickerTheme: DatePickerThemeData(
              backgroundColor: colorScheme.surfaceContainerLow,
              headerBackgroundColor: colorScheme.primary,
              headerForegroundColor: colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
      _dateController.text = formatSetlistServiceDate(_selectedDate);
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    widget.onCreate(
      title: _titleController.text,
      serviceDate: _dateController.text,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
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
              Text('New Setlist', style: textTheme.titleLarge),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('new_setlist_title_field'),
                controller: _titleController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Setlist Title',
                  hintText: 'e.g. Christmas Midnight Mass',
                ),
                validator: (String? value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Title is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('setlist_date_picker_field'),
                controller: _dateController,
                readOnly: true,
                showCursor: false,
                onTap: _pickServiceDate,
                decoration: const InputDecoration(
                  labelText: 'Service Date',
                  suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                ),
                validator: (String? value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Service date is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                key: const Key('confirm_create_setlist_button'),
                onPressed: _submit,
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Create Setlist'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
