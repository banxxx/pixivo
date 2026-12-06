import '../../../core/images/image_source.dart';
import '../../../core/images/image_request_config.dart';
import 'image_source_probe.dart';

enum ImageMappingMode { base, template }

enum CustomImageTestStatus {
  idle,
  running,
  passed,
  timeout,
  authentication,
  invalidImage,
  redirect,
  unavailable,
  cancelled,
  stale,
  unconfigured,
}

/// Public fields only. No authentication values or arbitrary request headers.
final class ImageSourceDraft {
  const ImageSourceDraft({
    this.name = '',
    this.baseAddress = '',
    this.template = '',
    this.mode = ImageMappingMode.base,
    this.allowBackup = false,
  });
  factory ImageSourceDraft.fromSource(ImageSource source) => ImageSourceDraft(
    name: source.label,
    allowBackup: source.allowBackup,
    mode: source.mapping is TemplateImageMapping
        ? ImageMappingMode.template
        : ImageMappingMode.base,
    baseAddress: source.mapping is BaseImageMapping
        ? (source.mapping as BaseImageMapping).base.toString()
        : '',
    template: source.mapping is TemplateImageMapping
        ? (source.mapping as TemplateImageMapping).template
        : '',
  );
  final String name, baseAddress, template;
  final ImageMappingMode mode;
  final bool allowBackup;
  String get address => mode == ImageMappingMode.base ? baseAddress : template;
  ImageSourceMapping? get mapping {
    if (address.trim().isEmpty || address.length > 2048 || name.length > 80) {
      return null;
    }
    try {
      return mode == ImageMappingMode.base
          ? BaseImageMapping(address.trim())
          : TemplateImageMapping(address.trim());
    } on FormatException {
      return null;
    }
  }

  ImageSourceDraft copyWith({
    String? name,
    String? baseAddress,
    String? template,
    ImageMappingMode? mode,
    bool? allowBackup,
  }) => ImageSourceDraft(
    name: name ?? this.name,
    baseAddress: baseAddress ?? this.baseAddress,
    template: template ?? this.template,
    mode: mode ?? this.mode,
    allowBackup: allowBackup ?? this.allowBackup,
  );
  String get label =>
      name.trim().isEmpty ? mapping?.origin?.host ?? '' : name.trim();
  String get publicIdentity =>
      '${mapping?.canonical}\u0000$label\u0000$allowBackup';
  @override
  String toString() => 'ImageSourceDraft';
}

/// Reviewed public fixtures for each supported original image host and size.
final class CustomImageFixtures {
  CustomImageFixtures({
    required this.revision,
    List<CustomImageFixture> images = const [],
  }) : images = List.unmodifiable(images) {
    if (images.length > 4 ||
        images.map((i) => i.uri.toString()).toSet().length != images.length) {
      throw const FormatException('Invalid public fixture catalog');
    }
  }
  final String revision;
  final List<CustomImageFixture> images;
  bool covers(Set<String> hosts) =>
      hosts.isNotEmpty &&
      hosts.every(
        (h) =>
            images.any(
              (i) =>
                  i.uri.host == h && i.kind == CustomImageFixtureKind.thumbnail,
            ) &&
            images.any(
              (i) =>
                  i.uri.host == h && i.kind == CustomImageFixtureKind.original,
            ),
      );
}

enum CustomImageFixtureKind { thumbnail, original }

final class CustomImageFixture {
  CustomImageFixture({required this.uri, required this.kind}) {
    RegisteredImageUri(uri, const {'i.pximg.net', 's.pximg.net'});
    if (uri.hasQuery) {
      throw const FormatException('Public fixtures must have no query');
    }
  }
  final Uri uri;
  final CustomImageFixtureKind kind;
}

final class CustomImageTestResult {
  const CustomImageTestResult(this.status, {this.httpStatus});
  final CustomImageTestStatus status;
  final int? httpStatus;
}

abstract interface class CustomImageTestTransport {
  static const maximumBytes = 4 * 1024 * 1024;
  static const timeout = Duration(seconds: 10);
  Future<CustomImageTestResult> test(
    ImageSource source,
    CustomImageFixtures fixtures,
    ImageProbeCancellation cancellation, {
    ImageRequestConfig? request,
  });
}

final class CustomImageTestReceipt {
  const CustomImageTestReceipt({
    required this.mapping,
    required this.hosts,
    required this.fixtureRevision,
    required this.network,
    required this.completedAt,
  });
  final String mapping, fixtureRevision;
  final Set<String> hosts;
  final ProbeNetwork network;
  final DateTime completedAt;
  bool valid({
    required ImageSourceDraft draft,
    required CustomImageFixtures fixtures,
    required ProbeNetwork currentNetwork,
    required DateTime now,
  }) =>
      draft.mapping?.canonical == mapping &&
      fixtures.revision == fixtureRevision &&
      fixtures.covers(hosts) &&
      currentNetwork == network &&
      !currentNetwork.offline &&
      !now.isBefore(completedAt) &&
      now.difference(completedAt) < const Duration(minutes: 10);
}
