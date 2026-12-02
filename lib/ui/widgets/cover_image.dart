import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Shows a local cover file, or a placeholder when there is none (yet).
class CoverImage extends StatelessWidget {
  const CoverImage({super.key, required this.future, this.cacheWidth = 400});

  /// Resolves to the local file path, or null for "no cover".
  final Future<String?>? future;

  /// Decode at this width instead of the full resolution.
  final int cacheWidth;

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
          cacheWidth: cacheWidth,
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
