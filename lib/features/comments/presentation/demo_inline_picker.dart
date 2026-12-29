import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../domain/comment.dart';

/// Plain Unicode samples. The active selection is replaced just like a paste.
class DemoInlinePicker extends StatelessWidget {
  const DemoInlinePicker({
    required this.text,
    required this.onDraft,
    this.novel = false,
    super.key,
  });
  final TextEditingController text;
  final ValueChanged<CommentDraft>? onDraft;
  final bool novel;
  void _insert(String symbol) {
    final value = text.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : start;
    final next = value.text.replaceRange(start, end, symbol);
    text.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
    onDraft!(CommentDraft(text: next));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 9,
        runSpacing: novel ? 10 : 0,
        children: [
          for (final (i, symbol) in demoInlineSymbols.indexed)
            TextButton(
              key: ValueKey('demo-inline-$i'),
              style: TextButton.styleFrom(
                minimumSize: const Size(52, 52),
                backgroundColor: novel
                    ? Theme.of(context).colorScheme.surfaceContainerLow
                    : null,
                foregroundColor: novel
                    ? Theme.of(context).colorScheme.onPrimaryContainer
                    : null,
                shape: novel
                    ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      )
                    : null,
                padding: EdgeInsets.zero,
              ),
              onPressed: onDraft == null ? null : () => _insert(symbol),
              child: Text(
                symbol,
                semanticsLabel: context.l10n.sampleSymbolName('s$i'),
                style: const TextStyle(
                  fontSize: 24,
                  fontFamily: 'Noto Sans SC',
                ),
              ),
            ),
        ],
      ),
      if (!novel)
        Text(
          context.l10n.sampleEmojiHint,
          style: TextStyle(
            fontSize: 10,
            height: 1.4,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
    ],
  );
}
