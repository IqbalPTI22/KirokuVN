/// A piece of text from a VNDB description with its style.
class VndbTextRun {
  const VndbTextRun(
    this.text, {
    this.italic = false,
    this.spoiler = false,
    this.link,
  });

  final String text;
  final bool italic;
  final bool spoiler;

  /// http(s) link target, or null.
  final Uri? link;
}

class _OpenTag {
  const _OpenTag(this.name, this.link);

  final String name;
  final Uri? link;
}

/// Converts VNDB formatting codes (https://vndb.org/d9) to styled runs.
/// Pure logic, no UI. Only the documented codes are interpreted; any other
/// text in brackets (such as "[Translated from official website]") is kept
/// as written.
abstract final class VndbText {
  static final _tag = RegExp(
    r'\[(/?)(url|spoiler|quote|raw|code)(?:=([^\]]*))?\]',
    caseSensitive: false,
  );
  static final _rawEnd = RegExp(r'\[/raw\]', caseSensitive: false);

  static List<VndbTextRun> parse(String source) {
    final runs = <VndbTextRun>[];
    final open = <_OpenTag>[];
    var pos = 0;

    void addText(String text) {
      if (text.isEmpty) return;
      Uri? link;
      for (final tag in open) {
        if (tag.name == 'url' && tag.link != null) link = tag.link;
      }
      runs.add(
        VndbTextRun(
          text,
          italic: open.any((t) => t.name == 'quote'),
          spoiler: open.any((t) => t.name == 'spoiler'),
          link: link,
        ),
      );
    }

    for (final match in _tag.allMatches(source)) {
      if (match.start < pos) continue; // inside a [raw] block
      addText(source.substring(pos, match.start));
      pos = match.end;

      final closing = match.group(1) == '/';
      final name = match.group(2)!.toLowerCase();
      final arg = match.group(3);

      if (closing) {
        final index = open.lastIndexWhere((t) => t.name == name);
        if (index == -1) {
          addText(match.group(0)!); // stray closing tag: keep as text
        } else {
          open.removeRange(index, open.length); // also closes inner tags
        }
      } else if (name == 'raw') {
        final end = _rawEnd.allMatches(source, pos).firstOrNull;
        if (end == null) {
          addText(source.substring(pos));
          pos = source.length;
        } else {
          addText(source.substring(pos, end.start));
          pos = end.end;
        }
      } else if (name == 'url' && (arg == null || arg.trim().isEmpty)) {
        addText(match.group(0)!); // VNDB only supports [url=link]
      } else {
        open.add(_OpenTag(name, name == 'url' ? _resolve(arg!) : null));
      }
    }
    addText(source.substring(pos));
    return runs;
  }

  /// Site-relative links (`/v17`) point to vndb.org. Only http(s) is allowed.
  static Uri? _resolve(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return null;
    final resolved = Uri.https('vndb.org').resolveUri(uri);
    return resolved.scheme == 'https' || resolved.scheme == 'http'
        ? resolved
        : null;
  }
}
