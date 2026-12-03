import 'package:path/path.dart' as p;

/// A form of [path] that is equal for paths the OS treats as the same file:
/// separators are normalized, and on Windows the case is ignored.
String pathKey(String path, {p.Context? context}) {
  final c = context ?? p.context;
  final normalized = c.normalize(path);
  return c.style == p.Style.windows ? normalized.toLowerCase() : normalized;
}
