import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/platform/windows/windows_external_links.dart';

void main() {
  test('opens https links', () async {
    Uri? opened;
    final links = WindowsExternalLinks(
      opener: (url) async {
        opened = url;
        return true;
      },
    );

    expect(await links.open(Uri.parse('https://vndb.org/v17')), isTrue);
    expect(opened, Uri.parse('https://vndb.org/v17'));
  });

  test('refuses non-web schemes without opening anything', () async {
    final links = WindowsExternalLinks(
      opener: (_) async => fail('should not open'),
    );

    expect(await links.open(Uri.parse('file:///C:/Windows')), isFalse);
  });

  test('returns false when the opener fails', () async {
    final links = WindowsExternalLinks(
      opener: (_) async => throw Exception('no browser'),
    );

    expect(await links.open(Uri.parse('https://vndb.org')), isFalse);
  });
}
