import '../../artworks/domain/artist.dart';
import '../domain/comment.dart';

/// Bundled illustration discussion. No online source or translation service.
abstract final class DemoArtworkComments {
  static const workId = 'pumpkin';
  static const foreignThread = '5';

  static Artist _artist(String? id, String name, String asset) => Artist(
    id: id,
    name: name,
    avatarUrl: Uri.parse('asset:///assets/demo/$asset.webp'),
  );

  static final viewer = _artist('demo-viewer', '示例观看者', 'window');
  static final _reader = _artist('demo-reader', '月见里', 'window');

  static const samples = {
    '1': (
      '谢谢喜欢！这次想试试把南瓜的暖光和金属盔甲的冷光放在一起。',
      'Thank you! I wanted to contrast the warm glow of the pumpkin with the cool glint of the armor.',
    ),
    '11': (
      '冷暖的对比太绝了，盔甲的反光也很有质感。',
      'The warm and cool tones work beautifully together. I love the reflections on the armor.',
    ),
    '2': (
      '构图太有意思了，南瓜骑士的披风像一团火。',
      'What a composition! The pumpkin knight’s cape looks like a flame.',
    ),
    '3': (
      '请问用了什么笔刷？边缘的颗粒感很好看。',
      'Which brush did you use? I love the grain around the edges.',
    ),
    '31': (
      '主要是粗糙粉笔 + 少量噪点，最后叠了一层纸纹。',
      'Mostly rough chalk with a little noise and a layer of paper texture on top.',
    ),
    '4': ('已加入收藏，万圣节就靠这张了。', 'Bookmarked! This is perfect for Halloween.'),
    foreignThread: (
      'The brushwork in the warm areas has a lovely hand-painted feel.',
      '暖色区域的笔触很有手绘感。',
    ),
  };

  static List<Comment> seed(CommentQuery query, Artist artist) {
    final now = DateTime.now().toUtc();
    final author = _artist(artist.id, artist.name, 'silver');
    Comment entry(String id, Artist user, int hours, {bool replies = false}) =>
        Comment(
          id: id,
          parentId: query.parentId,
          author: user,
          text: samples[id]!.$1,
          hasReplies: replies,
          createdAt: now.subtract(Duration(hours: hours)),
        );
    return switch (query.parentId) {
      null => [
        entry('1', author, 1, replies: true),
        entry('2', _reader, 2),
        entry('3', _artist('demo-kuro', 'Kuro', 'twins'), 3, replies: true),
        entry('4', _artist('demo-aki', 'Aki', 'lace'), 5),
      ],
      '1' => [entry('11', _reader, 0)],
      '3' => [entry('31', author, 1)],
      _ => [],
    };
  }

  /// A small offline continuation used to exercise the real append flow.
  /// It does not represent or generate the artwork's full remote comment total.
  static List<Comment> continuation(CommentQuery query) {
    if (query.artworkId != workId || query.parentId != null) return const [];
    final now = DateTime.now().toUtc();
    final entries = [
      (foreignThread, _reader, samples[foreignThread]!.$1, 6),
      ('6', _artist('demo-sora', 'Sora', 'lace'), '远看像一盏小灯，盔甲的层次也很丰富。', 8),
      ('7', _artist('demo-nagi', 'Nagi', 'twins'), '这个角度让南瓜的表情更生动了。', 10),
      ('8', _artist('demo-yuu', 'Yuu', 'window'), '收藏起来，准备下次临摹光影。', 12),
    ];
    return [
      for (final (id, author, text, hours) in entries)
        Comment(
          id: id,
          author: author,
          text: text,
          createdAt: now.subtract(Duration(hours: hours)),
        ),
    ];
  }
}
