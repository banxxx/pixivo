import '../../../core/network/cancellation_signal.dart';

abstract interface class ReleaseRepository {
  Future<AppRelease?> latest(CancellationSignal cancellation);
}

final class ReleaseVersion implements Comparable<ReleaseVersion> {
  const ReleaseVersion(this.major, this.minor, this.patch);
  final int major, minor, patch;
  static ReleaseVersion? parse(String text) {
    final m = RegExp(
      r'^v?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:\+[0-9A-Za-z.-]+)?$',
    ).firstMatch(text);
    if (m == null || text.length > 100) return null;
    final parts = [for (var i = 1; i <= 3; i++) int.tryParse(m[i]!)];
    if (parts.any((p) => p == null)) return null;
    return ReleaseVersion(parts[0]!, parts[1]!, parts[2]!);
  }

  @override
  int compareTo(ReleaseVersion other) {
    for (final pair in [
      (major, other.major),
      (minor, other.minor),
      (patch, other.patch),
    ]) {
      final delta = pair.$1.compareTo(pair.$2);
      if (delta != 0) return delta;
    }
    return 0;
  }
}

final class AppRelease {
  const AppRelease({
    required this.tag,
    required this.version,
    required this.url,
    required this.notes,
    this.publishedAt,
    this.androidPackageBytes,
  });
  final String tag, notes;
  final ReleaseVersion version;
  final Uri url;
  final DateTime? publishedAt;

  /// Present only when exactly one uploaded APK has a valid measured size.
  final int? androidPackageBytes;
}

const projectOwner = 'banxxx';
const projectName = 'pixivo';
final projectUri = Uri.https('github.com', '/$projectOwner/$projectName');
Uri? trustedReleaseUri(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host == 'github.com' &&
          uri.port == 443 &&
          uri.userInfo.isEmpty &&
          !uri.hasQuery &&
          !uri.hasFragment &&
          uri.pathSegments.length == 5 &&
          uri.pathSegments[0] == projectOwner &&
          uri.pathSegments[1] == projectName &&
          uri.pathSegments[2] == 'releases' &&
          uri.pathSegments[3] == 'tag' &&
          uri.pathSegments[4].isNotEmpty
      ? uri
      : null;
}
