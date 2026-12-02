import 'package:path/path.dart' as p;

/// Where a title suggestion came from.
enum GuessSource { folder, executable }

class TitleGuess {
  const TitleGuess(this.text, this.source);

  final String text;
  final GuessSource source;
}

/// Suggests search terms for a game from its folder name and its executable
/// name. Deliberately simple: when neither matches the real title, the user
/// searches by hand (docs/USER_FLOW.md, section 2.2).
class TitleGuesser {
  TitleGuesser({p.Context? context}) : _path = context ?? p.context;

  final p.Context _path;

  /// Folder name first, then the executable name; empty and duplicate
  /// (case-insensitive) suggestions are dropped.
  List<TitleGuess> suggest({
    required String exePath,
    required String folderPath,
  }) {
    final candidates = [
      TitleGuess(_clean(_path.basename(folderPath)), GuessSource.folder),
      TitleGuess(
        _clean(_path.basenameWithoutExtension(exePath)),
        GuessSource.executable,
      ),
    ];
    final seen = <String>{};
    return [
      for (final c in candidates)
        if (c.text.isNotEmpty && seen.add(c.text.toLowerCase())) c,
    ];
  }

  static String _clean(String raw) =>
      raw.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}
