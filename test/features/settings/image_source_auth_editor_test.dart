import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/image_request_config.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/domain/image_source_editor.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';

import '../../support/editor_fakes.dart';

void main() {
  ImageRequestDraft bearer() => ImageRequestDraft(
    mode: ImageAuthentication.bearer,
    bearer: 'synthetic-token',
  );
  Future<EditorFixture> setup() async {
    final f = EditorFixture();
    addTearDown(f.dispose);
    await f.start();
    f.fill();
    return f;
  }

  test('auth change invalidates receipt, sends current config and commits final mode', () async {
    final f = await setup();
    await f.editor.test();
    expect(f.editor.canSave, isTrue);
    f.editor.updateRequest(bearer());
    expect(f.editor.canSave, isFalse);
    await f.editor.test();
    expect(f.transport.lastRequest!.draft.bearer, 'synthetic-token');
    f.editor.updateRequest(
      f.editor.requestDraft.copyWith(
        mode: ImageAuthentication.basic,
        username: 'synthetic-user',
        password: 'synthetic-pass',
      ),
    );
    expect(f.editor.canSave, isFalse);
    expect(f.editor.requestDraft.bearer, 'synthetic-token');
    await f.editor.test();
    expect(await f.editor.save(), isTrue);
    expect(f.repo.requests.values.single.draft.mode, ImageAuthentication.basic);
    expect(f.repo.requests.values.single.draft.bearer, isEmpty);
    expect(
      f.repo.value.sources.single.cacheIdentity,
      isNot(contains('synthetic-pass')),
    );
  });
  test(
    'header-only request is bound and any header edit requires new test',
    () async {
      final f = await setup();
      f.editor.updateRequest(
        ImageRequestDraft(
          headers: const [ImageRequestHeader('X-Synthetic', 'one')],
        ),
      );
      await f.editor.test();
      expect(f.editor.canSave, isTrue);
      f.editor.updateRequest(
        f.editor.requestDraft.copyWith(
          headers: const [ImageRequestHeader('X-Synthetic', 'two')],
        ),
      );
      expect(f.editor.canSave, isFalse);
      await f.editor.test();
      expect(await f.editor.save(), isTrue);
      expect(f.repo.value.sources.single.requestId, isNotNull);
    },
  );
  test(
    'origin and port edits disable old request until explicit rebind',
    () async {
      final f = await setup();
      f.editor.updateRequest(bearer());
      await f.editor.test();
      f.editor.update(
        f.state.draft.copyWith(
          baseAddress: 'https://other.example.invalid:8443',
        ),
      );
      expect(f.editor.canTest, isFalse);
      expect(f.editor.requestIssues['binding'], ImageRequestIssue.binding);
      f.editor.rebindRequest();
      expect(f.editor.canTest, isTrue);
      expect(f.editor.canSave, isFalse);
      await f.editor.test();
      expect(
        f.transport.lastRequest!.draft.boundOrigin,
        'https://other.example.invalid:8443',
      );
    },
  );
  test('route release removes sensitive buffers and pass while retaining public draft', () async {
    final f = await setup();
    f.editor.updateRequest(bearer());
    await f.editor.test();
    f.editor.releaseSensitive();
    expect(f.editor.requestDraft.hasDraft, isFalse);
    expect(f.state.draft.name, '我的图片源');
    expect(f.state.receipt, isNull);
    expect(f.editor.canSave, isFalse);
  });
  test('late test result after release cannot restore old request', () async {
    final f = await setup();
    f.editor.updateRequest(bearer());
    f.transport.gate = Completer<CustomImageTestResult>();
    final pending = f.editor.test();
    f.editor.releaseSensitive();
    f.transport.gate!.complete(
      const CustomImageTestResult(CustomImageTestStatus.passed),
    );
    await pending;
    expect(f.editor.requestDraft.hasDraft, isFalse);
    expect(f.editor.canSave, isFalse);
  });
  test('saved protected source name change reuses credential reference without testing', () async {
    final f = EditorFixture(id: 'custom-1', customs: 1);
    addTearDown(f.dispose);
    final old = f.repo.value.sources.single;
    final source = ImageSource(
      id: old.id,
      label: old.label,
      kind: old.kind,
      mapping: old.mapping,
      revision: old.revision,
      verifiedRevision: old.verifiedRevision,
      requestId: 'opaque',
    );
    f.repo.value = ImageSourceConfiguration(sources: [source]);
    f.repo.requests['opaque'] = bearer()
        .copyWith(boundOrigin: old.mapping.origin!.origin)
        .compile(old.mapping);
    await f.start();
    expect(f.editor.canSave, isFalse);
    await f.editor.initializeRequest();
    f.editor.update(f.state.draft.copyWith(name: 'Renamed'));
    expect(f.editor.canSave, isTrue);
    expect(await f.editor.save(), isTrue);
    expect(f.repo.value.sources.single.requestId, 'opaque');
    expect(f.transport.cancellations, isEmpty);
  });
  test(
    'failed save preserves route draft, source selection and credential record',
    () async {
      final f = await setup();
      f.editor.updateRequest(bearer());
      await f.editor.test();
      f.repo.failWrite = true;
      expect(await f.editor.save(), isFalse);
      expect(f.repo.requests, isEmpty);
      expect(f.repo.value.sources, isEmpty);
      expect(f.editor.requestDraft.bearer, 'synthetic-token');
      f.repo.failWrite = false;
      expect(await f.editor.save(), isTrue);
    },
  );
  test(
    'auth failures retain inputs and exact response code without response text',
    () async {
      final f = await setup();
      f.editor.updateRequest(bearer());
      f.transport.result = CustomImageTestStatus.authentication;
      f.transport.httpStatus = 403;
      await f.editor.test();
      expect(f.state.httpStatus, 403);
      expect(f.editor.canSave, isFalse);
      expect(f.editor.requestDraft.bearer, 'synthetic-token');
      f.transport.result = CustomImageTestStatus.passed;
      f.transport.httpStatus = null;
      await f.editor.test();
      expect(f.state.httpStatus, isNull);
    },
  );
  test('invalid headers disable test without a transport request', () async {
    final f = await setup();
    f.editor.updateRequest(
      ImageRequestDraft(
        headers: const [ImageRequestHeader('Cookie', 'synthetic')],
      ),
    );
    await f.editor.test();
    expect(f.transport.cancellations, isEmpty);
    expect(f.editor.canSave, isFalse);
  });
  test('uncertain write suspends routes and prevents retries until explicit reload', () async {
    final f = await setup();
    f.editor.updateRequest(bearer());
    await f.editor.test();
    f.repo.failWith = ImageSourceWriteFailure.uncertain;
    expect(await f.editor.save(), isFalse);
    expect(f.container.read(imageRoutePlanProvider), isNull);
    expect(f.repo.writes, 1);
    f.editor.update(f.state.draft.copyWith(name: 'Renamed'));
    expect(f.state.failure, ImageSourceWriteFailure.uncertain);
    expect(await f.editor.save(), isFalse);
    expect(f.repo.writes, 1);
    f.repo.failWith = null;
    expect(await f.editor.reload(), isTrue);
    expect(f.container.read(imageRoutePlanProvider), isNotNull);
    expect(f.editor.requestDraft.hasDraft, isFalse);
  });
  test(
    'unresolved protected storage cannot downgrade to no authentication',
    () async {
      final f = EditorFixture(id: 'custom-1', customs: 1);
      addTearDown(f.dispose);
      final old = f.repo.value.sources.single;
      f.repo.value = ImageSourceConfiguration(
        sources: [
          ImageSource(
            id: old.id,
            label: old.label,
            kind: old.kind,
            mapping: old.mapping,
            revision: '1',
            verifiedRevision: '1',
            requestId: 'missing',
          ),
        ],
      );
      await f.start();
      await f.editor.initializeRequest();
      expect(f.state.failure, ImageSourceWriteFailure.storage);
      expect(f.editor.canTest, isFalse);
      f.editor.update(f.state.draft.copyWith(name: 'Renamed'));
      expect(f.editor.canSave, isFalse);
      expect(
        f.container.read(imageSourceControllerProvider).selection.preferredId,
        'official',
      );
    },
  );
}
