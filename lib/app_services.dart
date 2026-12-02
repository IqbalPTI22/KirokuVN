import 'package:kirokuvn/core/repositories/library_repository.dart';
import 'package:kirokuvn/core/system/game_file_picker.dart';

/// Everything the UI needs from `core` and `platform`. Created once in
/// main.dart and passed down.
class AppServices {
  const AppServices({required this.repository, required this.filePicker});

  final LibraryRepository repository;
  final GameFilePicker filePicker;
}
