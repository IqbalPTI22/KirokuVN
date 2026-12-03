import 'package:kirokuvn/core/vndb/vn_search_result.dart';
import 'package:material_ui/material_ui.dart';

/// One VNDB search result in the add game page.
class VnResultTile extends StatelessWidget {
  const VnResultTile({
    super.key,
    required this.result,
    required this.selected,
    required this.onTap,
  });

  final VnSearchResult result;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final parts = <String>[
      if (result.altTitle != null && result.altTitle != result.title)
        result.altTitle!,
      if (result.released != null) result.released!,
      result.vndbId,
    ];

    return ListTile(
      selected: selected,
      onTap: onTap,
      leading: SizedBox(
        width: 44,
        height: 60,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: _Thumbnail(url: result.thumbnailUrl),
        ),
      ),
      title: Text(result.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        parts.join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: selected ? const Icon(Icons.check_circle) : null,
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.menu_book_outlined),
    );
    final url = this.url;
    if (url == null) return placeholder;
    // Search thumbnails are temporary, so they are not stored locally.
    // Offline or on error, the placeholder is shown.
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
