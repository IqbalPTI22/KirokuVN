import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kirokuvn/core/vndb/vndb_client.dart';
import 'package:kirokuvn/core/vndb/vndb_exception.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  test('searchVn sends the expected query and maps results', () async {
    late Map<String, dynamic> sent;
    final client = VndbClient(
      client: MockClient((request) async {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({
          'results': [
            {
              'id': 'v17',
              'title': 'Ever17 -the out of infinity-',
              'alttitle': 'Ever17 -the out of infinity-',
              'released': '2002-08-29',
              'image': {'thumbnail': 'https://example.com/t.jpg'},
            },
            {'id': 'v99', 'title': 'No Extras', 'image': null},
          ],
          'more': false,
        });
      }),
    );

    final results = await client.searchVn('Ever17');

    expect(sent['filters'], ['search', '=', 'Ever17']);
    expect(sent['sort'], 'searchrank');
    expect(results, hasLength(2));
    expect(results.first.vndbId, 'v17');
    expect(results.first.thumbnailUrl, 'https://example.com/t.jpg');
    expect(results.last.released, isNull);
    expect(results.last.thumbnailUrl, isNull);
  });

  test(
    'searchVn returns empty for a blank query without calling VNDB',
    () async {
      final client = VndbClient(
        client: MockClient((_) async => fail('should not be called')),
      );
      expect(await client.searchVn('   '), isEmpty);
    },
  );

  test('fetchMetadata maps fields and keeps missing ones null', () async {
    final client = VndbClient(
      client: MockClient(
        (_) async => _json({
          'results': [
            {
              'id': 'v17',
              'title': 'Ever17',
              'alttitle': 'エバーセブンティーン',
              'released': '2002',
              'description': 'A story. [url=https://x.y]link[/url]',
              'length': 4,
              'length_minutes': 1800,
              'length_votes': 120,
              'image': {'url': 'https://example.com/c.jpg'},
              'developers': [
                {'name': 'KID'},
              ],
            },
          ],
        }),
      ),
    );

    final meta = await client.fetchMetadata('v17');

    expect(meta?.title, 'Ever17');
    expect(meta?.altTitle, 'エバーセブンティーン');
    expect(meta?.lengthMinutes, 1800);
    expect(meta?.lengthRating, 4);
    expect(meta?.developers, ['KID']);
    expect(meta?.coverUrl, 'https://example.com/c.jpg');
  });

  test('fetchMetadata handles an entry with almost no data', () async {
    final client = VndbClient(
      client: MockClient(
        (_) async => _json({
          'results': [
            {
              'id': 'v1',
              'title': 'Bare',
              'image': null,
              'developers': <dynamic>[],
            },
          ],
        }),
      ),
    );

    final meta = await client.fetchMetadata('v1');

    expect(meta?.released, isNull);
    expect(meta?.description, isNull);
    expect(meta?.coverUrl, isNull);
    expect(meta?.developers, isEmpty);
  });

  test('fetchMetadata returns null when the id does not exist', () async {
    final client = VndbClient(
      client: MockClient((_) async => _json({'results': <dynamic>[]})),
    );
    expect(await client.fetchMetadata('v0'), isNull);
  });

  test('HTTP 429 becomes a rate limited VndbException', () async {
    final client = VndbClient(
      client: MockClient((_) async => http.Response('slow down', 429)),
    );

    expect(
      () => client.searchVn('x'),
      throwsA(
        isA<VndbException>().having((e) => e.isRateLimited, 'rate', true),
      ),
    );
  });

  test('network failure becomes a VndbException', () async {
    final client = VndbClient(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    expect(() => client.fetchMetadata('v17'), throwsA(isA<VndbException>()));
  });
}
