final class AppBuildInfo {
  const AppBuildInfo(this.version, this.build);
  final String version;
  final String build;
  String get label => '$version ($build)';
}

abstract interface class AppInfoReader {
  Future<AppBuildInfo> read();
}
