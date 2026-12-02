import 'package:flutter/gestures.dart';
import 'package:kirokuvn/core/vndb/vndb_text.dart';
import 'package:material_ui/material_ui.dart';

/// Shows text with VNDB formatting codes: links are tappable and spoilers
/// stay hidden until tapped.
class VndbRichText extends StatefulWidget {
  const VndbRichText(this.source, {super.key, required this.onOpenLink});

  final String source;
  final void Function(Uri url) onOpenLink;

  @override
  State<VndbRichText> createState() => _VndbRichTextState();
}

class _VndbRichTextState extends State<VndbRichText> {
  late List<VndbTextRun> _runs = VndbText.parse(widget.source);
  final _revealed = <int>{};
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void didUpdateWidget(VndbRichText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _runs = VndbText.parse(widget.source);
      _revealed.clear();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final spans = <InlineSpan>[];
    for (var i = 0; i < _runs.length; i++) {
      final run = _runs[i];
      final hidden = run.spoiler && !_revealed.contains(i);
      var style = TextStyle(fontStyle: run.italic ? FontStyle.italic : null);
      TapGestureRecognizer? tap;

      if (hidden) {
        // Text and background share a color until the user taps.
        style = style.copyWith(
          color: scheme.onSurface,
          backgroundColor: scheme.onSurface,
        );
        tap = TapGestureRecognizer()
          ..onTap = () => setState(() => _revealed.add(i));
      } else {
        if (run.spoiler) {
          style = style.copyWith(
            backgroundColor: scheme.surfaceContainerHighest,
          );
        }
        final link = run.link;
        if (link != null) {
          style = style.copyWith(
            color: scheme.primary,
            decoration: TextDecoration.underline,
          );
          tap = TapGestureRecognizer()..onTap = () => widget.onOpenLink(link);
        }
      }

      if (tap != null) _recognizers.add(tap);
      spans.add(TextSpan(text: run.text, style: style, recognizer: tap));
    }

    return Text.rich(
      TextSpan(style: theme.textTheme.bodyMedium, children: spans),
    );
  }
}
