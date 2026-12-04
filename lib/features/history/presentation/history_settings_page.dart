import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../application/history_controller.dart';
import '../application/local_storage_providers.dart';

class HistorySettingsPage extends ConsumerWidget {
  const HistorySettingsPage({super.key});

  Future<void> _clear(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String message,
    required Future<void> Function() action,
  }) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认清除'),
          ),
        ],
      ),
    );
    if (!context.mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    await action();
    if (!context.mounted || scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    if (ref.read(historyControllerProvider).error == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已清除')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(historyControllerProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final busy = state.isLoading || state.isSaving;
    return Scaffold(
      appBar: AppBar(
        title: const Text('历史与离线数据'),
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/settings');
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          children: [
            const _StorageCleanupIssue(),
            if (busy) const LinearProgressIndicator(semanticsLabel: '正在处理历史设置'),
            if (state.error != null)
              ListTile(
                title: const Text('本地数据操作失败'),
                subtitle: const Text('请重试未完成的操作。'),
                trailing: TextButton(
                  onPressed: busy ? null : controller.reload,
                  child: const Text('重新读取'),
                ),
              ),
            SwitchListTile(
              key: const ValueKey('record-browsing'),
              title: const Text('记录浏览历史'),
              subtitle: const Text('打开作品详情时保存，最多保留 500 件作品'),
              value: state.preferences.browsingEnabled,
              onChanged: busy
                  ? null
                  : (enabled) => controller.setRecording(browsing: enabled),
            ),
            SwitchListTile(
              key: const ValueKey('record-searches'),
              title: const Text('记录搜索历史'),
              subtitle: const Text('保存已提交的搜索词，最多保留 50 条'),
              value: state.preferences.searchEnabled,
              onChanged: busy
                  ? null
                  : (enabled) => controller.setRecording(search: enabled),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text('关闭记录后，已有历史可以继续查看或手动清除。'),
            ),
            ListTile(
              key: const ValueKey('clear-browsing'),
              leading: const Icon(Icons.history),
              title: const Text('清除浏览历史'),
              enabled: !busy && state.browsing.isNotEmpty,
              onTap: () => _clear(
                context,
                ref,
                title: '清除浏览历史？',
                message: '将清除当前账号在本机保存的全部浏览记录。',
                action: controller.clearBrowsing,
              ),
            ),
            ListTile(
              key: const ValueKey('clear-searches'),
              leading: const Icon(Icons.search),
              title: const Text('清除搜索历史'),
              enabled: !busy && state.searches.isNotEmpty,
              onTap: () => _clear(
                context,
                ref,
                title: '清除搜索历史？',
                message: '将清除当前账号在本机保存的全部搜索记录。',
                action: controller.clearSearches,
              ),
            ),
            ListTile(
              key: const ValueKey('clear-snapshots'),
              leading: const Icon(Icons.offline_bolt_outlined),
              title: const Text('清除离线快照'),
              subtitle: const Text('移除本机保存的列表与详情数据'),
              enabled: !busy,
              onTap: () => _clear(
                context,
                ref,
                title: '清除离线快照？',
                message: '将清除当前账号的列表与详情快照，之后需要联网重新加载。',
                action: controller.clearSnapshots,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageCleanupIssue extends ConsumerStatefulWidget {
  const _StorageCleanupIssue();

  @override
  ConsumerState<_StorageCleanupIssue> createState() =>
      _StorageCleanupIssueState();
}

class _StorageCleanupIssueState extends ConsumerState<_StorageCleanupIssue> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    try {
      await ref.read(localStorageServiceProvider).retryCleanup();
    } on AppFailure {
      // The service keeps the safe error visible until cleanup succeeds.
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = ref.watch(localStorageIssueProvider).asData?.value;
    if (issue == null) return const SizedBox.shrink();
    if (issue.kind == LocalStorageIssueKind.operation) {
      return ListTile(
        title: const Text('本地数据读写失败'),
        subtitle: const Text('请重新执行未完成的操作。'),
        trailing: TextButton(
          onPressed: ref.read(localStorageServiceProvider).acknowledgeIssue,
          child: const Text('知道了'),
        ),
      );
    }
    return ListTile(
      title: const Text('账号离线数据清理失败'),
      subtitle: const Text('旧账号快照已隐藏，可重试清理本机数据。'),
      trailing: TextButton(
        onPressed: _retrying ? null : _retry,
        child: Text(_retrying ? '正在重试' : '重试清理'),
      ),
    );
  }
}
