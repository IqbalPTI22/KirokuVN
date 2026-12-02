import 'package:kirokuvn/core/system/game_file_picker.dart';

/// [GameFilePicker] that returns fixed paths (null = user cancelled).
class FakeFilePicker implements GameFilePicker {
  FakeFilePicker({this.exePath, this.folderPath});

  String? exePath;
  String? folderPath;

  @override
  Future<String?> pickExecutable() async => exePath;

  @override
  Future<String?> pickFolder() async => folderPath;
}
