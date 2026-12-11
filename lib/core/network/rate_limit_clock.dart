import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared injectable clock for application waits and their presentation.
final rateLimitClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
