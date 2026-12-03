import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/core/library/path_key.dart';
import 'package:path/path.dart' as p;

void main() {
  final windows = p.Context(style: p.Style.windows);
  final posix = p.Context(style: p.Style.posix);

  test('on Windows, case and slash direction do not matter', () {
    expect(
      pathKey(r'C:\Games\Ever17\EVER17.exe', context: windows),
      pathKey('c:/games/ever17/ever17.exe', context: windows),
    );
  });

  test('on Windows, dot segments are resolved', () {
    expect(
      pathKey(r'C:\Games\x\..\Ever17\a.exe', context: windows),
      pathKey(r'C:\Games\Ever17\a.exe', context: windows),
    );
  });

  test('on other systems, case matters', () {
    expect(
      pathKey('/games/A.exe', context: posix),
      isNot(pathKey('/games/a.exe', context: posix)),
    );
  });
}
