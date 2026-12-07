import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/data/platform_artwork_link_actions.dart';
import 'package:pixivo/features/artworks/domain/artwork_link_actions.dart';

void main() {
  test('only positive numeric IDs produce a trusted artwork URL', () {
    expect(
      officialArtworkUri('100000001').toString(),
      'https://www.pixiv.net/artworks/100000001',
    );
    for (final id in [
      '',
      '0',
      '-1',
      '01',
      '1/2',
      'https://example.test',
      '1?x=2',
      '1\n',
    ]) {
      expect(() => officialArtworkUri(id), throwsArgumentError);
    }
  });
  test('adapter writes selected URL and launches exact trusted host', () async {
    final writes = <String>[], opens = <Uri>[];
    final actions = PlatformArtworkLinkActions(
      copy: (s) async {
        writes.add(s);
      },
      launch: (u) async {
        opens.add(u);
        return false;
      },
    );
    await actions.copyLink('100000001');
    expect(writes, ['https://www.pixiv.net/artworks/100000001']);
    expect(await actions.open('100000001'), isFalse);
    expect(opens.single, officialArtworkUri('100000001'));
  });
  test('invalid links never reach injected platform writers', () {
    var calls = 0;
    final actions = PlatformArtworkLinkActions(
      copy: (_) async {
        calls++;
      },
      launch: (_) async {
        calls++;
        return true;
      },
    );
    expect(() => actions.copyLink('evil/path'), throwsArgumentError);
    expect(() => actions.open('0'), throwsArgumentError);
    expect(calls, 0);
  });
}
