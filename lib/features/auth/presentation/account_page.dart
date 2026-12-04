import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/config/app_data_mode.dart';
import '../application/auth_providers.dart';
import '../application/auth_state.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authStateProvider);
    final dataMode = ref.watch(appDataModeProvider);
    final controller = ref.read(authStateProvider.notifier);
    final theme = Theme.of(context);
    final canAuthorize =
        account.authorizationAvailable &&
        !account.isBusy &&
        !account.hasSession &&
        account.issue != AuthIssue.clear &&
        (account.issue == null || account.phase == AuthPhase.requiresLogin);
    final canRetry =
        account.issue != null &&
        !account.isBusy &&
        (account.phase != AuthPhase.requiresLogin ||
            account.issue == AuthIssue.clear);
    final canClear =
        account.hasSession ||
        account.phase == AuthPhase.requiresLogin ||
        account.issue == AuthIssue.restore ||
        account.issue == AuthIssue.persist;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text('账号与安全', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    account.hasSession
                        ? Icons.verified_user_outlined
                        : Icons.person_outline,
                    color: theme.colorScheme.primary,
                    size: 32,
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _statusTitle(account),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _statusDescription(account, dataMode),
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (account.isBusy) ...[
                    const SizedBox(height: 20),
                    LinearProgressIndicator(
                      semanticsLabel: _statusTitle(account),
                    ),
                  ],
                  if (account.issue != null) ...[
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _failureMessage(account),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (canRetry) ...[
              FilledButton(
                onPressed: controller.retry,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(_retryLabel(account.issue!)),
              ),
              const SizedBox(height: 12),
            ],
            if (canAuthorize) ...[
              FilledButton(
                onPressed: controller.signIn,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(
                  account.phase == AuthPhase.requiresLogin
                      ? '重新登录'
                      : '登录 Pixiv',
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (account.phase == AuthPhase.authorizing)
              TextButton(
                onPressed: controller.cancelSignIn,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: const Text('取消授权'),
              ),
            if (canClear)
              TextButton(
                onPressed: () => _confirmSignOut(context, ref),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  minimumSize: const Size.fromHeight(50),
                ),
                child: Text(account.hasSession ? '退出登录' : '清除本机登录信息'),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
  final account = ref.read(authStateProvider);
  final title = account.hasSession ? '退出登录' : '清除本机登录信息';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: const Text('将清除本机登录信息，并结束当前账号的请求。'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(minimumSize: const Size(64, 50)),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            minimumSize: const Size(64, 50),
          ),
          child: const Text('确认退出'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    final current = ref.read(authStateProvider);
    // A dialog opened for an earlier account must not sign out a newer one.
    if (current.accountEpoch == account.accountEpoch &&
        current.accountScope == account.accountScope) {
      await ref.read(authStateProvider.notifier).signOut();
    }
  }
}

String _statusTitle(AuthState account) => switch (account.phase) {
  AuthPhase.initializing => '正在恢复登录状态',
  AuthPhase.signedOut when !account.authorizationAvailable => '登录功能准备中',
  AuthPhase.signedOut => '尚未登录',
  AuthPhase.authorizing => '正在等待授权',
  AuthPhase.signedIn => '已登录',
  AuthPhase.refreshing => '正在更新登录状态',
  AuthPhase.signingOut => '正在清除登录信息',
  AuthPhase.requiresLogin => '请重新登录',
};

String _statusDescription(AuthState account, AppDataMode dataMode) =>
    switch (account.phase) {
      AuthPhase.initializing => '正在读取本机保存的登录信息。',
      AuthPhase.signedOut when !account.authorizationAvailable =>
        dataMode == AppDataMode.online
            ? '登录暂时不可用，请检查应用配置。'
            : 'Pixiv 登录正在准备中，当前可继续浏览本地示例作品。',
      AuthPhase.signedOut => '登录后可使用账号相关功能。',
      AuthPhase.authorizing => '请在授权页面完成登录，也可以取消本次操作。',
      AuthPhase.signedIn => '账号已连接，应用会在需要时更新登录状态。',
      AuthPhase.refreshing => '登录状态更新后，将继续加载作品。',
      AuthPhase.signingOut => '正在结束当前账号的会话。',
      AuthPhase.requiresLogin => '当前登录状态已失效，重新登录后继续使用账号功能。',
    };

String _failureMessage(AuthState account) {
  switch (account.issue) {
    case AuthIssue.restore:
      return '登录信息读取失败，请重试或清除本机登录信息。';
    case AuthIssue.persist:
      return '登录信息保存失败，请重试保存。';
    case AuthIssue.clear:
      return '本机登录信息清除失败，请重新清除。';
    case AuthIssue.authorize:
    case AuthIssue.refresh:
      return switch (account.failure?.kind) {
        AppFailureKind.network => '网络连接失败，请检查网络后重试。',
        AppFailureKind.timeout => '连接超时，请重试。',
        AppFailureKind.authenticationRequired => '登录已失效，请重新登录。',
        AppFailureKind.permissionDenied => '当前授权未能完成，请重新尝试。',
        AppFailureKind.rateLimited => '请求过于频繁，请稍后重试。',
        AppFailureKind.serviceUnavailable => '服务暂时不可用，请稍后重试。',
        _ => '登录状态更新失败，请重试。',
      };
    case null:
      return '';
  }
}

String _retryLabel(AuthIssue issue) => switch (issue) {
  AuthIssue.restore => '重新读取',
  AuthIssue.persist => '重试保存',
  AuthIssue.clear => '重新清除',
  AuthIssue.authorize || AuthIssue.refresh => '重试',
};
