import 'package:kirokuvn/core/titles/title_guesser.dart';
import 'package:kirokuvn/core/vndb/vn_search_result.dart';
import 'package:kirokuvn/core/vndb/vndb_exception.dart';
import 'package:kirokuvn/ui/widgets/vn_result_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Search box, suggestion chips and result list for linking a game to VNDB.
/// Searches only when asked (Enter, the button, a chip, or [searchFor]), to
/// stay well inside VNDB's rate limit.
class VndbSearchPanel extends StatefulWidget {
  const VndbSearchPanel({
    super.key,
    required this.search,
    required this.onSelected,
    this.suggestions = const [],
    this.noResultsText = 'No results. Try another search term.',
  });

  final Future<List<VnSearchResult>> Function(String query) search;

  /// Called with the chosen result, or null when the choice is cleared
  /// (tapped again, or a new search replaced the results).
  final ValueChanged<VnSearchResult?> onSelected;

  final List<TitleGuess> suggestions;
  final String noResultsText;

  @override
  State<VndbSearchPanel> createState() => VndbSearchPanelState();
}

class VndbSearchPanelState extends State<VndbSearchPanel> {
  final _controller = TextEditingController();
  bool _searching = false;
  int _searchId = 0; // ignores answers of outdated searches
  String? _error;
  List<VnSearchResult>? _results; // null = nothing searched yet
  VnSearchResult? _selected;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Fills the search box with [query] and searches.
  Future<void> searchFor(String query) {
    _controller.text = query;
    return _search();
  }

  /// Forgets the results and the choice (the parent is not notified).
  void clear() {
    _searchId++; // a search that is still running is ignored
    setState(() {
      _searching = false;
      _error = null;
      _results = null;
      _selected = null;
    });
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) return;

    final id = ++_searchId;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final results = await widget.search(query);
      if (!mounted || id != _searchId) return;
      final hadSelection = _selected != null;
      setState(() {
        _results = results;
        _selected = null;
        _searching = false;
      });
      if (hadSelection) widget.onSelected(null);
    } on VndbException catch (e) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _error = e.message;
        _searching = false;
      });
    }
  }

  void _select(VnSearchResult result) {
    final unselect = _selected?.vndbId == result.vndbId;
    setState(() => _selected = unselect ? null : result);
    widget.onSelected(_selected); // tap again to unselect
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final results = _results;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: const InputDecoration(
                  labelText: 'Search VNDB',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: _searching ? null : _search,
              child: const Text('Search'),
            ),
          ],
        ),
        if (widget.suggestions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('From file names:', style: textTheme.bodySmall),
              for (final guess in widget.suggestions)
                ActionChip(
                  avatar: Icon(
                    guess.source == GuessSource.folder
                        ? Icons.folder_outlined
                        : Icons.insert_drive_file_outlined,
                    size: 18,
                  ),
                  label: Text(guess.text),
                  onPressed: () => searchFor(guess.text),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (_searching) const LinearProgressIndicator(),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (results != null && results.isEmpty) Text(widget.noResultsText),
        for (final result in results ?? const <VnSearchResult>[])
          VnResultTile(
            result: result,
            selected: _selected?.vndbId == result.vndbId,
            onTap: () => _select(result),
          ),
      ],
    );
  }
}
