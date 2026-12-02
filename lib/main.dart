import 'package:kirokuvn/app.dart';
import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/covers/cover_store.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:kirokuvn/core/repositories/library_repository.dart';
import 'package:kirokuvn/core/vndb/vndb_client.dart';
import 'package:kirokuvn/platform/database_connection.dart';
import 'package:kirokuvn/platform/windows/windows_app_storage.dart';
import 'package:kirokuvn/platform/windows/windows_file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kirokuvn/platform/windows/windows_external_links.dart';
import 'package:kirokuvn/platform/windows/windows_game_launcher.dart';

/// Composition root: the only place that wires `core` and `platform` together.
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final services = AppServices(
    repository: LibraryRepository(
      database: AppDatabase(openAppDatabaseConnection()),
      vndb: VndbClient(),
      covers: CoverStore(storage: WindowsAppStorage()),
    ),
    filePicker: WindowsFilePicker(),
    launcher: WindowsGameLauncher(),
    links: WindowsExternalLinks(),
  );

  runApp(KirokuApp(services: services));
}
