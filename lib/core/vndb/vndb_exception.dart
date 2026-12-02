/// Thrown when a VNDB request fails (network, HTTP error, bad response).
class VndbException implements Exception {
  const VndbException(this.message, {this.statusCode});

  final String message;

  /// HTTP status code, if the failure came from a response.
  final int? statusCode;

  /// True when VNDB asked us to slow down (HTTP 429).
  bool get isRateLimited => statusCode == 429;

  @override
  String toString() => 'VndbException: $message';
}
