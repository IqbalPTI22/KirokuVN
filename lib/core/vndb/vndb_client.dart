import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:kirokuvn/core/models/vn_metadata.dart';
import 'package:kirokuvn/core/vndb/vn_search_result.dart';
import 'package:kirokuvn/core/vndb/vndb_exception.dart';

/// Client for the VNDB API v2 (Kana). See docs/DATA_MODEL.md for the
/// queries used in v0.1. Contains no OS-specific code.
class VndbClient {
  VndbClient({http.Client? client, Uri? baseUri})
    : _client = client ?? http.Client(),
      _baseUri = baseUri ?? Uri.parse('https://api.vndb.org/kana');

  static const _timeout = Duration(seconds: 15);

  final http.Client _client;
  final Uri _baseUri;

  /// Searches VNDB by title. Returns an empty list for a blank query.
  Future<List<VnSearchResult>> searchVn(String query, {int limit = 10}) async {
    final text = query.trim();
    if (text.isEmpty) return const [];

    final json = await _post('vn', {
      'filters': ['search', '=', text],
      'fields': 'id, title, alttitle, released, image.thumbnail',
      'sort': 'searchrank',
      'results': limit,
    });

    return _results(json).map((r) {
      final image = r['image'] as Map<String, dynamic>?;
      return VnSearchResult(
        vndbId: r['id'] as String,
        title: r['title'] as String,
        altTitle: r['alttitle'] as String?,
        released: r['released'] as String?,
        thumbnailUrl: image?['thumbnail'] as String?,
      );
    }).toList();
  }

  /// Fetches the metadata of one VN. Returns null if the id does not exist.
  Future<VnMetadata?> fetchMetadata(String vndbId) async {
    final json = await _post('vn', {
      'filters': ['id', '=', vndbId],
      'fields':
          'title, alttitle, released, description, length, '
          'length_minutes, length_votes, image.url, developers{name}',
    });

    final results = _results(json);
    if (results.isEmpty) return null;
    final r = results.first;

    final image = r['image'] as Map<String, dynamic>?;
    final developers = (r['developers'] as List<dynamic>? ?? const [])
        .map((d) => (d as Map<String, dynamic>)['name'] as String)
        .toList();

    return VnMetadata(
      vndbId: r['id'] as String,
      title: r['title'] as String,
      altTitle: r['alttitle'] as String?,
      released: r['released'] as String?,
      lengthMinutes: r['length_minutes'] as int?,
      lengthVotes: r['length_votes'] as int?,
      lengthRating: r['length'] as int?,
      description: r['description'] as String?,
      developers: developers,
      coverUrl: image?['url'] as String?,
      syncedAt: DateTime.now(),
    );
  }

  void close() => _client.close();

  // --- internals ---

  List<Map<String, dynamic>> _results(Map<String, dynamic> json) {
    return (json['results'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            _baseUri.replace(path: '${_baseUri.path}/$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const VndbException('VNDB did not respond in time.');
    } on http.ClientException catch (e) {
      throw VndbException('Could not reach VNDB: ${e.message}');
    }

    if (response.statusCode == 429) {
      throw const VndbException(
        'Too many requests to VNDB. Try again in a few minutes.',
        statusCode: 429,
      );
    }
    if (response.statusCode != 200) {
      throw VndbException(
        'VNDB returned an error (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    try {
      // Decode bytes explicitly: titles contain Japanese text.
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on FormatException {
      throw const VndbException('VNDB sent a response that could not be read.');
    }
  }
}
