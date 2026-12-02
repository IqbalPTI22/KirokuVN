import 'package:material_ui/material_ui.dart';

/// Main screen. For now it only shows the empty state described in
/// docs/USER_FLOW.md (section 2.1). The grid comes with a later issue.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KirokuVN')),
      body: const _EmptyLibrary(),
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
