final class AppLicense {
  AppLicense({
    required this.name,
    this.version = '',
    this.spdx = '',
    this.group = 'other',
    Iterable<String> notices = const [],
  }) : notices = List.unmodifiable(notices);
  final String name, version, spdx, group;
  final List<String> notices;
}

abstract interface class AppLicenseReader {
  Future<List<AppLicense>> read();
}
