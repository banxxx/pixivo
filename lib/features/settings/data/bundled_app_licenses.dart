import 'package:flutter/foundation.dart';

import '../domain/app_license.dart';

/// Display metadata follows the committed SDK baseline and pubspec.lock.
/// Full notices always come from the application's bundled license registry.
const featuredLicenseMetadata = [
  (
    name: 'Flutter',
    version: '3.50.1',
    spdx: 'BSD-3-Clause',
    group: 'framework',
  ),
  (name: 'flutter_riverpod', version: '3.5.0', spdx: 'MIT', group: 'framework'),
  (
    name: 'go_router',
    version: '18.1.5',
    spdx: 'BSD-3-Clause',
    group: 'framework',
  ),
  (name: 'dio', version: '5.11.1', spdx: 'MIT', group: 'data'),
  (name: 'html', version: '0.15.7', spdx: 'BSD-3-Clause', group: 'data'),
  (
    name: 'json_annotation',
    version: '4.12.0',
    spdx: 'BSD-3-Clause',
    group: 'data',
  ),
  (
    name: 'flutter_staggered_grid_view',
    version: '0.7.0',
    spdx: 'MIT',
    group: 'interface',
  ),
  (name: 'material_ui', version: '1.12.0', spdx: 'MIT', group: 'interface'),
  (
    name: 'flutter_localizations',
    version: 'SDK',
    spdx: 'BSD-3-Clause',
    group: 'interface',
  ),
];

final class BundledAppLicenseReader implements AppLicenseReader {
  BundledAppLicenseReader({Stream<LicenseEntry> Function()? entries})
    : _entries = entries ?? (() => LicenseRegistry.licenses);
  final Stream<LicenseEntry> Function() _entries;
  @override
  Future<List<AppLicense>> read() async {
    final notices = <String, Set<String>>{};
    await for (final entry in _entries()) {
      final body = entry.paragraphs.map((p) => p.text).join('\n\n');
      if (body.trim().isEmpty) continue;
      for (final name in entry.packages) {
        final key = name.toLowerCase() == 'flutter' ? 'Flutter' : name;
        (notices[key] ??= {}).add(body);
      }
    }
    if (notices.isEmpty) return const [];
    final result = <AppLicense>[];
    for (final metadata in featuredLicenseMetadata) {
      // Flutter SDK libraries share the SDK's notice if not separately listed.
      final body =
          notices.remove(metadata.name) ??
          (metadata.name == 'flutter_localizations'
              ? result.where((l) => l.name == 'Flutter').firstOrNull?.notices
              : null);
      result.add(
        AppLicense(
          name: metadata.name,
          version: metadata.version,
          spdx: metadata.spdx,
          group: metadata.group,
          notices: body ?? const [],
        ),
      );
    }
    final names = notices.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    result.addAll(
      names.map((name) => AppLicense(name: name, notices: notices[name]!)),
    );
    return List.unmodifiable(result);
  }
}
