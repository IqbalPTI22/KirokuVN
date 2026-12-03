import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/titles/title_guesser.dart';
import 'package:kirokuvn/core/vndb/vn_search_result.dart';
import 'package:kirokuvn/ui/widgets/vndb_search_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:kirokuvn/core/models/game.dart';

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
  final _panelKey = GlobalKey<VndbSearchPanelState>();

  String? _exePath;
  String? _folderPath;
  List<TitleGuess> _guesses = const [];

  /// Once the user types a title, we stop overwriting it automatically.
  bool _titleTouched = false;

  VnSearchResult? _selected;
  bool _saving = false;

  bool get _canSave =>
      _exePath != null && _titleController.text.trim().isNotEmpty && !_saving;

  @override
  void dispose() {
    _titleController.dispose();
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
      _selected = null;
      if (!_titleTouched && _guesses.isNotEmpty) {
        _titleController.text = _guesses.first.text;
      }
    });

    final panel = _panelKey.currentState;
    if (_guesses.isEmpty) {
      panel?.clear();
    } else {
      await panel?.searchFor(_guesses.first.text);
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

  void _onSelected(VnSearchResult? result) {
    setState(() {
      _selected = result;
      if (result != null && !_titleTouched) {
        _titleController.text = result.title;
      }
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
      final existing = await widget.services.repository.findGameByExe(exe);
      if (existing != null) {
        if (!mounted) return;
        final proceed = await _confirmDuplicate(existing);
        if (!proceed) {
          if (mounted) setState(() => _saving = false);
          return;
        }
      }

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

  /// Asks whether to add a game whose .exe is already in the library.
  Future<bool> _confirmDuplicate(Game existing) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Already in your library'),
        content: Text(
          '"${existing.title}" already uses this game file. '
          'Add it again?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Add anyway'),
          ),
        ],
      ),
    );
    return proceed ?? false;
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
              VndbSearchPanel(
                key: _panelKey,
                search: widget.services.repository.searchVndb,
                suggestions: _guesses,
                onSelected: _onSelected,
                noResultsText:
                    'No results. Try another search term, or add the game '
                    'without linking.',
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
