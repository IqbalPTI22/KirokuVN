import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/core/models/vn_metadata.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kirokuvn/ui/widgets/cover_image.dart';

/// Resolves the local cover path for a game (see
/// `LibraryRepository.resolveCover`). Null means "show a placeholder".
typedef CoverResolver = Future<String?> Function(VnMetadata metadata);

/// One game in the library grid: cover on top, title below.
class GameCard extends StatefulWidget {
  const GameCard({
    super.key,
    required this.entry,
    required this.resolveCover,
    this.onTap,
  });

  final LibraryEntry entry;
  final CoverResolver resolveCover;
  final VoidCallback? onTap;

  @override
  State<GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<GameCard> {
  Future<String?>? _cover;

  @override
  void initState() {
    super.initState();
    _loadCover();
  }

  @override
  void didUpdateWidget(GameCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.entry.metadata;
    final after = widget.entry.metadata;
    if (before?.coverFile != after?.coverFile ||
        before?.coverUrl != after?.coverUrl) {
      _loadCover();
    }
  }

  // Started once per change, not on every rebuild.
  void _loadCover() {
    final meta = widget.entry.metadata;
    _cover = meta == null ? null : widget.resolveCover(meta);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: CoverImage(future: _cover, cacheWidth: 400)),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                widget.entry.displayTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
