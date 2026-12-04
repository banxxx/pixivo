import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_data_mode.dart';
import '../application/viewing_preferences.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final immersive = ref.watch(immersiveArtworkProvider);
    final preferences = ref.watch(viewingPreferencesProvider);
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.manage_accounts_outlined),
            title: const Text('账号与安全'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/account'),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('历史与离线数据'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/history'),
          ),
          SwitchListTile(
            title: const Text('图片延伸至状态栏'),
            subtitle: const Text('在作品详情中沉浸看图'),
            value: immersive,
            onChanged: ref.read(immersiveArtworkProvider.notifier).setEnabled,
          ),
          if (preferences.isRestoring || preferences.isSaving)
            const LinearProgressIndicator(semanticsLabel: '正在处理看图设置'),
          if (preferences.failure == ViewingPreferencesFailure.restore)
            ListTile(
              title: const Text('设置读取失败，已使用默认值'),
              trailing: TextButton(
                onPressed: () => ref.invalidate(viewingPreferencesProvider),
                child: const Text('重新读取'),
              ),
            ),
          if (preferences.failure == ViewingPreferencesFailure.save)
            const ListTile(
              title: Text('设置保存失败，已恢复上次设置'),
              subtitle: Text('请重新调整开关重试。'),
            ),
          if (demo) ...[
            const Divider(),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('本地预览'),
              subtitle: Text('使用示例作品，收藏仅保留在本次会话。'),
            ),
          ],
        ],
      ),
    );
  }
}
