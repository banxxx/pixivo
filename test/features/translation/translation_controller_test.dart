import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';

import '../../support/translation_fakes.dart';

void main() {
  late TranslationFixture f;
  setUp(() => f = TranslationFixture());
  tearDown(() => f.dispose());
  test(
    'latest failed retest replaces proof without replacing active snapshot',
    () async {
      await f.seed();
      await f.edit();
      f.gateway.failure = TranslationFailure.authentication;
      await f.controller.test();
      expect(f.state.draft!.tested, isFalse);
      expect(f.state.lastTest!.failure, TranslationFailure.authentication);
      expect(f.state.lastTest!.matches(f.state.directory.active!), isTrue);
      expect(f.state.directory.active!.tested, isTrue);
    },
  );
  test(
    'new vendor draft remains reachable after testing active snapshot',
    () async {
      await f.seed();
      await f.controller.load();
      f.controller.create(
        'new synthetic vendor',
        'https://example.test/v1',
        TranslationProtocol.chatCompletions,
      );
      f.controller.openVendor(f.state.directory.active!, snapshot: true);
      await f.controller.test();
      f.controller.closeSnapshot();
      expect(f.controller.pendingVendor!.name, 'new synthetic vendor');
    },
  );
  test('empty restore makes no network request', () async {
    await f.controller.load();
    expect(f.state.directory.vendors, isEmpty);
    expect(f.gateway.tests + f.gateway.discoveries, 0);
  });
  test('pending save preserves active immutable config and key', () async {
    await f.seed();
    await f.edit();
    final active = f.state.directory.active!;
    f.controller.change(baseUrl: 'https://pending.example/v1');
    f.controller.replaceKey('DEMO-REPLACEMENT');
    expect(f.state.draft!.testedModels, isEmpty);
    expect(await f.controller.save(), isTrue);
    expect(f.state.directory.active!.baseUrl, active.baseUrl);
    expect(
      await f.repository.credential(active.credentialRef!),
      'DEMO-NOT-A-KEY',
    );
    expect(
      f.state.directory.vendors.first.baseUrl,
      'https://pending.example/v1',
    );
    expect(await f.controller.save(activate: true), isFalse);
  });
  test(
    'test success is not activation; explicit atomic save activates',
    () async {
      await f.seed();
      await f.edit();
      f.controller.selectModel('translate-fast');
      await f.controller.test();
      expect(f.state.reply!.text, '早上好。');
      expect(f.state.directory.active!.selectedModel, 'translate-standard');
      expect(await f.controller.save(activate: true), isTrue);
      final loaded = await f.repository.read();
      expect(loaded.active!.selectedModel, 'translate-fast');
    },
  );
  test('display name keeps validation; request fields invalidate it', () async {
    await f.seed();
    await f.edit();
    final version = f.state.draft!.version;
    f.controller.change(name: 'synthetic renamed');
    expect(f.state.draft!.tested, isTrue);
    expect(f.state.draft!.version, version);
    f.controller.replaceKey('DEMO-NEW');
    expect(f.state.draft!.tested, isFalse);
    expect(f.state.reply, isNull);
  });
  test('protocol and origin change never reuse credentials', () async {
    await f.seed();
    await f.edit();
    f.controller.change(protocol: TranslationProtocol.anthropic);
    expect(f.state.draft!.credentialRef, isNull);
    await f.controller.test();
    expect(f.state.failure, TranslationFailure.unsupported);
    expect(f.gateway.tests, 0);
  });
  test(
    'model ids are scoped by vendor; switching filter does not activate',
    () async {
      await f.seed(three: true);
      await f.edit();
      final first = f.state.directory.active!;
      f.controller.openVendor(f.state.directory.vendors[1]);
      expect(f.state.directory.active!.id, first.id);
      await f.controller.test();
      expect(f.gateway.last!.id, 'synthetic-backup');
      expect(f.state.directory.active!.id, first.id);
    },
  );
  test('cancel ignores late successful reply and permits next test', () async {
    await f.seed();
    await f.edit();
    f.controller.selectModel('translate-fast');
    f.gateway.pendingTest = Completer();
    final work = f.controller.test();
    await Future<void>.delayed(Duration.zero);
    f.controller.cancel();
    expect(f.gateway.signal!.isCancelled, isTrue);
    f.gateway.pendingTest!.complete(
      const TranslationTestReply('synthetic late', Duration.zero),
    );
    await work;
    expect(f.state.reply, isNull);
    expect(f.state.draft!.tested, isFalse);
    f.gateway.pendingTest = null;
    await f.controller.test();
    expect(f.state.draft!.tested, isTrue);
  });
  test('changed selection cannot accept prior test proof', () async {
    await f.seed();
    await f.edit();
    f.gateway.pendingTest = Completer();
    final work = f.controller.test();
    await Future<void>.delayed(Duration.zero);
    f.controller.selectModel('translate-fast');
    f.gateway.pendingTest!.complete(
      const TranslationTestReply('late', Duration.zero),
    );
    await work;
    expect(f.state.reply, isNull);
    expect(f.state.draft!.tested, isFalse);
  });
  test('failed discovery keeps list and does not test or activate', () async {
    await f.seed();
    await f.edit();
    f.gateway.failure = TranslationFailure.rateLimited;
    await f.controller.discover();
    expect(f.state.draft!.models.length, 2);
    expect(f.gateway.tests, 0);
    expect(f.state.failure, TranslationFailure.rateLimited);
  });
  test('empty discovery preserves manual models', () async {
    await f.seed();
    await f.edit();
    f.gateway.found = [];
    await f.controller.discover();
    expect(f.state.discoveryEmpty, isTrue);
    expect(f.state.draft!.models.length, 2);
  });
  test('late discovery on old vendor is ignored', () async {
    await f.seed(three: true);
    await f.edit();
    f.gateway.pendingDiscovery = Completer();
    final work = f.controller.discover();
    await Future<void>.delayed(Duration.zero);
    f.controller.openVendor(f.state.directory.vendors[1]);
    f.gateway.pendingDiscovery!.complete(const [
      TranslationModel('late-model'),
    ]);
    await work;
    expect(f.state.draft!.models.any((m) => m.id == 'late-model'), isFalse);
  });
  test(
    'duplicate and whitespace ids rejected; custom addition remains untested',
    () async {
      await f.seed();
      await f.edit();
      expect(f.controller.addModel('translate-standard', 'duplicate'), isFalse);
      expect(f.controller.addModel('invalid model', ''), isFalse);
      expect(f.controller.addModel('vendor/model:version', 'My model'), isTrue);
      expect(f.state.draft!.tested, isFalse);
      expect(f.state.directory.active!.selectedModel, 'translate-standard');
    },
  );
  test('failed save preserves form, proof and active selection', () async {
    await f.seed();
    await f.edit();
    f.controller.selectModel('translate-fast');
    await f.controller.test();
    f.failWrite = true;
    expect(await f.controller.save(activate: true), isFalse);
    expect(f.state.reply, isNotNull);
    expect(f.state.draft!.tested, isTrue);
    expect(f.state.directory.active!.selectedModel, 'translate-standard');
    f.failWrite = false;
    expect(await f.controller.save(activate: true), isTrue);
  });
  test(
    'lost write acknowledgement is reconciled without duplicate write',
    () async {
      await f.seed();
      await f.edit();
      f.loseAck = true;
      final before = f.writes;
      expect(await f.controller.save(), isTrue);
      expect(f.writes, before + 1);
      expect(f.state.failure, isNull);
    },
  );
  test('revision conflict locks writes until explicit reload', () async {
    await f.seed();
    await f.edit();
    final old = await f.repository.read();
    await f.repository.save(old, expectedRevision: old.revision);
    expect(await f.controller.save(), isFalse);
    expect(f.state.mustReload, isTrue);
    expect(await f.controller.save(), isFalse);
    await f.controller.load(reset: true);
    expect(f.state.mustReload, isFalse);
  });
  test('restore failure does not automatically loop', () async {
    f.failRead = true;
    await f.controller.load();
    final reads = f.reads;
    await f.controller.load();
    expect(f.reads, reads);
    f.failRead = false;
    await f.controller.load(reset: true);
    expect(f.state.mustReload, isFalse);
  });
  test('explicit no-auth has no credential and still requires test', () async {
    f.controller.create(
      'synthetic local',
      'https://synthetic.example/v1',
      TranslationProtocol.chatCompletions,
    );
    f.controller.change(requiresKey: false);
    f.controller.addModel('m', '');
    await f.controller.test();
    expect(f.gateway.lastKey, isNull);
    expect(await f.controller.save(activate: true), isTrue);
  });
  test('session drafts remain separate and discard clears all', () async {
    await f.seed(three: true);
    await f.edit();
    f.controller.change(name: 'pending name');
    f.controller.replaceKey('DEMO-PENDING');
    f.controller.openVendor(f.state.directory.vendors[1]);
    f.controller.openVendor(f.state.directory.vendors.first);
    expect(f.state.draft!.name, 'pending name');
    await f.controller.test();
    expect(f.gateway.lastKey, 'DEMO-PENDING');
    f.controller.discardSession();
    expect(f.state.draft, isNull);
    expect(f.controller.hasDrafts, isFalse);
  });
  test('network timeout cancels and ignores eventual reply', () async {
    final short = TranslationFixture(timeout: const Duration(milliseconds: 10));
    addTearDown(short.dispose);
    await short.seed();
    await short.edit();
    short.gateway.pendingTest = Completer();
    await short.controller.test();
    expect(short.state.failure, TranslationFailure.timeout);
    expect(short.gateway.signal!.isCancelled, isTrue);
    short.gateway.pendingTest!.complete(
      const TranslationTestReply('late', Duration.zero),
    );
    await Future<void>.delayed(Duration.zero);
    expect(short.state.reply, isNull);
  });
  test('unknown in-flight save cannot be replayed or reloaded early', () async {
    final short = TranslationFixture(timeout: const Duration(milliseconds: 10));
    addTearDown(short.dispose);
    await short.seed();
    await short.edit();
    short.pendingWrite = Completer();
    expect(await short.controller.save(), isFalse);
    expect(short.state.failure, TranslationFailure.unknown);
    final reads = short.reads;
    await short.controller.load(reset: true);
    expect(short.reads, reads);
    expect(await short.controller.save(), isFalse);
    short.pendingWrite!.complete();
    await Future<void>.delayed(Duration.zero);
    await short.controller.load(reset: true);
    expect(short.state.mustReload, isFalse);
  });
}
