import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/ui/add_game/add_game_screen.dart';
import 'package:kirokuvn/ui/library/library_grid.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kirokuvn/ui/game_detail/game_detail_screen.dart';

/// Main screen: the user's library (docs/USER_FLOW.md, sections 2.1 and 2.3).
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  // Subscribed once; creating a new stream on every build would resubscribe.
  late final Stream<List<LibraryEntry>> _entries = widget.services.repository
      .watchLibrary();

  void _openGame(LibraryEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            GameDetailScreen(services: widget.services, gameId: entry.game.id),
      ),
    );
  }

  void _openAddGame() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddGameScreen(services: widget.services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<LibraryEntry>>(
      stream: _entries,
      builder: (context, snapshot) {
        final entries = snapshot.data;
        final hasGames = entries != null && entries.isNotEmpty;

        return Scaffold(
          appBar: AppBar(title: const Text('KirokuVN')),
          body: _body(snapshot, entries),
          floatingActionButton: hasGames
              ? FloatingActionButton.extended(
                  onPressed: _openAddGame,
                  icon: const Icon(Icons.add),
                  label: const Text('Add game'),
                )
              : null,
        );
      },
    );
  }

  Widget _body(
    AsyncSnapshot<List<LibraryEntry>> snapshot,
    List<LibraryEntry>? entries,
  ) {
    if (snapshot.hasError) {
      return const Center(child: Text('Could not load your library.'));
    }
    if (entries == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (entries.isEmpty) return _EmptyLibrary(onAddGame: _openAddGame);
    return LibraryGrid(
      entries: entries,
      resolveCover: widget.services.repository.resolveCover,
      onOpen: _openGame,
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.onAddGame});

  final VoidCallback onAddGame;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.collections_bookmark_outlined, size: 64),
          const SizedBox(height: 16),
          Text('Your library is empty', style: textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('Add your first game to get started.'),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAddGame,
            icon: const Icon(Icons.add),
            label: const Text('Add game'),
          ),
        ],
      ),
    );
  }
}
