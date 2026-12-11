import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/application/comment_view_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'comments_fakes.dart';
import 'content_fakes.dart';
import 'novel_detail_fakes.dart';

const ncQuery = CommentQuery.novel('810001');
const ncReply = CommentQuery.novel('810001', parentId: '1');
Comment ncComment(
  String id, {
  String text = '很喜欢这一章，期待接下来的故事。',
  String author = '200000001',
  String? parent,
  String? stamp,
}) => Comment(
  id: id,
  author: Artist(id: author, name: author == '200000001' ? '我' : '月见里'),
  text: text,
  parentId: parent,
  stamp: stamp == null ? null : CommentStamp(id: stamp),
  createdAt: DateTime.now().toUtc(),
);

class NovelCommentsRemote extends CommentsRepositoryFixture {
  List<CommentStamp>? stamps;
  Completer<List<CommentStamp>>? stampGate;
  CancellationSignal? stampCancellation;
  @override
  Future<List<CommentStamp>> fetchStamps({CancellationSignal? cancellation}) {
    stampCancellation = cancellation;
    return stampGate?.future ??
        (stamps == null
            ? super.fetchStamps(cancellation: cancellation)
            : Future.value(stamps));
  }

  int attempts = 0;
  CancellationSignal? writeCancellation;
  @override
  Future<Comment> addComment(
    CommentQuery query,
    CommentDraft draft, {
    CancellationSignal? cancellation,
  }) {
    attempts++;
    writeCancellation = cancellation;
    return super.addComment(query, draft, cancellation: cancellation);
  }
}

/// All identities, comments, covers and repositories are synthetic in memory.
class NovelCommentsFixture {
  NovelCommentsFixture({
    this.guest = false,
    this.reply = false,
    this.visible = true,
  }) {
    novels.detailValue = Novel(
      id: '810001',
      title: '银月纪事 · 第 3 章',
      author: const Artist(id: '810100', name: 'SikeP'),
      cover: Uri.parse('https://synthetic.invalid/cover.png'),
      textLength: 11000,
      visible: visible,
    );
    comments.items[ncQuery] = [
      const Comment(
        id: '1',
        author: Artist(id: '900002', name: '月见里'),
        text: '月光和旧书铺的意象太美了，等下一章。',
        hasReplies: true,
      ),
      const Comment(
        id: '2',
        author: Artist(id: '900003', name: 'Kuro'),
        text: '请问旧书铺的原型是现实里的哪家店吗？',
      ),
      const Comment(
        id: '3',
        author: Artist(id: '810100', name: 'SikeP'),
        text: '谢谢喜欢！旧书铺是虚构的，但参考了京都的旧书店。',
      ),
      const Comment(
        id: '4',
        author: Artist(id: '900004', name: 'Aki'),
        text: '这一章的节奏很舒服，期待银月的下一段。',
      ),
    ];
    comments.items[ncReply] = [
      const Comment(
        id: '11',
        author: Artist(id: '810100', name: 'SikeP'),
        text: '谢谢喜欢！旧书铺是虚构的，但参考了京都的旧书店。',
        parentId: '1',
      ),
    ];
    user = guest ? null : '200000001';
    container = ProviderContainer(
      overrides: [
        commentRepositoryProvider.overrideWith((ref) => comments),
        novelRepositoryProvider.overrideWith((ref) => novels),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-nc',
            accountEpoch: epoch,
          ),
        ),
        contentControlsRepositoryProvider.overrideWith((ref) => local),
        commentActionsProvider.overrideWith((ref) => actions),
        imageCacheServiceProvider.overrideWithValue(images),
      ],
    );
    router = GoRouter(
      initialLocation: '/novels/810001/comments${reply ? '/1/replies' : ''}',
      routes: [
        GoRoute(
          path: '/novels',
          builder: (_, _) =>
              const Scaffold(body: Text('synthetic recommendations')),
        ),
        GoRoute(
          path: '/novels/:id/comments',
          builder: (_, s) => NovelCommentsPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/novels/:id/comments/:parent/replies',
          builder: (_, s) => NovelCommentsPage(
            id: s.pathParameters['id']!,
            parentId: s.pathParameters['parent'],
          ),
        ),
        GoRoute(
          path: '/novels/:id',
          builder: (_, _) => const Scaffold(body: Text('synthetic detail')),
        ),
        GoRoute(
          path: '/login',
          builder: (_, s) =>
              Scaffold(body: Text('login:${s.uri.queryParameters['next']}')),
        ),
      ],
    );
  }
  final bool guest, reply, visible;
  int epoch = 1;
  String? user;
  NovelCommentsRemote comments = NovelCommentsRemote();
  DetailRemote novels = DetailRemote();
  SyntheticContentControls local = SyntheticContentControls();
  CommentActionsFixture? actions = CommentActionsFixture();
  final images = DetailImages();
  late final ProviderContainer container;
  late final GoRouter router;
  Future<void> mount(
    WidgetTester t, {
    bool dark = false,
    bool large = false,
    GlobalKey? captureKey,
    double keyboard = 0,
  }) async {
    await t.binding.setSurfaceSize(Size(large ? 320 : 390, 844));
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: captureKey,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark : AppTheme.light,
            locale: const Locale('zh', 'CN'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                viewInsets: EdgeInsets.only(bottom: keyboard),
                textScaler: TextScaler.linear(large ? 2 : 1),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await settleComments(t);
  }

  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
    await t.binding.setSurfaceSize(null);
  }
}

Finder nc(String key) => find.byKey(ValueKey(key));
Future<void> ncTap(WidgetTester t, String key) async {
  final f = nc(key);
  if (f.hitTestable().evaluate().isEmpty) await t.ensureVisible(f);
  await t.tap(f);
  await settleComments(t);
}

Future<void> ncDraft(WidgetTester t, [String text = '很喜欢这一章，期待接下来的故事。']) async {
  await ncTap(t, 'comment-open-composer');
  await t.enterText(nc('comment-input'), text);
  await t.pump();
}
