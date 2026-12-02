/// Lets the user pick files and folders. Implementations live in `platform`.
abstract interface class GameFilePicker {
  /// Asks the user for a game executable. Returns its path, or null if the
  /// user cancelled.
  Future<String?> pickExecutable();

  /// Asks the user for a folder. Returns its path, or null if cancelled.
  Future<String?> pickFolder();
}
