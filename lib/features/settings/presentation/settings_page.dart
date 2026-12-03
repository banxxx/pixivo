import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/viewing_preferences.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final immersive = ref.watch(immersiveArtworkProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('图片延伸至状态栏'),
            subtitle: const Text('在作品详情中沉浸看图'),
            value: immersive,
            onChanged: ref.read(immersiveArtworkProvider.notifier).setEnabled,
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('本地预览'),
            subtitle: Text('使用设计稿中的示例作品。收藏和设置会在重启后重置。'),
          ),
        ],
      ),
    );
  }
}
