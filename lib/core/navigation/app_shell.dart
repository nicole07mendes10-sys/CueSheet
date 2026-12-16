import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../features/hymnbook/application/hymnbook_controller.dart';
import '../../features/hymnbook/presentation/hymnbook_screen.dart';
import '../../features/setlists/application/setlist_controller.dart';
import '../../features/setlists/presentation/setlists_screen.dart';

/// Top-level navigation shell hosting CueSheet's core feature tabs and
/// shared [HymnbookController] and [SetlistController].
class AppShell extends StatefulWidget {
  /// Creates the [AppShell].
  const AppShell({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    this.initialAdminMode = false,
    this.hymnbookController,
    this.setlistController,
  });

  /// Whether dark theme is currently active.
  final bool isDarkMode;

  /// Callback invoked when the user toggles Light/Dark theme.
  final VoidCallback onToggleTheme;

  /// Initial Admin Mode state (defaults to member read-only view).
  final bool initialAdminMode;

  /// Optional injected [HymnbookController] (primarily for isolated tests).
  final HymnbookController? hymnbookController;

  /// Optional injected [SetlistController] (primarily for isolated tests).
  final SetlistController? setlistController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final bool _ownsHymnbookController = widget.hymnbookController == null;
  late final bool _ownsSetlistController = widget.setlistController == null;
  late final HymnbookController _hymnbookController =
      widget.hymnbookController ?? HymnbookController();
  late final SetlistController _setlistController =
      widget.setlistController ?? SetlistController();
  int _selectedIndex = 0;
  late bool _isAdminMode = widget.initialAdminMode;

  static const List<String> _tabTitles = <String>[
    'Hymnbook',
    'Setlists',
  ];

  @override
  void initState() {
    super.initState();
    if (_ownsHymnbookController) {
      unawaited(_hymnbookController.load());
    }
    if (_ownsSetlistController) {
      unawaited(_setlistController.load());
    }
  }

  @override
  void dispose() {
    if (_ownsHymnbookController) {
      _hymnbookController.dispose();
    }
    if (_ownsSetlistController) {
      _setlistController.dispose();
    }
    super.dispose();
  }

  void _toggleAdminMode() {
    setState(() {
      _isAdminMode = !_isAdminMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(_tabTitles[_selectedIndex], style: textTheme.titleLarge),
            Text(
              _isAdminMode
                  ? 'CueSheet · Admin Mode'
                  : widget.isDarkMode
                  ? 'CueSheet · Rehearsal View'
                  : 'CueSheet · Sanctuary View',
              style: textTheme.labelSmall?.copyWith(
                color: _isAdminMode
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilterChip(
              key: const Key('admin_mode_toggle'),
              selected: _isAdminMode,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              avatar: Icon(
                _isAdminMode
                    ? Icons.admin_panel_settings
                    : Icons.admin_panel_settings_outlined,
                size: 16,
                color: _isAdminMode
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
              label: Text(_isAdminMode ? 'Admin ON' : 'Admin'),
              backgroundColor: colorScheme.surfaceContainer,
              selectedColor: colorScheme.primaryContainer,
              side: BorderSide(
                color: _isAdminMode
                    ? colorScheme.primary
                    : colorScheme.outlineVariant,
              ),
              labelStyle: textTheme.labelMedium?.copyWith(
                color: _isAdminMode
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
              onSelected: (bool _) => _toggleAdminMode(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              key: const Key('theme_toggle_button'),
              onPressed: widget.onToggleTheme,
              tooltip: widget.isDarkMode
                  ? 'Switch to Light mode'
                  : 'Switch to Dark mode',
              icon: Icon(
                widget.isDarkMode
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: <Widget>[
            HymnbookScreen(
              controller: _hymnbookController,
              setlistController: _setlistController,
              isAdminMode: _isAdminMode,
            ),
            SetlistsScreen(
              setlistController: _setlistController,
              hymnbookController: _hymnbookController,
              isAdminMode: _isAdminMode,
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Hymnbook',
          ),
          NavigationDestination(
            icon: Icon(Icons.queue_music_outlined),
            selectedIcon: Icon(Icons.queue_music),
            label: 'Setlists',
          ),
        ],
      ),
    );
  }
}
