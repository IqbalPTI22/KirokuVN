import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/core/vndb/vndb_text.dart';

String _joined(List<VndbTextRun> runs) => runs.map((r) => r.text).join();

void main() {
  test('keeps plain text and unknown brackets as written', () {
    final runs = VndbText.parse('[Translated from official website] Hello');

    expect(runs, hasLength(1));
    expect(runs.single.text, '[Translated from official website] Hello');
  });

  test('turns url tags into links', () {
    final runs = VndbText.parse(
      'See [url=https://example.com/a]the site[/url] now',
    );

    expect(runs.map((r) => r.text), ['See ', 'the site', ' now']);
    expect(runs[1].link, Uri.parse('https://example.com/a'));
    expect(runs[0].link, isNull);
    expect(runs[2].link, isNull);
  });

  test('resolves site-relative links against vndb.org', () {
    final runs = VndbText.parse('[url=/v17]Ever17[/url]');

    expect(runs.single.link, Uri.parse('https://vndb.org/v17'));
  });

  test('never links other schemes', () {
    final runs = VndbText.parse('[url=javascript:alert(1)]x[/url]');

    expect(runs.single.text, 'x');
    expect(runs.single.link, isNull);
  });

  test('marks spoilers, ignoring the case of the tag', () {
    final runs = VndbText.parse('[SPOILER]secret[/SPOILER] after');

    expect(runs.map((r) => r.text), ['secret', ' after']);
    expect(runs[0].spoiler, isTrue);
    expect(runs[1].spoiler, isFalse);
  });

  test('shows quotes in italics', () {
    final runs = VndbText.parse('[quote]said[/quote]');

    expect(runs.single.italic, isTrue);
  });

  test('does not interpret anything inside raw', () {
    final runs = VndbText.parse('[raw][spoiler]x[/spoiler][/raw]');

    expect(runs.single.text, '[spoiler]x[/spoiler]');
    expect(runs.single.spoiler, isFalse);
  });

  test('closes an unclosed tag at the end', () {
    final runs = VndbText.parse('[spoiler]never closed');

    expect(runs.single.text, 'never closed');
    expect(runs.single.spoiler, isTrue);
  });

  test('keeps stray closing tags and url tags without target as text', () {
    expect(_joined(VndbText.parse('a [/url] b')), 'a [/url] b');
    expect(_joined(VndbText.parse('[url]x[/url]')), '[url]x[/url]');
  });
}
