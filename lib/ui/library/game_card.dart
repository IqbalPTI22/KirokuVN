import 'dart:io';

import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/core/models/vn_metadata.dart';
import 'package:material_ui/material_ui.dart';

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
            Expanded(child: _Cover(future: _cover)),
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

class _Cover extends StatelessWidget {
  const _Cover({required this.future});

  final Future<String?>? future;

  @override
  Widget build(BuildContext context) {
    if (future == null) return const _CoverPlaceholder();

    return FutureBuilder<String?>(
      future: future,
      builder: (context, snapshot) {
        final path = snapshot.data;
        if (path == null) return const _CoverPlaceholder();
        return Image.file(
          File(path),
          fit: BoxFit.cover,
          cacheWidth: 400, // decode at a sensible size, not full resolution
          errorBuilder: (_, _, _) => const _CoverPlaceholder(),
        );
      },
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.menu_book_outlined,
          size: 40,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
