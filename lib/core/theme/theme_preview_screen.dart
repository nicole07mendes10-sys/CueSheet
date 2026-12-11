import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Visual showcase screen for verifying CueSheet's Light and Dark
/// editorial design system on device and simulator.
class ThemePreviewScreen extends StatefulWidget {
  /// Creates the theme showcase screen.
  const ThemePreviewScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  /// Whether the app is currently displaying the dark theme.
  final bool isDarkMode;

  /// Callback invoked when the user taps the app bar theme toggle.
  final VoidCallback onToggleTheme;

  @override
  State<ThemePreviewScreen> createState() => _ThemePreviewScreenState();
}

class _ThemePreviewScreenState extends State<ThemePreviewScreen> {
  int _selectedNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final AppColorPalette palette = widget.isDarkMode
        ? AppColors.dark
        : AppColors.light;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('CueSheet', style: textTheme.titleLarge),
            Text(
              widget.isDarkMode
                  ? 'Dark Mode · Rehearsal View'
                  : 'Light Mode · Sanctuary View',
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: <Widget>[
            _EditorialHymnCard(palette: palette),
            const SizedBox(height: 20),
            _ControlsPreviewCard(colorScheme: colorScheme),
            const SizedBox(height: 20),
            _TypographySpecimenCard(palette: palette),
            const SizedBox(height: 20),
            _ColorPaletteSection(palette: palette),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedNavIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedNavIndex = index;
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
          NavigationDestination(
            icon: Icon(Icons.palette_outlined),
            selectedIcon: Icon(Icons.palette),
            label: 'Theme',
          ),
        ],
      ),
    );
  }
}

class _EditorialHymnCard extends StatelessWidget {
  const _EditorialHymnCard({required this.palette});

  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('HYMN 104 · KEY OF G', style: textTheme.labelMedium),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '3/4 · 76 BPM',
                    style: AppTypography.chordStyle(
                      palette.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Be Thou My Vision', style: textTheme.displayMedium),
            const SizedBox(height: 4),
            Text(
              'Traditional Irish Melody · Verse 1 Sample',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            _ChordLyricLine(
              chord: 'G',
              lyric: 'Be Thou my Vision, O Lord of my heart;',
              palette: palette,
            ),
            const SizedBox(height: 12),
            _ChordLyricLine(
              chord: 'D/F#          Em7',
              lyric: 'Naught be all else to me, save that Thou art.',
              palette: palette,
            ),
            const SizedBox(height: 12),
            _ChordLyricLine(
              chord: 'C             G/B          Am7          D',
              lyric: 'Thou my best Thought, by day or by night.',
              palette: palette,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChordLyricLine extends StatelessWidget {
  const _ChordLyricLine({
    required this.chord,
    required this.lyric,
    required this.palette,
  });

  final String chord;
  final String lyric;
  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(chord, style: AppTypography.chordStyle(palette.primary)),
        const SizedBox(height: 2),
        Text(lyric, style: textTheme.bodyLarge),
      ],
    );
  }
}

class _ControlsPreviewCard extends StatelessWidget {
  const _ControlsPreviewCard({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Controls & Inputs', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Material 3 inputs, buttons, and surface borders.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const TextField(
              decoration: InputDecoration(
                labelText: 'Search Hymnbook',
                hintText: 'Title, number, or key (e.g. 104, G)',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Theme tokens verified'),
                    backgroundColor: colorScheme.inverseSurface,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.playlist_add),
              label: const Text('Add to Sunday Setlist'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypographySpecimenCard extends StatelessWidget {
  const _TypographySpecimenCard({required this.palette});

  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Typography Pairings', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Asul for editorial titles · Plus Jakarta Sans for UI & chords.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 14),
            _TypeRow(
              token: 'Display Medium · Asul',
              sample: 'Morning Worship',
              style: textTheme.displayMedium,
            ),
            const SizedBox(height: 12),
            _TypeRow(
              token: 'Headline Medium · Asul',
              sample: 'Hymns & Choir Cues',
              style: textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            _TypeRow(
              token: 'Title Medium · Plus Jakarta Sans',
              sample: 'Sunday Service · October 18',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _TypeRow(
              token: 'Body Large · Plus Jakarta Sans',
              sample:
                  'Readable line spacing calibrated for music stands and handhelds.',
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            _TypeRow(
              token: 'Chord Label · Plus Jakarta Sans Bold',
              sample: 'G   D/F#   Em7   Cmaj9',
              style: AppTypography.chordStyle(palette.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.token,
    required this.sample,
    required this.style,
  });

  final String token;
  final String sample;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(token, style: textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(sample, style: style),
      ],
    );
  }
}

class _ColorPaletteSection extends StatelessWidget {
  const _ColorPaletteSection({required this.palette});

  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<_ColorSwatchItem> items = <_ColorSwatchItem>[
      _ColorSwatchItem('Background', palette.background),
      _ColorSwatchItem('Card Surface', palette.surfaceCard),
      _ColorSwatchItem('Subtle Surface', palette.surfaceSubtle),
      _ColorSwatchItem('Primary Accent', palette.primary),
      _ColorSwatchItem('Secondary Accent', palette.secondary),
      _ColorSwatchItem('Primary Ink', palette.inkPrimary),
      _ColorSwatchItem('Secondary Ink', palette.inkSecondary),
      _ColorSwatchItem('Divider', palette.divider),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Color Tokens', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              palette.brightness == Brightness.dark
                  ? 'Warm charcoal and soft cream for low-light rehearsals.'
                  : 'Warm parchment and deep espresso ink for daylight reading.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: items
                  .map(
                    (_ColorSwatchItem item) => _SwatchChip(
                      item: item,
                      borderColor: palette.divider,
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }
}

@immutable
final class _ColorSwatchItem {
  const _ColorSwatchItem(this.label, this.color);

  final String label;
  final Color color;

  String get hexCode {
    final int rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}

class _SwatchChip extends StatelessWidget {
  const _SwatchChip({required this.item, required this.borderColor});

  final _ColorSwatchItem item;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: 146,
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: item.color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor, width: 1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.label,
                  style: textTheme.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(item.hexCode, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
