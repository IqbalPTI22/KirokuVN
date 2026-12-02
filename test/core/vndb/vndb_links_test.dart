import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/core/vndb/vndb_links.dart';

void main() {
  test('builds the VNDB page url', () {
    expect(VndbLinks.page('v17'), Uri.parse('https://vndb.org/v17'));
  });

  test('rejects ids that are not visual novel ids', () {
    for (final bad in ['', '17', 'v', 'v17/../x', 'c17', 'v17?x=1']) {
      expect(() => VndbLinks.page(bad), throwsArgumentError, reason: bad);
    }
  });
}
