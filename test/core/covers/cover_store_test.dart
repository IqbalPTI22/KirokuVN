import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kirokuvn/core/covers/cover_store.dart';

import '../../helpers/fake_app_storage.dart';

http.Response _image([int status = 200, String type = 'image/jpeg']) =>
    http.Response.bytes([1, 2, 3], status, headers: {'content-type': type});

void main() {
  const url = 'https://t.vndb.org/cv/43/12343.jpg';
  late FakeAppStorage storage;

  setUp(() => storage = FakeAppStorage());

  CoverStore storeWith(Future<http.Response> Function(http.Request) handler) =>
      CoverStore(storage: storage, client: MockClient(handler));

  test('downloads a cover and saves it under the url file name', () async {
    final store = storeWith((_) async => _image());

    expect(await store.download(url), '12343.jpg');
    expect(storage.files['12343.jpg'], [1, 2, 3]);
    expect(await store.pathOf('12343.jpg'), isNotNull);
  });

  test('refuses non-https urls without any request', () async {
    final store = storeWith((_) async => fail('should not be called'));

    expect(await store.download('http://example.com/a.jpg'), isNull);
    expect(await store.download('file:///C:/a.jpg'), isNull);
  });

  test('refuses urls whose file name is not a plain name', () async {
    final store = storeWith((_) async => fail('should not be called'));

    expect(await store.download('https://example.com/'), isNull);
    expect(await store.download('https://example.com/a/..'), isNull);
    expect(await store.download('https://example.com/.hidden'), isNull);
  });

  test(
    'returns null for HTTP errors, non-images and network failures',
    () async {
      expect(await storeWith((_) async => _image(404)).download(url), isNull);
      expect(
        await storeWith((_) async => _image(200, 'text/html')).download(url),
        isNull,
      );
      expect(
        await storeWith((_) async => throw http.ClientException('offline'))
            .download(url),
        isNull,
      );
      expect(storage.files, isEmpty);
    },
  );
}
