import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_preview_screen.dart';

void main() {
  runApp(const CueSheetApp());
}

/// Root application widget wiring CueSheet's Light and Dark editorial themes.
class CueSheetApp extends StatefulWidget {
  /// Creates the root [CueSheetApp].
  const CueSheetApp({super.key, this.initialThemeMode = ThemeMode.light});

  /// Initial theme mode used when the app launches.
  final ThemeMode initialThemeMode;

  @override
  State<CueSheetApp> createState() => _CueSheetAppState();
}

class _CueSheetAppState extends State<CueSheetApp> {
  late ThemeMode _themeMode = widget.initialThemeMode;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = _themeMode == ThemeMode.dark;

    return MaterialApp(
      title: 'CueSheet',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: ThemePreviewScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
