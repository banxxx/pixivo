import 'dart:io' show HttpException;

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/pixiv_connection.dart';

void main() {
  PixivConnection connection(String? port, {bool debug = true}) =>
      PixivConnection.forBuild(androidDebug: debug, emulatorProxyPort: port);
  final auth = Uri.https('oauth.secure.pixiv.net', '/auth/token');

  test('only an explicit Android debug port enables the emulator proxy', () {
    for (final candidate in [
      connection(null),
      connection(''),
      connection('12345', debug: false),
      connection('invalid', debug: false),
    ]) {
      expect(candidate.mode, PixivConnectionMode.standard);
      expect(candidate.proxyFor(auth), 'DIRECT');
    }
    for (final port in ['1', '12345', '65535']) {
      final candidate = connection(port);
      expect(candidate.mode, PixivConnectionMode.emulatorProxy);
      for (final host in [
        'oauth.secure.pixiv.net',
        'app-api.pixiv.net',
        'i.pximg.net',
        's.pximg.net',
      ]) {
        expect(
          candidate.proxyFor(Uri.https(host, '/')),
          'PROXY 10.0.2.2:$port',
        );
      }
    }
  });

  test('malformed ports fail closed and cannot inject another route', () {
    for (final port in [
      '0',
      '65536',
      '-1',
      '+80',
      ' 8080',
      '80\n',
      '80; DIRECT',
      '80:80',
    ]) {
      final candidate = connection(port);
      expect(candidate.mode, PixivConnectionMode.invalidProxy, reason: port);
      expect(() => candidate.proxyFor(auth), throwsA(isA<HttpException>()));
    }
  });

  test('only exact official HTTPS origins are eligible', () {
    final candidate = connection('12345');
    for (final host in [
      'mirror.example.invalid',
      'i.pximg.net.example.invalid',
      'www.pixiv.net',
    ]) {
      expect(candidate.proxyFor(Uri.https(host, '/')), 'DIRECT');
    }
    for (final target in [
      auth.replace(scheme: 'http'),
      auth.replace(port: 8443),
      auth.replace(userInfo: 'synthetic'),
    ]) {
      expect(() => candidate.proxyFor(target), throwsA(isA<HttpException>()));
    }
  });

  test('pool ownership stays local to each client', () {
    for (final candidate in [connection(null), connection('12345')]) {
      final first = candidate.createAdapter(),
          second = candidate.createAdapter();
      addTearDown(first.close);
      addTearDown(second.close);
      expect(first, isNot(same(second)));
    }
  });
}
