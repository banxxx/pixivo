import 'package:flutter/services.dart';

import '../domain/comment_display.dart';

final class PlatformCommentActions implements CommentActions {
  PlatformCommentActions({Future<void> Function(String)? copy})
    : _copy = copy ?? ((text) => Clipboard.setData(ClipboardData(text: text)));
  final Future<void> Function(String) _copy;
  @override
  Future<void> copyText(String text) => _copy(text);
}
