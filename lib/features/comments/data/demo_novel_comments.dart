import '../../artworks/domain/artist.dart';
import '../domain/comment.dart';

/// Synthetic examples for the novel comment states. No text leaves the app.
abstract final class DemoNovelComments {
  static const moon = '920001',
      question = '920002',
      failed = '920003',
      uncertain = '920004',
      author = '920005',
      reply = '920006',
      secondReply = '920007';
  static Uri _image(String id) => Uri.parse('asset:///assets/demo/$id.webp');
  static final cover = _image('night');
  static final viewer = Artist(
    id: 'demo-viewer',
    name: '示例观看者',
    avatarUrl: _image('lace'),
  );
  static final _reader = Artist(
    id: 'demo-kuro',
    name: 'Kuro',
    avatarUrl: _image('pumpkin'),
  );
  static final _writer = Artist(
    id: '810100',
    name: '纸间旅人',
    avatarUrl: _image('window'),
  );

  static const samples = {
    moon: (
      'The moonlight and the old bookshop are beautiful.',
      '月光和旧书铺的意象太美了。',
    ),
    question: (
      '请问旧书铺的原型是现实里的哪家店吗？',
      'Was the old bookshop inspired by a real store?',
    ),
    failed: (
      '已经加入追更，希望作者慢慢写。',
      'I’m following the series. Please take your time!',
    ),
    uncertain: (
      '文字很有画面感，像在看一部短片。',
      'The writing is so vivid. It feels like a short film.',
    ),
    author: (
      '谢谢喜欢！旧书铺是虚构的，但参考了京都的旧书店。',
      'Thank you! The shop is fictional, inspired by bookshops in Kyoto.',
    ),
    '920010': (
      '参考了几家不同的旧书店。',
      'I took inspiration from several old bookshops.',
    ),
    reply: ('I love the quiet atmosphere too.', '我也很喜欢这份宁静的氛围。'),
    secondReply: (
      'The sound of turning pages stayed with me.',
      '翻页的声音一直留在我心里。',
    ),
  };

  static List<Comment> seed(CommentQuery query) {
    Comment item(String id, Artist artist, int hour, {bool replies = false}) =>
        Comment(
          id: id,
          author: artist,
          text: samples[id]!.$1,
          createdAt: DateTime.utc(2026, 12, 4, hour),
          hasReplies: replies,
          parentId: query.parentId,
        );
    return switch (query.parentId) {
      null => [
        item(
          moon,
          Artist(id: 'demo-reader', name: '月见里', avatarUrl: _image('silver')),
          10,
          replies: true,
        ),
        item(question, _reader, 9, replies: true),
        item(failed, viewer, 8),
        item(uncertain, viewer, 7),
        item(author, _writer, 6),
        const Comment(
          id: '920008',
          author: Artist(id: 'demo-guest', name: '星野'),
          text: '期待下一章 ♡',
        ),
        const Comment(
          id: '920009',
          author: Artist(id: 'demo-guest', name: '星野'),
          text: '',
          stamp: CommentStamp(id: '101'),
        ),
      ],
      question => [item('920010', _writer, 11)],
      moon => [item(reply, _reader, 11), item(secondReply, viewer, 12)],
      _ => [],
    };
  }
}
