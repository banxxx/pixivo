import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/settings/data/github_release_repository.dart';
import 'package:pixivo/features/settings/application/about_providers.dart';
import 'package:pixivo/features/settings/domain/app_release.dart';

Map<String, Object> releaseFixture() => {
  'draft': false,
  'prerelease': false,
  'tag_name': 'v1.2.0',
  'html_url': 'https://github.com/banxxx/pixivo/releases/tag/v1.2.0',
  'body': 'Synthetic release notes',
};

class ReleaseAdapter implements HttpClientAdapter {
  RequestOptions? request;
  ResponseBody response = ResponseBody.fromString('', 404);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return response;
  }

  @override
  void close({bool force = false}) {}
}

class PendingRelease implements ReleaseRepository {
  final done = Completer<AppRelease?>();
  int calls = 0;
  CancellationSignal? signal;
  @override
  Future<AppRelease?> latest(CancellationSignal cancellation) {
    calls++;
    signal = cancellation;
    return done.future;
  }
}

void main() {
  test('optional metadata ignores malformed dates and ambiguous APK sizes', () {
    AppRelease parse(Object? date, Object? assets) =>
        GithubReleaseRepository.parse({
          ...releaseFixture(),
          'published_at': date,
          'assets': assets,
        });
    final apk = {'name': 'pixivo.apk', 'state': 'uploaded', 'size': 19503514};
    final valid = parse('2026-12-01T04:12:00Z', [apk]);
    expect(valid.publishedAt, DateTime.utc(2026, 12, 1, 4, 12));
    expect(valid.androidPackageBytes, 19503514);
    for (final date in [
      null,
      123,
      '2026-02-30T00:00:00Z',
      '2026-12-01',
      'bad',
    ]) {
      expect(parse(date, []).publishedAt, isNull);
    }
    for (final assets in [
      null,
      {},
      [apk, apk],
      [
        {...apk, 'size': -1},
      ],
      [
        {...apk, 'size': '10'},
      ],
      [
        {...apk, 'size': 12.5},
      ],
      [
        {...apk, 'state': 'new'},
      ],
      [
        {...apk, 'name': 'source.zip'},
      ],
    ]) {
      expect(parse(null, assets).androidPackageBytes, isNull);
    }
  });
  test(
    'timeout stops waiting cancels transport and ignores a late release',
    () async {
      final repo = PendingRelease();
      final c = ProviderContainer(
        overrides: [
          releaseRepositoryProvider.overrideWithValue(repo),
          releaseCheckTimeoutProvider.overrideWithValue(
            const Duration(milliseconds: 5),
          ),
        ],
      );
      addTearDown(c.dispose);
      c.listen(releaseCheckProvider, (_, _) {});
      await c.read(releaseCheckProvider.notifier).check();
      expect(c.read(releaseCheckProvider).error, ReleaseCheckError.failed);
      expect(repo.signal!.isCancelled, isTrue);
      repo.done.complete(GithubReleaseRepository.parse(releaseFixture()));
      await Future<void>.delayed(Duration.zero);
      expect(c.read(releaseCheckProvider).release, isNull);
    },
  );
  test('cancel returns even when a repository never acknowledges it', () async {
    final repo = PendingRelease();
    final c = ProviderContainer(
      overrides: [releaseRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    c.listen(releaseCheckProvider, (_, _) {});
    final controller = c.read(releaseCheckProvider.notifier);
    final pending = controller.check();
    controller.cancel();
    await pending;
    expect(c.read(releaseCheckProvider).error, ReleaseCheckError.canceled);
  });
  test(
    'semantic version comparison is numerical and ignores build metadata',
    () {
      expect(
        ReleaseVersion.parse('v1.10.0')!
            .compareTo(ReleaseVersion.parse('1.9.99')!),
        greaterThan(0),
      );
      expect(
        ReleaseVersion.parse('1.2.3+4')!
            .compareTo(ReleaseVersion.parse('1.2.3')!),
        0,
      );
      for (final bad in [
        '1.2',
        '1.02.3',
        '1.2.3-beta',
        '-1.2.3',
        '1.2.3/other',
        ' 1.2.3',
      ]) {
        expect(ReleaseVersion.parse(bad), null);
      }
    },
  );
  test('release accepts only exact public project and stable tag', () {
    expect(GithubReleaseRepository.parse(releaseFixture()).version.minor, 2);
    for (final entry in <String, Object>{
      'draft': true,
      'prerelease': true,
      'tag_name': 'v1.2.0-rc.1',
      'html_url': 'https://github.com/another/project/releases/tag/v1.2.0',
    }.entries) {
      expect(
        () => GithubReleaseRepository.parse({
          ...releaseFixture(),
          entry.key: entry.value,
        }),
        throwsFormatException,
      );
    }
    for (final url in [
      'http://github.com/banxxx/pixivo/releases/tag/v1.2.0',
      'https://github.com.evil.invalid/banxxx/pixivo/releases/tag/v1.2.0',
      'https://x@github.com/banxxx/pixivo/releases/tag/v1.2.0',
      'https://github.com/banxxx/pixivo/releases/tag/v1.2.0?x=1',
      'https://github.com/banxxx/pixivo/releases/tag/v2.0.0',
    ]) {
      expect(
        () => GithubReleaseRepository.parse({
          ...releaseFixture(),
          'html_url': url,
        }),
        throwsFormatException,
      );
    }
  });
  test(
    '404 has no release and request never attaches session credentials',
    () async {
      final adapter = ReleaseAdapter();
      final client = GithubReleaseRepository(adapter: adapter);
      addTearDown(client.close);
      expect(await client.latest(CancellationSignal()), null);
      expect(adapter.request!.uri.host, 'api.github.com');
      expect(adapter.request!.followRedirects, false);
      expect(
        adapter.request!.headers.keys.map((v) => v.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(
        adapter.request!.headers.keys.map((v) => v.toLowerCase()),
        isNot(contains('cookie')),
      );
    },
  );
  test('redirect, rate limit and body budget fail explicitly', () async {
    final adapter = ReleaseAdapter();
    final repo = GithubReleaseRepository(adapter: adapter);
    addTearDown(repo.close);
    for (final status in [302, 403, 429, 500]) {
      adapter.response = ResponseBody.fromString('', status);
      await expectLater(
        repo.latest(CancellationSignal()),
        throwsFormatException,
      );
    }
    adapter.response = ResponseBody.fromString('x' * 262145, 200);
    await expectLater(repo.latest(CancellationSignal()), throwsFormatException);
  });
  test('cancelled call does not start network', () async {
    final adapter = ReleaseAdapter();
    final client = GithubReleaseRepository(adapter: adapter);
    addTearDown(client.close);
    await expectLater(
      client.latest(CancellationSignal()..cancel()),
      throwsA(isA<RequestCancelled>()),
    );
    expect(adapter.request, null);
  });
  test('update check starts only on demand and cancels late result', () async {
    final repo = PendingRelease();
    final c = ProviderContainer(
      overrides: [releaseRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final sub = c.listen(releaseCheckProvider, (_, _) {});
    addTearDown(sub.close);
    expect(repo.calls, 0);
    final controller = c.read(releaseCheckProvider.notifier),
        future = controller.check();
    await controller.check();
    expect(repo.calls, 1);
    controller.cancel();
    expect(repo.signal!.isCancelled, true);
    repo.done.complete(GithubReleaseRepository.parse(releaseFixture()));
    await future;
    expect(c.read(releaseCheckProvider).release, null);
    expect(c.read(releaseCheckProvider).busy, false);
  });
}
