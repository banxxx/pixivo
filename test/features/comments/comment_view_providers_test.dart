import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/comments/application/comment_view_providers.dart';
import 'package:pixivo/features/comments/data/platform_comment_actions.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/content_fakes.dart';

void main() {
  test(
    'comment work metadata uses existing detail and gates its cover',
    () async {
      final work = Artwork(
        id: '101',
        title: '合成作品',
        artist: const Artist(id: 'synthetic-author', name: '合成作者'),
        commentCount: 7,
        images: ImageVariants(
          large: Uri.parse('https://images.invalid/synthetic.png'),
        ),
      );
      final local = SyntheticContentControls()
        ..value = LocalContentControls(
          rules: [
            HiddenContentRule(
              kind: HiddenContentKind.artist,
              value: 'synthetic-author',
            ),
          ],
        );
      final c = ProviderContainer(
        overrides: [
          artworkProvider('101')
              .overrideWith((ref) async => ArtworkDetail(artwork: work)),
          contentControlsRepositoryProvider.overrideWithValue(local),
        ],
      );
      addTearDown(c.dispose);
      final sub = c.listen(
        commentWorkContextProvider(const CommentQuery('101')),
        (_, _) {},
      );
      addTearDown(sub.close);
      await _settle(c);
      expect(sub.read()?.title, '合成作品');
      expect(sub.read()?.commentCount, 7);
      expect(sub.read()?.thumbnail, isNull);
      expect(
        await c
            .read(contentControlsProvider.notifier)
            .removeRule(local.value.rules.single),
        isTrue,
      );
      await _settle(c);
      expect(sub.read()?.thumbnail, work.images.large);
    },
  );
  test('failed detail remains optional and never fabricates counts', () async {
    final c = ProviderContainer(
      overrides: [
        artworkProvider('101')
            .overrideWith((ref) async => throw StateError('synthetic missing')),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(
      commentWorkContextProvider(const CommentQuery('101')),
      (_, _) {},
    );
    addTearDown(sub.close);
    await _settle(c);
    expect(sub.read(), isNull);
  });
  test('novel context keeps resource identity and count unknown', () async {
    final novel = Novel(
      id: '101',
      title: '合成小说',
      cover: Uri.parse('https://images.invalid/novel.png'),
    );
    final c = ProviderContainer(
      overrides: [
        artworkProvider('101').overrideWith(
          (ref) async => throw StateError('artwork must not be used'),
        ),
        novelDetailProvider('101').overrideWith((ref) async => novel),
        contentControlsRepositoryProvider.overrideWithValue(
          SyntheticContentControls(),
        ),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(
      commentWorkContextProvider(const CommentQuery.novel('101')),
      (_, _) {},
    );
    addTearDown(sub.close);
    await _settle(c);
    expect(sub.read()?.title, '合成小说');
    expect(sub.read()?.commentCount, isNull);
    expect(sub.read()?.thumbnail, novel.cover);
  });
  test('clipboard adapter only writes explicitly selected text', () async {
    final writes = <String>[];
    final actions = PlatformCommentActions(
      copy: (text) async => writes.add(text),
    );
    await actions.copyText('合成正文\n第二行');
    expect(writes, ['合成正文\n第二行']);
  });
  test(
    'clipboard adapter preserves platform failures for visible retry',
    () async {
      final actions = PlatformCommentActions(
        copy: (_) async => throw StateError('synthetic failure'),
      );
      await expectLater(actions.copyText('合成正文'), throwsStateError);
    },
  );
}

Future<void> _settle(ProviderContainer c) async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
    await c.pump();
  }
}
