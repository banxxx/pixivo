import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Only these non-sensitive source directories are inspected. No runtime
// settings, build output, auth configuration or user storage is accessed.
void main() {
  Iterable<String> directives(File file) sync* {
    final pattern = RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''');
    for (final match in pattern.allMatches(file.readAsStringSync())) {
      yield match.group(1)!;
    }
  }

  Iterable<File> sources(String directory) =>
      Directory(directory)
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));

  test('tag application and domain do not import platform adapters', () {
    for (final layer in ['application', 'domain']) {
      for (final file in sources('lib/features/tags/$layer')) {
        for (final uri in directives(file)) {
          expect(
            uri.contains('/data/') || uri.contains('/app/'),
            isFalse,
            reason: '${file.path}: $uri',
          );
          if (uri.startsWith('package:')) {
            expect(
              layer == 'application' &&
                  uri.startsWith('package:flutter_riverpod/'),
              isTrue,
              reason: '${file.path}: $uri',
            );
          }
        }
      }
    }
  });

  test(
    'settings application depends on contracts, not platform or data code',
    () {
      for (final file in sources('lib/features/settings/application')) {
        for (final uri in directives(file)) {
          expect(uri.contains('/data/'), isFalse, reason: '${file.path}: $uri');
          if (uri.startsWith('package:')) {
            expect(
              uri.startsWith('package:flutter_riverpod/'),
              isTrue,
              reason: '${file.path}: $uri',
            );
          }
        }
      }
    },
  );
  test('settings domain is independent of Flutter and concrete adapters', () {
    for (final file in sources('lib/features/settings/domain')) {
      for (final uri in directives(file)) {
        expect(
          uri.startsWith('package:') ||
              uri.contains('/data/') ||
              uri.contains('/application/'),
          isFalse,
          reason: '${file.path}: $uri',
        );
      }
    }
  });
  test(
    'shared visual components do not reach into features or app composition',
    () {
      for (final file in sources('lib/shared')) {
        for (final uri in directives(file)) {
          expect(
            uri.contains('/features/') || uri.contains('/app/'),
            isFalse,
            reason: '${file.path}: $uri',
          );
        }
      }
    },
  );
}
