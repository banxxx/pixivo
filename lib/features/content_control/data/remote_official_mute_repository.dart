import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../artists/data/artist_mapper.dart';
import '../domain/official_mute.dart';

final class RemoteOfficialMuteRepository implements OfficialMuteRepository {
  const RemoteOfficialMuteRepository(this.client);
  final PixivApiClient client;

  @override
  Future<OfficialMuteList> read({CancellationSignal? cancellation}) async {
    final session = await client.acquireSession(cancellation: cancellation);
    final root = await client.get(
      PixivEndpoint.muteList,
      session: session,
      cancellation: cancellation,
    );
    if (root is! Map<String, dynamic> ||
        root['muted_users'] is! List ||
        root['muted_tags'] is! List ||
        root['muted_count'] is! int ||
        root['mute_limit_count'] is! int ||
        (root['muted_count'] as int) < 0 ||
        (root['mute_limit_count'] as int) < 0) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final entries = <OfficialMuteEntry>[];
    for (final raw in root['muted_users'] as List) {
      final user = raw is Map ? raw['user'] : null;
      if (user is! Map || !_validId(user['id']) || user['name'] is! String) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      final detail = ArtistMapper().mapDetailResponse({
        'user': Map<String, dynamic>.from(user),
      });
      entries.add(
        OfficialMuteEntry(
          kind: OfficialMuteKind.artist,
          value: user['id'].toString(),
          label: user['name'] as String,
          accountName: detail.accountName,
          avatarUrl: detail.artist.avatarUrl,
        ),
      );
    }
    for (final raw in root['muted_tags'] as List) {
      final tag = raw is Map ? raw['tag'] : null;
      if (tag is! Map ||
          tag['name'] is! String ||
          (tag['name'] as String).trim().isEmpty) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      entries.add(
        OfficialMuteEntry(
          kind: OfficialMuteKind.tag,
          value: tag['name'] as String,
          label: tag['name'] as String,
        ),
      );
    }
    return OfficialMuteList(
      entries: entries.toSet(),
      count: root['muted_count'] as int,
      limit: root['mute_limit_count'] as int,
    );
  }

  @override
  Future<void> setMuted(
    OfficialMuteEntry entry,
    bool muted, {
    CancellationSignal? cancellation,
  }) async {
    if (entry.value.trim().isEmpty ||
        (entry.kind == OfficialMuteKind.artist && !_validId(entry.value))) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final session = await client.acquireSession(cancellation: cancellation);
    final suffix = entry.kind == OfficialMuteKind.artist
        ? 'user_ids[]'
        : 'tags[]';
    await client.post(
      PixivEndpoint.editMute,
      session: session,
      form: {'${muted ? 'add' : 'delete'}_$suffix': entry.value},
      cancellation: cancellation,
    );
  }
}

bool _validId(Object? value) =>
    (value is int && value > 0) ||
    (value is String && RegExp(r'^[1-9]\d*$').hasMatch(value));
