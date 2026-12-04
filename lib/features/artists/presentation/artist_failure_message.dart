import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/page_header.dart';

class ArtistFailureMessage extends StatelessWidget {
  const ArtistFailureMessage({
    required this.error,
    required this.onRetry,
    this.title = '作者资料加载失败',
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;
  final String title;

  @override
  Widget build(BuildContext context) {
    final kind = error is AppFailure ? (error as AppFailure).kind : null;
    if (kind == AppFailureKind.authenticationRequired) {
      return PageMessage(
        title: '登录后查看作者与关系',
        icon: Icons.person_outline,
        action: TextButton(
          onPressed: () => context.push('/settings/account'),
          child: const Text('登录 Pixiv'),
        ),
      );
    }
    final message = switch (kind) {
      AppFailureKind.notFound => '作者不存在或资料已不可见',
      AppFailureKind.permissionDenied => '暂时无法查看这部分资料',
      AppFailureKind.rateLimited => '请求较频繁，请稍后再试',
      _ => title,
    };
    return PageMessage(
      title: message,
      icon: Icons.person_outline,
      action: TextButton(onPressed: onRetry, child: const Text('重试')),
    );
  }
}
