import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../domain/content_controls.dart';

final class RemoteAccountContentRepository implements AccountContentRepository {
  const RemoteAccountContentRepository(this.client);
  final PixivApiClient client;

  @override
  Future<AccountContentPreferences> read({
    CancellationSignal? cancellation,
  }) async {
    final session = await client.acquireSession(cancellation: cancellation);
    final ai = await client.get(
      PixivEndpoint.aiDisplay,
      session: session,
      cancellation: cancellation,
    );
    final restricted = await client.get(
      PixivEndpoint.restrictedMode,
      session: session,
      cancellation: cancellation,
    );
    return AccountContentPreferences(
      showAi: _boolean(ai, 'show_ai'),
      restrictedMode: _boolean(restricted, 'is_restricted_mode_enabled'),
    );
  }

  @override
  Future<void> setShowAi(bool value, {CancellationSignal? cancellation}) =>
      _write(PixivEndpoint.editAiDisplay, 'show_ai', value, cancellation);

  @override
  Future<void> setRestrictedMode(
    bool value, {
    CancellationSignal? cancellation,
  }) => _write(
    PixivEndpoint.editRestrictedMode,
    'is_restricted_mode_enabled',
    value,
    cancellation,
  );

  Future<void> _write(
    PixivEndpoint endpoint,
    String field,
    bool value,
    CancellationSignal? cancellation,
  ) async {
    final session = await client.acquireSession(cancellation: cancellation);
    await client.post(
      endpoint,
      session: session,
      form: {field: value ? 'true' : 'false'},
      cancellation: cancellation,
    );
  }
}

bool _boolean(Object? response, String key) {
  if (response is! Map<String, dynamic> || response[key] is! bool) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
  return response[key] as bool;
}
