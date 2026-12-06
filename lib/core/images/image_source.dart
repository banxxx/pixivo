import 'dart:convert';

import '../errors/app_failure.dart';

/// Only registered image origins can enter a mapping. API URLs are never valid.
final class RegisteredImageUri {
  RegisteredImageUri(Uri uri, Set<String> hosts) : value = uri {
    if (uri.scheme != 'https' ||
        !hosts.contains(uri.host) ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path.isEmpty ||
        uri.path == '/' ||
        RegExp(r'[\x00-\x20\x7f\\]').hasMatch(uri.toString())) {
      throw const FormatException('Invalid registered image');
    }
  }
  final Uri value;
}

sealed class ImageSourceMapping {
  const ImageSourceMapping();
  String get canonical;
  Uri? get origin;
  Uri map(RegisteredImageUri image);
}

final class OriginalImageMapping extends ImageSourceMapping {
  const OriginalImageMapping();
  @override
  String get canonical => 'original';
  @override
  Uri? get origin => null;
  @override
  Uri map(RegisteredImageUri image) => image.value;
}

Uri _target(String value) {
  if (value.trim() != value ||
      RegExp(r'[\x00-\x20\x7f\\]').hasMatch(value) ||
      RegExp(r'%(?![0-9a-fA-F]{2})').hasMatch(value)) {
    throw const FormatException('Invalid image target');
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      uri.port < 1 ||
      uri.port > 65535 ||
      uri.host.endsWith('.')) {
    throw const FormatException('Invalid image target');
  }
  return uri;
}

final class BaseImageMapping extends ImageSourceMapping {
  factory BaseImageMapping(String address) {
    final uri = _target(address);
    if (uri.hasQuery || address.contains('{') || address.contains('}')) {
      throw const FormatException('Invalid base image target');
    }
    final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return BaseImageMapping._(Uri.parse('${uri.origin}$path'));
  }
  const BaseImageMapping._(this.base);
  final Uri base;
  @override
  Uri get origin => Uri.parse(base.origin);
  @override
  String get canonical => 'base:$base';
  @override
  Uri map(RegisteredImageUri image) {
    final uri = image.value;
    // path/query are already escaped; concatenating them avoids double encoding.
    return Uri.parse('$base${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}');
  }
}

final class TemplateImageMapping extends ImageSourceMapping {
  factory TemplateImageMapping(String template) {
    final matches = RegExp(r'\{([^{}]*)\}').allMatches(template).toList();
    final masked = template.replaceAll(RegExp(r'\{[^{}]*\}'), 'sample');
    if (matches.isEmpty ||
        masked.contains('{') ||
        masked.contains('}') ||
        matches.any(
          (m) => !const {
            'path',
            'url',
            'url_encoded',
            'url_base64',
          }.contains(m.group(1)),
        )) {
      throw const FormatException('Invalid image template variable');
    }
    final uri = _target(masked);
    final authorityEnd = template.indexOf(RegExp(r'[/?:#]'), 8);
    // The first delimiter after https:// must end the literal authority.
    final authority = RegExp(r'^https://([^/?#]+)').firstMatch(template);
    if (authorityEnd < 0 ||
        authority == null ||
        authority.group(1)!.contains('{') ||
        authority.group(1)!.contains('}')) {
      throw const FormatException('Image template origin must be fixed');
    }
    final prefix = authority.group(0)!;
    final suffix = template.substring(prefix.length);
    return TemplateImageMapping._(
      '${uri.origin}${suffix.startsWith('?') ? '/' : ''}$suffix',
      Uri.parse(uri.origin),
    );
  }
  const TemplateImageMapping._(this.template, this.origin);
  final String template;
  @override
  final Uri origin;
  @override
  String get canonical => 'template:$template';
  @override
  Uri map(RegisteredImageUri image) {
    final raw = image.value.toString();
    final value = template.replaceAllMapped(
      RegExp(r'\{([^{}]*)\}'),
      (m) => switch (m.group(1)) {
        'path' => image.value.path,
        'url' => raw,
        'url_encoded' => Uri.encodeComponent(raw),
        'url_base64' => base64Url.encode(utf8.encode(raw)).replaceAll('=', ''),
        _ => throw const FormatException('Invalid image template variable'),
      },
    );
    final mapped = _target(value);
    if (mapped.origin != origin.toString()) {
      throw const FormatException('Image template changed origin');
    }
    return mapped;
  }
}

enum ImageSourceKind { official, builtIn, custom }

/// Public routing metadata. requestId is an opaque reference, never a secret.
final class ImageSource {
  ImageSource({
    required this.id,
    required this.label,
    required this.kind,
    required this.mapping,
    required this.revision,
    Set<String> imageHosts = const {'i.pximg.net', 's.pximg.net'},
    Set<Uri> redirectOrigins = const {},
    this.verifiedRevision,
    this.allowBackup = false,
    this.requestId,
  }) : imageHosts = Set.unmodifiable(imageHosts),
       redirectOrigins = Set.unmodifiable(redirectOrigins) {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,64}$').hasMatch(id) ||
        revision.isEmpty ||
        label.trim().isEmpty ||
        imageHosts.isEmpty ||
        (kind != ImageSourceKind.official && mapping.origin == null) ||
        (kind == ImageSourceKind.official &&
            mapping is! OriginalImageMapping)) {
      throw const FormatException('Invalid image source');
    }
    for (final origin in redirectOrigins) {
      if (_target(origin.toString()).origin != origin.toString()) {
        throw const FormatException('Invalid redirect origin');
      }
    }
  }
  final String id, label, revision;
  final ImageSourceKind kind;
  final ImageSourceMapping mapping;
  final Set<String> imageHosts;
  final Set<Uri> redirectOrigins;
  final String? verifiedRevision;
  final bool allowBackup;
  final String? requestId;
  bool get selectable =>
      kind != ImageSourceKind.custom || verifiedRevision == revision;
  bool get backup =>
      selectable && (kind != ImageSourceKind.custom || allowBackup);
  String get cacheIdentity => jsonEncode([
    id,
    revision,
    mapping.canonical,
    [...imageHosts]..sort(),
    redirectOrigins.map((o) => o.toString()).toList()..sort(),
    verifiedRevision,
    allowBackup,
    requestId,
  ]);
}

final class ImageSourceRegistry {
  ImageSourceRegistry({
    required this.revision,
    required List<ImageSource> sources,
  }) : sources = List.unmodifiable(sources) {
    if (sources.map((s) => s.id).toSet().length != sources.length ||
        sources.where((s) => s.kind == ImageSourceKind.builtIn).length > 3 ||
        sources.where((s) => s.kind == ImageSourceKind.official).length > 1 ||
        sources.where((s) => s.kind == ImageSourceKind.custom).length > 5) {
      throw const FormatException('Invalid image source registry');
    }
    final customMappings = sources
        .where((s) => s.kind == ImageSourceKind.custom)
        .map((s) => '${s.mapping.canonical}|${s.requestId ?? 'public'}')
        .toList();
    if (customMappings.toSet().length != customMappings.length) {
      throw const FormatException('Duplicate image source');
    }
  }
  factory ImageSourceRegistry.official() => ImageSourceRegistry(
    revision: 'official-v1',
    sources: [
      ImageSource(
        id: 'official',
        label: 'Pixiv 官方图片源',
        kind: ImageSourceKind.official,
        mapping: const OriginalImageMapping(),
        revision: '1',
      ),
    ],
  );
  final String revision;
  final List<ImageSource> sources;
  ImageSource? source(String id) {
    for (final source in sources) {
      if (source.id == id) return source;
    }
    return null;
  }
}

final class ImageSourceSelection {
  const ImageSourceSelection({
    this.preferredId = 'official',
    this.automatic = false,
    this.fixedId,
  });
  final String preferredId;
  final bool automatic;
  final String? fixedId;
  String get selectedId => automatic ? preferredId : fixedId ?? preferredId;
}

final class ImageRoutePlan {
  ImageRoutePlan(this.registry, this.selection);
  final ImageSourceRegistry registry;
  final ImageSourceSelection selection;
  String get cacheIdentity => jsonEncode([
    registry.revision,
    registry.sources.map((s) => s.cacheIdentity).toList(),
    selection.preferredId,
    selection.automatic,
    selection.fixedId,
  ]);
  List<ImageSource> candidates(RegisteredImageUri image) {
    final selected = registry.source(selection.selectedId);
    if (selected == null ||
        !selected.selectable ||
        !selected.imageHosts.contains(image.value.host)) {
      return const [];
    }
    return [
      selected,
      if (selection.automatic)
        ...registry.sources.where(
          (s) =>
              s.id != selected.id &&
              s.backup &&
              s.imageHosts.contains(image.value.host),
        ),
    ];
  }
}

final class ImageRouteResult {
  ImageRouteResult({
    required Iterable<String> attempted,
    this.actualId,
    this.failed = false,
    Map<String, AppFailureKind> failures = const {},
  }) : attempted = List.unmodifiable(attempted),
       failures = Map.unmodifiable(failures);
  final List<String> attempted;
  final String? actualId;
  final bool failed;
  final Map<String, AppFailureKind> failures;
}
