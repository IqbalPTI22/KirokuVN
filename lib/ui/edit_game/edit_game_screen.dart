import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/models/game.dart';
import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/core/titles/title_guesser.dart';
import 'package:kirokuvn/core/vndb/vn_search_result.dart';
import 'package:kirokuvn/ui/widgets/vndb_search_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Edit the title, the game file and the VNDB link of one entry
/// (docs/USER_FLOW.md, section 2.4). Game files on disk are never touched.
class EditGameScreen extends StatefulWidget {
  const EditGameScreen({
    super.key,
    required this.services,
    required this.entry,
  });

  final AppServices services;
  final LibraryEntry entry;

  @override
  State<EditGameScreen> createState() => _EditGameScreenState();
}

class _EditGameScreenState extends State<EditGameScreen> {
  final _guesser = TitleGuesser();
  final _panelKey = GlobalKey<VndbSearchPanelState>();
  late final _titleController = TextEditingController(text: _original.title);

  late String _exePath = _original.exePath;
  late String _folderPath = _original.folderPath;
  late String? _vndbId = _original.vndbId;
  late String? _linkedTitle = widget.entry.metadata?.title;

  bool _searchOpen = false;
  bool _saving = false;

  Game get _original => widget.entry.game;

  List<TitleGuess> get _guesses =>
      _guesser.suggest(exePath: _exePath, folderPath: _folderPath);

  bool get _changed =>
      _titleController.text.trim() != _original.title ||
      _exePath != _original.exePath ||
      _folderPath != _original.folderPath ||
      _vndbId != _original.vndbId;

  bool get _canSave =>
      _changed && _titleController.text.trim().isNotEmpty && !_saving;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickExecutable() async {
    final path = await widget.services.filePicker.pickExecutable();
    if (path == null || !mounted) return;
    setState(() {
      _exePath = path;
      _folderPath = p.dirname(path); // suggested game folder
    });
  }

  Future<void> _pickFolder() async {
    final path = await widget.services.filePicker.pickFolder();
    if (path == null || !mounted) return;
    setState(() => _folderPath = path);
  }

  void _openSearch() {
    setState(() => _searchOpen = true);
    // The panel exists after this frame; start with the best file name guess.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final guesses = _guesses;
      final query = guesses.isNotEmpty
          ? guesses.first.text
          : _titleController.text.trim();
      _panelKey.currentState?.searchFor(query);
    });
  }

  void _closeSearch() => setState(() => _searchOpen = false);

  void _onSelected(VnSearchResult? result) {
    setState(() {
      if (result == null) {
        // Choice undone: back to the link the game had when this page opened.
        _vndbId = _original.vndbId;
        _linkedTitle = widget.entry.metadata?.title;
      } else {
        _vndbId = result.vndbId;
        _linkedTitle = result.title;
      }
    });
  }

  void _unlink() {
    _panelKey.currentState?.clear();
    setState(() {
      _vndbId = null;
      _linkedTitle = null;
    });
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    try {
      final updated = _original.copyWith(
        title: _titleController.text.trim(),
        exePath: _exePath,
        folderPath: _folderPath,
        vndbId: _vndbId,
        clearVndbId: _vndbId == null,
      );
      final complete = await widget.services.repository.saveEdits(updated);
      if (!complete) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Changes saved, but the VNDB data could not be fetched. '
              'Use "Sync now" on the game page later.',
            ),
          ),
        );
      }
      navigator.pop();
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save the changes.')),
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final linkText = _vndbId == null
        ? 'Not linked to VNDB.'
        : _linkedTitle == null
        ? 'Linked to $_vndbId.'
        : 'Linked to $_linkedTitle ($_vndbId).';

    return Scaffold(
      appBar: AppBar(title: const Text('Edit game')),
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
                      _exePath,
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
              const SizedBox(height: 32),

              // 2. VNDB link
              Text('2. VNDB link', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              Text(linkText),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: _searchOpen ? null : _openSearch,
                    child: Text(
                      _vndbId == null ? 'Link to VNDB' : 'Change link',
                    ),
                  ),
                  if (_vndbId != null)
                    TextButton(onPressed: _unlink, child: const Text('Unlink')),
                  if (_searchOpen)
                    TextButton(
                      onPressed: _closeSearch,
                      child: const Text('Close search'),
                    ),
                ],
              ),
              if (_searchOpen) ...[
                const SizedBox(height: 16),
                VndbSearchPanel(
                  key: _panelKey,
                  search: widget.services.repository.searchVndb,
                  suggestions: _guesses,
                  onSelected: _onSelected,
                ),
              ],
              const SizedBox(height: 32),

              // 3. Title
              Text('3. Title', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                controller: _titleController,
                onChanged: (_) => setState(() {}),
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
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save changes'),
            ),
          ),
        ),
      ),
    );
  }
}
