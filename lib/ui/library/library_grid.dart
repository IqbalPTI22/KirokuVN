import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/ui/library/game_card.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive grid of [GameCard]s. Takes plain data so it can be tested
/// without a database.
class LibraryGrid extends StatelessWidget {
  const LibraryGrid({
    super.key,
    required this.entries,
    required this.resolveCover,
    this.onOpen,
  });

  final List<LibraryEntry> entries;
  final CoverResolver resolveCover;
  final ValueChanged<LibraryEntry>? onOpen;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.6,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return GameCard(
          key: ValueKey(entry.game.id),
          entry: entry,
          resolveCover: resolveCover,
          onTap: onOpen == null ? null : () => onOpen!(entry),
        );
      },
    );
  }
}
