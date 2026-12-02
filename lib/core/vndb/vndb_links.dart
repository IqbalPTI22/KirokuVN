/// Builds links to vndb.org. Pure logic, no OS-specific code.
abstract final class VndbLinks {
  static final _idPattern = RegExp(r'^v\d+$');

  /// Page of a visual novel, e.g. `v17` -> https://vndb.org/v17.
  /// The Releases tab there is where users look for patches.
  static Uri page(String vndbId) {
    if (!_idPattern.hasMatch(vndbId)) {
      throw ArgumentError.value(vndbId, 'vndbId', 'Not a VNDB visual novel id');
    }
    return Uri.https('vndb.org', '/$vndbId');
  }
}
