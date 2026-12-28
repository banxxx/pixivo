import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/demo_interactions.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/application/comment_view_providers.dart';
import 'package:pixivo/features/comments/data/demo_artwork_comments.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/domain/comment_display.dart';
import 'package:pixivo/features/comments/presentation/comments_page.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/blocking_scope.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'content_fakes.dart';
import 'image_loading.dart';

const commentsQuery = CommentQuery('100000001');
const firstReplyQuery = CommentQuery('100000001', parentId: '1');

class CommentsRepositoryFixture extends SyntheticComments {
  final reads = <(CommentQuery, PageCursor?)>[];
  final failures = <CommentQuery>{};
  final nextPages = <CommentQuery, List<Comment>>{};
  bool failMore = false;
  Completer<PageResult<Comment>>? pending;
  Completer<Comment>? pendingPost;
  CommentQuery? lastWriteQuery;
  @override
  Future<PageResult<Comment>> fetchComments(
    CommentQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    reads.add((query, cursor));
    if (failures.contains(query) || (cursor != null && failMore)) {
      throw const AppFailure(AppFailureKind.network);
    }
    if (pending != null) return pending!.future;
    return PageResult(
      items: cursor == null
          ? items[query] ?? const []
          : nextPages[query] ?? const [],
      nextCursor: cursor == null && nextPages.containsKey(query)
          ? const CommentsCursorFixture()
          : null,
    );
  }

  @override
  Future<Comment> addComment(
    CommentQuery query,
    CommentDraft draft, {
    CancellationSignal? cancellation,
  }) {
    lastWriteQuery = query;
    return pendingPost?.future ??
        super.addComment(query, draft, cancellation: cancellation);
  }
}

class CommentsCursorFixture implements PageCursor {
  const CommentsCursorFixture();
}

class CommentActionsFixture implements CommentActions {
  final copies = <String>[];
  bool fail = false;
  Completer<void>? pending;
  @override
  Future<void> copyText(String text) async {
    copies.add(text);
    if (fail) throw const AppFailure(AppFailureKind.unknown);
    await pending?.future;
  }
}

final commentsScopeProvider = NotifierProvider<CommentsScopeFixture, int>(
  CommentsScopeFixture.new,
);

class CommentsScopeFixture extends Notifier<int> {
  @override
  int build() => 1;
  void change() => state++;
}

/// Entirely synthetic. Only explicitly bundled artwork is decoded; no storage,
/// real sessions, clipboard reads, authenticated client or production main.
class CommentsFixture {
  CommentsFixture({
    bool visual = false,
    this.interactiveArtwork = false,
    this.guest = false,
    this.query = commentsQuery,
  }) {
    final timestamp = DateTime.utc(2026, 12, 6);
    Artist artist(String id, String name, String asset) => Artist(
      id: id,
      name: name,
      avatarUrl: visual ? Uri.parse('asset:///assets/demo/$asset.webp') : null,
    );
    final author = artist('900001', 'SikeP', 'silver');
    final reader = artist('900002', '月见里', 'window');
    repository.items[commentsQuery] = [
      Comment(
        id: '1',
        author: author,
        text: '谢谢喜欢！这次想试试把南瓜的暖光和金属盔甲的冷光放在一起。',
        hasReplies: true,
        createdAt: timestamp,
      ),
      Comment(
        id: '2',
        author: reader,
        text: '构图太有意思了，南瓜骑士的披风像一团火。',
        createdAt: timestamp,
      ),
      Comment(
        id: '3',
        author: artist('900003', 'Kuro', 'night'),
        text: '请问用了什么笔刷？边缘的颗粒感很好看。',
        hasReplies: true,
        createdAt: timestamp,
      ),
      Comment(
        id: '4',
        author: artist('900004', 'Aki', 'lace'),
        text: '已加入收藏，万圣节就靠这张了。',
        createdAt: timestamp,
      ),
    ];
    repository.items[firstReplyQuery] = [
      Comment(
        id: '11',
        parentId: '1',
        author: reader,
        text: '冷暖的对比太绝了，盔甲的反光也很有质感。',
      ),
    ];
    repository.items[const CommentQuery('100000001', parentId: '3')] = [
      Comment(
        id: '31',
        parentId: '3',
        author: author,
        text: '主要是粗糙粉笔 + 少量噪点，最后叠了一层纸纹。',
      ),
    ];
    if (!interactiveArtwork) {
      work = CommentWorkContext(
        title: 'グレーターポムケン',
        author: author,
        commentCount: 6603,
        thumbnail: visual
            ? Uri.parse('asset:///assets/demo/pumpkin.webp')
            : null,
      );
    }
    container = ProviderContainer(
      overrides: [
        if (interactiveArtwork) ...[
          demoInteractionsProvider.overrideWithValue(true),
          blockingScopeProvider.overrideWithValue('synthetic-discussion'),
          artworkRepositoryProvider.overrideWithValue(
            DemoArtworkRepository(sampleTags: true),
          ),
          // Only the bundled artwork is used. No account mute service.
          artworkContentGateProvider.overrideWith((ref, artwork) => null),
        ] else ...[
          commentRepositoryProvider.overrideWithValue(repository),
          commentWriteAccessProvider.overrideWith((ref, query) => true),
          commentWorkContextProvider.overrideWith((ref, query) => work),
        ],
        commentActionsProvider.overrideWithValue(actions),
        currentUserIdProvider.overrideWithValue(
          guest
              ? null
              : interactiveArtwork
              ? DemoArtworkComments.viewer.id
              : '200000001',
        ),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-comments',
            accountEpoch: ref.watch(commentsScopeProvider),
          ),
        ),
        contentControlsRepositoryProvider.overrideWithValue(local),
      ],
    );
    router = GoRouter(
      initialLocation: '/comments',
      routes: [
        GoRoute(
          path: '/comments',
          builder: (_, _) => CommentsPage(query: query),
        ),
        GoRoute(
          path: '/settings/account',
          builder: (_, _) => const Scaffold(body: Text('synthetic-login')),
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, _) => const Scaffold(body: Text('synthetic-artwork')),
        ),
        GoRoute(
          path: '/novels/:id',
          builder: (_, _) => const Scaffold(body: Text('synthetic-novel')),
        ),
        GoRoute(
          path: '/artworks/:id/comments/:parent/replies',
          builder: (_, s) => CommentsPage(
            query: CommentQuery(
              s.pathParameters['id']!,
              parentId: s.pathParameters['parent'],
            ),
          ),
        ),
        GoRoute(
          path: '/novels/:id/comments/:parent/replies',
          builder: (_, s) => CommentsPage(
            query: CommentQuery.novel(
              s.pathParameters['id']!,
              parentId: s.pathParameters['parent'],
            ),
          ),
        ),
      ],
    );
  }
  final bool guest;
  final bool interactiveArtwork;
  final CommentQuery query;
  final repository = CommentsRepositoryFixture();
  final local = SyntheticContentControls();
  final actions = CommentActionsFixture();
  late final CommentWorkContext work;
  late final ProviderContainer container;
  late final GoRouter router;
  Future<void> mount(
    WidgetTester t, {
    bool dark = false,
    GlobalKey? captureKey,
  }) async {
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: captureKey,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark : AppTheme.light,
            routerConfig: router,
            locale: const Locale('zh', 'CN'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
          ),
        ),
      ),
    );
    await settleComments(t);
  }

  void close() {
    router.dispose();
    container.dispose();
  }
}

Future<void> settleComments(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  await waitForRenderedImages(t, allowErrors: true);
  await t.pump(const Duration(milliseconds: 400));
}
