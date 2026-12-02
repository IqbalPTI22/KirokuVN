/// Opens links outside the app. Implementations live in `platform`.
abstract interface class ExternalLinks {
  /// Opens an http(s) [url] in the default browser. Returns false if it
  /// could not be opened (or the scheme is not allowed). Never throws.
  Future<bool> open(Uri url);
}
