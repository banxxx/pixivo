import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../application/novel_comment_tools.dart';
import '../domain/comment.dart';

/// Only the parent offers a switch. The preview and reply rows share its text.
class NovelCommentTranslation extends ConsumerWidget {
  const NovelCommentTranslation({
    required this.thread,
    required this.translation,
    required this.onReply,
    required this.onReadReplies,
    super.key,
  });
  final CommentQuery thread;
  final CommentTranslation translation;
  final VoidCallback? onReply, onReadReplies;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = thread.parentId!;
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final light = colors.brightness == Brightness.light;
    final neutral = light ? const Color(0xff656d78) : colors.onSurfaceVariant;
    final muted = light ? const Color(0xffa7adb7) : colors.outline;
    final accent = light ? const Color(0xff2f6bff) : const Color(0xff89acff);
    final active = translation.translated;
    final artwork = thread.resource == CommentResource.artwork;
    final label = translation.busy
        ? l.ncDemoTranslating
        : active
        ? l.ncDemoTranslated
        : l.ncDemoTranslate;
    void toggle() =>
        ref.read(commentTranslationProvider(thread).notifier).toggle();

    // Both layouts keep separate 48px hit regions.
    Widget action(
      String key,
      String text,
      Color color,
      VoidCallback? onTap, {
      Widget? icon,
      double left = 0,
      String? hint,
    }) => Semantics(
      button: true,
      enabled: onTap != null,
      hint: hint,
      child: InkWell(
        key: ValueKey(key),
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Padding(
            padding: artwork
                ? EdgeInsets.zero
                : EdgeInsets.only(left: left, top: 5),
            child: Align(
              alignment: artwork ? Alignment.center : Alignment.topLeft,
              widthFactor: 1,
              heightFactor: 1,
              child: Row(
                key: ValueKey('$key-label'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[icon, SizedBox(width: artwork ? 8 : 3)],
                  Flexible(
                    child: Padding(
                      padding: EdgeInsets.only(top: artwork ? 2 : 0),
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.4,
                          fontWeight: FontWeight.w400,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Wrap(
      spacing: artwork ? 4 : 0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        action(
          'comment-reply-$id',
          l.commentReply,
          neutral,
          onReply,
          icon: AppGlyphIcon(AppGlyph.commentReply, color: muted, size: 13),
        ),
        Semantics(
          liveRegion: true,
          toggled: active,
          child: action(
            'nc-translate-$id',
            label,
            active ? accent : neutral,
            translation.busy ? null : toggle,
            hint: active ? l.ncDemoSource : null,
            left: 4,
            icon: AppGlyphIcon(
              translation.busy
                  ? AppGlyph.loaderCircle
                  : AppGlyph.commentTranslate,
              color: active ? accent : muted,
              size: 13,
            ),
          ),
        ),
        if (translation.failed)
          Semantics(
            liveRegion: true,
            child: action(
              'nc-translate-retry-$id',
              l.ncDemoTranslateFailed,
              light ? const Color(0xffff4d4f) : colors.error,
              toggle,
            ),
          ),
        if (onReadReplies != null)
          action(
            'comment-replies-$id',
            l.commentReadReplies,
            accent,
            onReadReplies,
            left: 8,
          ),
      ],
    );
  }
}
