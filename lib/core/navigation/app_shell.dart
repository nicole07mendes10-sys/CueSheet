import 'package:material_ui/material_ui.dart';

import '../../features/hymnbook/presentation/hymnbook_screen.dart';

/// Top-level navigation shell hosting CueSheet's core feature tabs.
class AppShell extends StatefulWidget {
  /// Creates the [AppShell].
  const AppShell({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  /// Whether dark theme is currently active.
  final bool isDarkMode;

  /// Callback invoked when the user toggles Light/Dark theme.
  final VoidCallback onToggleTheme;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<String> _tabTitles = <String>[
    'Hymnbook',
    'Setlists',
    'Audio',
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(_tabTitles[_selectedIndex], style: textTheme.titleLarge),
            Text(
              widget.isDarkMode
                  ? 'CueSheet · Rehearsal View'
                  : 'CueSheet · Sanctuary View',
              style: textTheme.labelSmall,
            ),
          ],
        ),
        actions: <Widget>[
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
          children: const <Widget>[
            HymnbookScreen(),
            _StagePlaceholderTab(
              icon: Icons.queue_music_outlined,
              stageLabel: 'Stage 2',
              title: 'Service Setlists',
              description:
                  'Organize Sunday worship orders, transpose cues, and share rehearsal lists with your choir.',
            ),
            _StagePlaceholderTab(
              icon: Icons.headphones_outlined,
              stageLabel: 'Stage 3',
              title: 'Rehearsal Audio',
              description:
                  'Listen to SATB vocal parts and accompaniment tracks right alongside your hymn sheets.',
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
          NavigationDestination(
            icon: Icon(Icons.headphones_outlined),
            selectedIcon: Icon(Icons.headphones),
            label: 'Audio',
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
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 28,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 8),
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
