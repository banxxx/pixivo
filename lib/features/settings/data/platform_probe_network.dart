import 'package:connectivity_plus/connectivity_plus.dart';

import '../domain/image_source_probe.dart';

/// Connectivity gives transport types, not billing status. Unknown metering is
/// deliberately manual-only until an explicit platform capability supplies it.
Stream<ProbeNetwork> platformProbeNetwork() async* {
  var generation = 0;
  final connectivity = Connectivity();
  ProbeNetwork map(List<ConnectivityResult> types) => ProbeNetwork(
    generation: ++generation,
    connection: types.contains(ConnectivityResult.mobile)
        ? ProbeConnection.cellular
        : types.contains(ConnectivityResult.wifi)
        ? ProbeConnection.wifi
        : types.contains(ConnectivityResult.ethernet)
        ? ProbeConnection.wired
        : types.contains(ConnectivityResult.none)
        ? ProbeConnection.offline
        : ProbeConnection.unknown,
  );
  yield map(await connectivity.checkConnectivity());
  await for (final types in connectivity.onConnectivityChanged) {
    yield map(types);
  }
}
