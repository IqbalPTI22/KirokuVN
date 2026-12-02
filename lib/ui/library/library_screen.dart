import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/core/repositories/library_repository.dart';
import 'package:kirokuvn/ui/library/library_grid.dart';
import 'package:material_ui/material_ui.dart';

/// Main screen: the user's library (docs/USER_FLOW.md, sections 2.1 and 2.3).
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.repository});

  final LibraryRepository repository;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  // Subscribed once; creating a new stream on every build would resubscribe.
  late final Stream<List<LibraryEntry>> _entries = widget.repository
      .watchLibrary();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KirokuVN')),
      body: StreamBuilder<List<LibraryEntry>>(
        stream: _entries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your library.'));
          }
          final entries = snapshot.data;
          if (entries == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (entries.isEmpty) return const _EmptyLibrary();
          return LibraryGrid(
            entries: entries,
            resolveCover: widget.repository.resolveCover,
          );
        },
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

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
          // TODO: enable when the add game flow is implemented (#23).
          FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.add),
            label: const Text('Add game'),
          ),
        ],
      ),
    );
  }
}
