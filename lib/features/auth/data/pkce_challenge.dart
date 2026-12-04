import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// One-use PKCE proof, kept in memory until its browser attempt completes.
final class PkceChallenge {
  PkceChallenge.fromVerifier(this.verifier) {
    if (!RegExp(r'^[A-Za-z0-9._~-]{43,128}$').hasMatch(verifier)) {
      throw ArgumentError('Invalid PKCE verifier.');
    }
  }

  factory PkceChallenge.generate({Random? random}) =>
      PkceChallenge.fromVerifier(randomOAuthValue(random: random));

  final String verifier;

  String get challenge => base64Url
      .encode(sha256.convert(ascii.encode(verifier)).bytes)
      .replaceAll('=', '');

  @override
  String toString() => 'PkceChallenge';
}

String randomOAuthValue({Random? random}) {
  final generator = random ?? Random.secure();
  return base64Url
      .encode(List<int>.generate(32, (_) => generator.nextInt(256)))
      .replaceAll('=', '');
}
