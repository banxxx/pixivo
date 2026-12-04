import '../../../core/network/cancellation_signal.dart';
import 'trending_tag.dart';

abstract interface class DiscoveryRepository {
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  });
}
