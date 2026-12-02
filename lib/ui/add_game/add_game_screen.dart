import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/titles/title_guesser.dart';
import 'package:kirokuvn/core/vndb/vn_search_result.dart';
import 'package:kirokuvn/core/vndb/vndb_exception.dart';
import 'package:kirokuvn/ui/add_game/vn_result_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Full-page flow for docs/USER_FLOW.md, section 2.2.
class AddGameScreen extends StatefulWidget {
  const AddGameScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<AddGameScreen> createState() => _AddGameScreenState();
}

class _AddGameScreenState extends State<AddGameScreen> {
  final _guesser = TitleGuesser();
  final _titleController = TextEditingController();
  final _searchController = TextEditingController();

  String? _exePath;
  String? _folderPath;
  List<TitleGuess> _guesses = const [];

  /// Once the user types a title, we stop overwriting it automatically.
  bool _titleTouched = false;

  bool _searching = false;
  int _searchId = 0; // ignores answers of outdated searches
  String? _searchError;
  List<VnSearchResult>? _results; // null = nothing searched yet
  VnSearchResult? _selected;
  bool _saving = false;

  bool get _canSave =>
      _exePath != null && _titleController.text.trim().isNotEmpty && !_saving;

  @override
  void dispose() {
    _titleController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickExecutable() async {
    final path = await widget.services.filePicker.pickExecutable();
    if (path == null || !mounted) return;

    final folder = p.dirname(path); // suggested game folder
    setState(() {
      _exePath = path;
      _folderPath = folder;
      _guesses = _guesser.suggest(exePath: path, folderPath: folder);
      _results = null;
      _selected = null;
      _searchError = null;
      if (!_titleTouched && _guesses.isNotEmpty) {
        _titleController.text = _guesses.first.text;
      }
    });

    if (_guesses.isNotEmpty) {
      _searchController.text = _guesses.first.text;
      await _search();
    }
  }

  Future<void> _pickFolder() async {
    final path = await widget.services.filePicker.pickFolder();
    if (path == null || !mounted) return;
    setState(() {
      _folderPath = path;
      _guesses = _guesser.suggest(exePath: _exePath!, folderPath: path);
    });
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    final id = ++_searchId;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final results = await widget.services.repository.searchVndb(query);
      if (!mounted || id != _searchId) return;
      setState(() {
        _results = results;
        _selected = null;
        _searching = false;
      });
    } on VndbException catch (e) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _searchError = e.message;
        _searching = false;
      });
    }
  }

  void _select(VnSearchResult result) {
    setState(() {
      if (_selected?.vndbId == result.vndbId) {
        _selected = null; // tap again to unlink
        return;
      }
      _selected = result;
      if (!_titleTouched) _titleController.text = result.title;
    });
  }

  Future<void> _save() async {
    final exe = _exePath;
    final folder = _folderPath;
    if (exe == null || folder == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final vndbId = _selected?.vndbId;
    setState(() => _saving = true);

    try {
      final result = await widget.services.repository.addGame(
        title: _titleController.text.trim(),
        exePath: exe,
        folderPath: folder,
        vndbId: vndbId,
      );
      if (vndbId != null && !result.metadataSynced) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Game added, but VNDB could not be reached. '
              'Its data can be synced later.',
            ),
          ),
        );
      }
      navigator.pop();
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save the game.')),
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasFile = _exePath != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Add game')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // 1. Game file
              Text('1. Game file', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _exePath ?? 'No file selected',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.tonal(
                    onPressed: _pickExecutable,
                    child: const Text('Choose .exe'),
                  ),
                ],
              ),
              if (hasFile) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Game folder: $_folderPath',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: _pickFolder,
                      child: const Text('Change'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 32),

              // 2. VNDB link (optional)
              Text('2. Link to VNDB (optional)', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Search by the game title. You can skip this and link the '
                'game later.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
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
              if (_guesses.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('From file names:', style: textTheme.bodySmall),
                    for (final guess in _guesses)
                      ActionChip(
                        avatar: Icon(
                          guess.source == GuessSource.folder
                              ? Icons.folder_outlined
                              : Icons.insert_drive_file_outlined,
                          size: 18,
                        ),
                        label: Text(guess.text),
                        onPressed: () {
                          _searchController.text = guess.text;
                          _search();
                        },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (_searching) const LinearProgressIndicator(),
              if (_searchError != null)
                Text(
                  _searchError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_results != null && _results!.isEmpty)
                const Text(
                  'No results. Try another search term, or add the game '
                  'without linking.',
                ),
              for (final result in _results ?? const <VnSearchResult>[])
                VnResultTile(
                  result: result,
                  selected: _selected?.vndbId == result.vndbId,
                  onTap: () => _select(result),
                ),
              const SizedBox(height: 32),

              // 3. Title
              Text('3. Title', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                controller: _titleController,
                onChanged: (_) => setState(() => _titleTouched = true),
                decoration: const InputDecoration(
                  labelText: 'Title',
                  helperText: 'Shown while the game is not linked to VNDB.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerRight,
            heightFactor: 1,
            child: FilledButton.icon(
              onPressed: _canSave ? _save : null,
              icon: const Icon(Icons.add),
              label: Text(
                _selected == null ? 'Add without linking' : 'Add to library',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
