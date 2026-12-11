import 'package:material_ui/material_ui.dart';

import '../../features/hymnbook/application/hymnbook_controller.dart';
import '../../features/hymnbook/presentation/hymnbook_screen.dart';

/// Top-level navigation shell hosting CueSheet's core feature tabs and
/// shared [HymnbookController].
class AppShell extends StatefulWidget {
  /// Creates the [AppShell].
  const AppShell({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    this.initialAdminMode = false,
  });

  /// Whether dark theme is currently active.
  final bool isDarkMode;

  /// Callback invoked when the user toggles Light/Dark theme.
  final VoidCallback onToggleTheme;

  /// Initial Admin Mode state (defaults to member read-only view).
  final bool initialAdminMode;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final HymnbookController _hymnbookController = HymnbookController();
  int _selectedIndex = 0;
  late bool _isAdminMode = widget.initialAdminMode;

  static const List<String> _tabTitles = <String>[
    'Hymnbook',
    'Setlists',
  ];

  @override
  void dispose() {
    _hymnbookController.dispose();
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
              isAdminMode: _isAdminMode,
            ),
            const _StagePlaceholderTab(
              icon: Icons.queue_music_outlined,
              stageLabel: 'Stage 2',
              title: 'Service Setlists',
              description:
                  'Organize Sunday worship orders, transpose cues, and share rehearsal lists with your choir.',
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

class _StagePlaceholderTab extends StatelessWidget {
  const _StagePlaceholderTab({
    required this.icon,
    required this.stageLabel,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String stageLabel;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    size: 26,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  stageLabel.toUpperCase(),
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
