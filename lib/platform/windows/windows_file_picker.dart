import 'package:file_picker/file_picker.dart';
import 'package:kirokuvn/core/system/game_file_picker.dart';

class WindowsFilePicker implements GameFilePicker {
  @override
  Future<String?> pickExecutable() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Select the game executable',
      type: FileType.custom,
      allowedExtensions: const ['exe'],
    );
    return file?.path;
  }

  @override
  Future<String?> pickFolder() async {
    final uri = await FilePicker.pickDirectory(
      dialogTitle: 'Select the game folder',
    );
    return uri?.toFilePath();
  }
}
