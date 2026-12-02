/// One entry in a VNDB search, used by the "link to VNDB" step.
class VnSearchResult {
  const VnSearchResult({
    required this.vndbId,
    required this.title,
    this.altTitle,
    this.released,
    this.thumbnailUrl,
  });

  final String vndbId;
  final String title;
  final String? altTitle;

  /// Kept as text: `YYYY-MM-DD`, `YYYY-MM`, `YYYY`, or `TBA`.
  final String? released;
  final String? thumbnailUrl;
}
