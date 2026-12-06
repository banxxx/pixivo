import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/presentation/novel_reader_page.dart';

void main() {
  final parser = NovelTextParser();
  test('extracts JSON with quoted delimiters and refuses execution', () {
    final text = '引号 " 和 }，novel: { ，isOwnWork:，换行\n尾声';
    final page =
        'prefix novel: ${jsonEncode({'id': '81', 'text': text})}, isOwnWork: false; suffix';
    expect(extractNovelData(page, '81')['text'], text);
    expect(
      () =>
          extractNovelData('novel: {id:81,text:run()}, isOwnWork:false', '81'),
      throwsA(isA<AppFailure>()),
    );
    expect(() => extractNovelData(page, '82'), throwsA(isA<AppFailure>()));
    expect(
      () => extractNovelData('$page $page', '81'),
      throwsA(isA<AppFailure>()),
    );
  });
  test('empty body and empty chapters remain navigable', () {
    expect(parser.parse('81', '').blocks, hasLength(1));
    final d = parser.parse('81', '[chapter:][newpage][chapter:末尾]');
    expect(d.blocks.map((b) => b.kind), [
      NovelBlockKind.heading,
      NovelBlockKind.pageBreak,
      NovelBlockKind.heading,
    ]);
    expect(novelReadingSections(d).expand((s) => s), [0, 1, 2]);
  });
  test('known tokens keep source positions and unknown syntax remains literal', () {
    const text =
        '前文\n[chapter:章节]\n[[rb:漢字 > かんじ]][newpage][jump:2][pixivimage:123-2][uploadedimage:7][unknown:keep]';
    final d = parser.parse('81', text);
    expect(
      d.blocks.where((b) => b.kind == NovelBlockKind.heading).single.text,
      '章节',
    );
    expect(
      d.blocks.where((b) => b.kind == NovelBlockKind.ruby).single.text,
      '漢字（かんじ）',
    );
    expect(
      d.blocks.where((b) => b.kind == NovelBlockKind.artwork).single.targetId,
      '123',
    );
    expect(
      d.blocks.where((b) => b.kind == NovelBlockKind.missingImage),
      hasLength(1),
    );
    expect(d.blocks.last.text, '[unknown:keep]');
    for (final b in d.blocks) {
      expect(d.blocks[d.blockAt(b.offset)].offset, b.offset);
    }
  });
  for (final url in [
    'javascript:run()',
    'data:text/html,payload',
    'file:///private',
    'https://user@external.invalid/',
  ]) {
    test('unsupported link is inert: $url', () {
      final d = parser.parse('81', '[[jumpuri:label > $url]]');
      expect(d.blocks.single.kind, NovelBlockKind.text);
      expect(d.blocks.single.uri, isNull);
    });
  }
  test(
    'web links are explicit actions and prose is never rendered as HTML',
    () {
      final d = parser.parse(
        '81',
        '<script>test</script>[[jumpuri:链接 > https://external.invalid/path]]',
      );
      expect(d.blocks.first.text, '<script>test</script>');
      expect(d.blocks.last.uri!.host, 'external.invalid');
    },
  );
  test('long body stays bounded and never splits Unicode surrogate pairs', () {
    final text = List.filled(1000, '这是合成的长正文🌿\n').join();
    final d = parser.parse('81', text);
    expect(d.blocks.map((b) => b.text).join(), text);
    for (final b in d.blocks) {
      expect(utf8.decode(utf8.encode(b.text)), b.text);
    }
    expect(novelReadingSections(d).expand((s) => s).length, d.blocks.length);
    expect(d.blockAt(text.length + 100), d.blocks.length - 1);
    expect(d.blockAt(-10), 0);
  });
  test('content change invalidates fingerprint without using layout', () {
    final a = parser.parse('81', '长正文'),
        b = parser.parse('81', '长正文'),
        c = parser.parse('81', '正文修改');
    expect(a.fingerprint, b.fingerprint);
    expect(a.fingerprint, isNot(c.fingerprint));
  });
  test('character and block budgets reject excessive input', () {
    expect(
      () => parser.parse('81', 'a' * (NovelTextParser.maxCharacters + 1)),
      throwsA(isA<AppFailure>()),
    );
    expect(
      () => parser.parse('81', '\n' * (NovelTextParser.maxBlocks + 1)),
      throwsA(isA<AppFailure>()),
    );
    expect(
      () => extractNovelData('x' * (4 * 1024 * 1024 + 1), '81'),
      throwsA(isA<AppFailure>()),
    );
  });
}
