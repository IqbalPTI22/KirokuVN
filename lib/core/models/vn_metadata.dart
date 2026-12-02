/// Cached VNDB data for one visual novel.
/// Almost everything is nullable because VNDB entries can be incomplete.
class VnMetadata {
  const VnMetadata({
    required this.vndbId,
    required this.title,
    required this.syncedAt,
    this.altTitle,
    this.released,
    this.lengthMinutes,
    this.lengthVotes,
    this.lengthRating,
    this.description,
    this.developers = const [],
    this.coverUrl,
    this.coverFile,
  });

  final String vndbId;
  final String title;
  final String? altTitle;

  /// Kept as text: `YYYY-MM-DD`, `YYYY-MM`, `YYYY`, or `TBA`.
  final String? released;

  final int? lengthMinutes;
  final int? lengthVotes;

  /// Rough estimate 1-5, only a fallback when there are no length votes.
  final int? lengthRating;

  /// May contain VNDB formatting codes.
  final String? description;
  final List<String> developers;
  final String? coverUrl;

  /// File name only (never an absolute path) of the local cover copy.
  final String? coverFile;
  final DateTime syncedAt;

  /// Copy with a different local cover file (null clears it).
  VnMetadata withCoverFile(String? file) => VnMetadata(
    vndbId: vndbId,
    title: title,
    syncedAt: syncedAt,
    altTitle: altTitle,
    released: released,
    lengthMinutes: lengthMinutes,
    lengthVotes: lengthVotes,
    lengthRating: lengthRating,
    description: description,
    developers: developers,
    coverUrl: coverUrl,
    coverFile: file,
  );
}
