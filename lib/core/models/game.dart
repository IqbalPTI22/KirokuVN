/// A game in the user's library. Owned by the user, never overwritten by sync.
class Game {
  const Game({
    required this.id,
    required this.title,
    required this.exePath,
    required this.folderPath,
    required this.addedAt,
    this.vndbId,
  });

  final int id;
  final String title;
  final String exePath;

  /// Working directory used when launching the game.
  final String folderPath;

  /// VNDB id such as `v17`. Null while the game is not linked.
  final String? vndbId;
  final DateTime addedAt;

  /// Copy with some fields changed. Pass [clearVndbId] to remove the VNDB
  /// link (a plain `vndbId: null` cannot tell "keep" from "clear").
  Game copyWith({
    String? title,
    String? exePath,
    String? folderPath,
    String? vndbId,
    bool clearVndbId = false,
  }) {
    return Game(
      id: id,
      title: title ?? this.title,
      exePath: exePath ?? this.exePath,
      folderPath: folderPath ?? this.folderPath,
      vndbId: clearVndbId ? null : (vndbId ?? this.vndbId),
      addedAt: addedAt,
    );
  }
}
