import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/novel.dart';

const _invalid = AppFailure(AppFailureKind.invalidData);

/// Extract only a JSON object; never run page JavaScript or load a WebView.
Map<String, dynamic> extractNovelData(String html, String id) {
  if (html.length > 4 * 1024 * 1024) throw _invalid;
  final starts = RegExp(r'\bnovel\s*:\s*\{').allMatches(html).toList();
  Map<String, dynamic>? result;
  for (final start in starts.take(16)) {
    final begin = start.end - 1;
    var depth = 0;
    var quoted = false, escaped = false;
    for (var i = begin; i < html.length; i++) {
      final char = html[i];
      if (quoted) {
        if (escaped) {
          escaped = false;
        } else if (char == r'\') {
          escaped = true;
        } else if (char == '"') {
          quoted = false;
        }
        continue;
      }
      if (char == '"') {
        quoted = true;
      } else if (char == '{') {
        depth++;
      } else if (char == '}' && --depth == 0) {
        if (!RegExp(r'^\s*,\s*isOwnWork\s*:').hasMatch(html.substring(i + 1))) {
          break;
        }
        try {
          final data = jsonDecode(html.substring(begin, i + 1));
          if (data is! Map<String, dynamic> ||
              data['id'].toString() != id ||
              data['text'] is! String) {
            break;
          }
          if (result != null) throw _invalid;
          result = data;
        } on FormatException {
          /* Non-JSON page data is not executable content. */
        }
        break;
      }
    }
  }
  if (result == null) throw _invalid;
  return result;
}

final class NovelTextParser {
  static const maxCharacters = 1000000;
  static const maxBlocks = 12000;
  static final _token = RegExp(
    r'\[\[(?:rb|jumpuri):[^\r\n]*?\]\]|\[(?:chapter:[^\]\r\n]*|newpage|jump:\d+|pixivimage:[^\]\r\n]+|uploadedimage:[^\]\r\n]+)\]',
  );

  NovelDocument parse(
    String id,
    String text, {
    NovelNeighbor? previous,
    NovelNeighbor? next,
  }) {
    if (text.length > maxCharacters) throw _invalid;
    final blocks = <NovelBlock>[];
    void add(NovelBlock block) {
      if (blocks.length >= maxBlocks) throw _invalid;
      blocks.add(block);
    }

    void prose(int start, int end) {
      var at = start;
      while (at < end) {
        var until = (at + 400).clamp(0, end);
        final newline = text.indexOf('\n', at);
        if (newline >= at && newline < until) until = newline + 1;
        // Never split a surrogate pair between two reading blocks.
        if (until < end &&
            text.codeUnitAt(until - 1) >= 0xd800 &&
            text.codeUnitAt(until - 1) <= 0xdbff) {
          until--;
        }
        add(
          NovelBlock(
            kind: NovelBlockKind.text,
            text: text.substring(at, until),
            offset: at,
          ),
        );
        at = until;
      }
    }

    var position = 0;
    for (final match in _token.allMatches(text)) {
      prose(position, match.start);
      final value = match.group(0)!;
      var kind = NovelBlockKind.text;
      var label = value;
      Uri? uri;
      String? target;
      int? page;
      if (value == '[newpage]') {
        kind = NovelBlockKind.pageBreak;
        label = '分页';
      } else if (value.startsWith('[chapter:')) {
        kind = NovelBlockKind.heading;
        label = value.substring(9, value.length - 1);
      } else if (value.startsWith('[[rb:')) {
        kind = NovelBlockKind.ruby;
        label =
            '${value.substring(5, value.length - 2).replaceFirst(' > ', '（')}）';
      } else if (value.startsWith('[[jumpuri:')) {
        final parts = value.substring(10, value.length - 2).split(' > ');
        final candidate = parts.length == 2
            ? Uri.tryParse(parts.last.trim())
            : null;
        if (candidate != null &&
            {'https', 'http'}.contains(candidate.scheme) &&
            candidate.host.isNotEmpty &&
            candidate.userInfo.isEmpty) {
          kind = NovelBlockKind.link;
          label = parts.first;
          uri = candidate;
        }
      } else if (value.startsWith('[pixivimage:')) {
        final found = RegExp(r'^\[pixivimage:([1-9]\d*)(?:-([1-9]\d*))?\]$')
            .firstMatch(value);
        if (found != null) {
          kind = NovelBlockKind.artwork;
          target = found.group(1);
          page = int.tryParse(found.group(2) ?? '1');
          label = '查看插图作品';
        }
      } else if (value.startsWith('[uploadedimage:')) {
        kind = NovelBlockKind.missingImage;
        label = '此插图暂无可用图片地址';
      } else if (value.startsWith('[jump:')) {
        kind = NovelBlockKind.jump;
        page = int.tryParse(value.substring(6, value.length - 1));
        label = '跳至第 $page 页';
      }
      add(
        NovelBlock(
          kind: kind,
          text: label,
          offset: match.start,
          uri: uri,
          targetId: target,
          targetPage: page,
        ),
      );
      position = match.end;
    }
    prose(position, text.length);
    if (blocks.isEmpty) {
      add(const NovelBlock(kind: NovelBlockKind.text, text: '', offset: 0));
    }
    return NovelDocument(
      id: id,
      blocks: blocks,
      length: text.length,
      fingerprint: sha256.convert(utf8.encode(text)).toString(),
      previous: previous,
      next: next,
    );
  }
}
