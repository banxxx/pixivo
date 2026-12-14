import '../errors/app_failure.dart';

/// A cursor can omit the original query or include extra opaque fields.
/// Only compare the parameters that identify this list. Never rebuild the URI.
void checkPageParameters(Uri uri, Map<String, Object?> expected) {
  final actual = uri.queryParametersAll;
  for (final entry in expected.entries) {
    final values = actual[entry.key];
    if (values != null &&
        (values.length != 1 || values.single != entry.value?.toString())) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }
}
