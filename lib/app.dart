import 'package:kirokuvn/ui/library/library_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kirokuvn/core/repositories/library_repository.dart';

/// Root widget of KirokuVN: theme and top-level navigation live here.
class KirokuApp extends StatelessWidget {
  const KirokuApp({super.key, required this.repository});

  final LibraryRepository repository;

  static const _seedColor = Colors.indigo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KirokuVN',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seedColor),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: LibraryScreen(repository: repository),
    );
  }
}
