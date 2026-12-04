import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../settings/application/bookmark_preferences.dart';
import '../../application/artwork_account_scope.dart';
import '../../application/bookmark_controller.dart';
import '../../application/bookmark_providers.dart';
import '../../domain/artwork.dart';
import '../../domain/bookmark_detail.dart';
import '../../domain/bookmark_visibility.dart';

Future<void> showBookmarkEditor(
  BuildContext context, {
  required Artwork artwork,
  required bool editing,
  BookmarkVisibility? initialVisibility,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => BookmarkEditSheet(
    artwork: artwork,
    editing: editing,
    initialVisibility: initialVisibility,
  ),
);

class BookmarkEditSheet extends ConsumerStatefulWidget {
  const BookmarkEditSheet({
    required this.artwork,
    required this.editing,
    this.initialVisibility,
    super.key,
  });

  final Artwork artwork;
  final bool editing;
  final BookmarkVisibility? initialVisibility;

  @override
  ConsumerState<BookmarkEditSheet> createState() => _BookmarkEditSheetState();
}

class _BookmarkEditSheetState extends ConsumerState<BookmarkEditSheet> {
  late final _scope = ref.read(artworkAccountScopeProvider);
  late final _userId = ref.read(currentUserIdProvider);

  @override
  Widget build(BuildContext context) {
    final accountChanged =
        ref.watch(artworkAccountScopeProvider) != _scope ||
        ref.watch(currentUserIdProvider) != _userId;
    if (accountChanged) {
      return PageMessage(
        title: '账号已变化，请重新打开收藏设置',
        action: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      );
    }
    Widget editor(BookmarkDetail? detail) => _BookmarkEditor(
      key: ValueKey('bookmark-sheet-${widget.artwork.id}'),
      artwork: widget.artwork,
      detail: detail,
      initialVisibility: widget.initialVisibility,
    );
    if (!widget.editing) return editor(null);
    final provider = bookmarkDetailProvider(widget.artwork.id);
    return ref
        .watch(provider)
        .when(
          data: editor,
          loading: () => const Padding(
            padding: EdgeInsets.all(40),
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: '正在读取收藏设置'),
            ),
          ),
          error: (error, _) => PageMessage(
            title: '收藏设置读取失败',
            message: bookmarkFailureText(error),
            action: TextButton(
              onPressed: () => ref.invalidate(provider),
              child: const Text('重试读取'),
            ),
          ),
        );
  }
}

class _BookmarkEditor extends ConsumerStatefulWidget {
  const _BookmarkEditor({
    required this.artwork,
    required this.detail,
    required this.initialVisibility,
    super.key,
  });

  final Artwork artwork;
  final BookmarkDetail? detail;
  final BookmarkVisibility? initialVisibility;

  @override
  ConsumerState<_BookmarkEditor> createState() => _BookmarkEditorState();
}

class _BookmarkEditorState extends ConsumerState<_BookmarkEditor> {
  final _input = TextEditingController();
  late BookmarkVisibility? _visibility =
      widget.detail?.visibility ?? widget.initialVisibility;
  late final List<String> _tags = [...?widget.detail?.tags];
  String? _inputError;
  bool _saving = false;
  bool _submitted = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  bool _addTag() {
    final name = _input.text.trim();
    if (name.isEmpty) return true;
    final error = RegExp(r'\s').hasMatch(name)
        ? '当前收藏接口不能保留标签内空格，请逐个添加'
        : _tags.length >= 10 && !_tags.contains(name)
        ? '每件作品最多添加 10 个收藏标签'
        : null;
    if (error != null) {
      setState(() => _inputError = error);
      return false;
    }
    setState(() {
      if (!_tags.contains(name)) _tags.add(name);
      _inputError = null;
      _input.clear();
    });
    return true;
  }

  Future<void> _save() async {
    if (_saving || !_addTag()) return;
    if (_visibility == null) {
      setState(() => _inputError = '请选择公开或私密收藏');
      return;
    }
    if (_tags.any((tag) => RegExp(r'\s').hasMatch(tag))) {
      setState(() => _inputError = '现有标签包含空格，请先调整标签再保存');
      return;
    }
    final scope = ref.read(artworkAccountScopeProvider);
    final userId = ref.read(currentUserIdProvider);
    setState(() {
      _saving = true;
      _submitted = true;
      _inputError = null;
    });
    final controller = ref.read(bookmarkControllerProvider.notifier);
    controller.seed(widget.artwork);
    await controller.setBookmarked(
      widget.artwork.id,
      true,
      visibility: _visibility!,
      tags: List.of(_tags),
    );
    if (!mounted ||
        scope != ref.read(artworkAccountScopeProvider) ||
        userId != ref.read(currentUserIdProvider)) {
      return;
    }
    final state = ref.read(bookmarkProvider(widget.artwork.id));
    if (state.confirmedBookmarked == true &&
        !state.needsConfirmation &&
        state.error == null) {
      await ref
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(_visibility!);
      if (!mounted ||
          scope != ref.read(artworkAccountScopeProvider) ||
          userId != ref.read(currentUserIdProvider)) {
        return;
      }
      final preferenceFailed =
          ref.read(bookmarkPreferencesProvider).failure != null;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.pop(context);
      if (preferenceFailed) {
        messenger?.showSnackBar(
          const SnackBar(content: Text('收藏已保存，默认公开范围保存失败')),
        );
      }
      return;
    }
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookmarkProvider(widget.artwork.id));
    final suggestions = widget.detail?.suggestedTags ?? const <String>[];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('收藏设置', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final visibility in BookmarkVisibility.values)
                  ChoiceChip(
                    key: ValueKey('bookmark-visibility-${visibility.name}'),
                    showCheckmark: false,
                    label: Text(
                      visibility == BookmarkVisibility.public ? '公开' : '私密',
                    ),
                    avatar: visibility == BookmarkVisibility.private
                        ? const Icon(Icons.lock_outline, size: 18)
                        : const Icon(Icons.public, size: 18),
                    selected: _visibility == visibility,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _visibility = visibility),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              '收藏标签 ${_tags.length}/10',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (_tags.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final tag in _tags)
                    InputChip(
                      key: ValueKey('bookmark-tag-$tag'),
                      label: Text(tag),
                      onDeleted: _saving
                          ? null
                          : () => setState(() => _tags.remove(tag)),
                    ),
                ],
              ),
            TextField(
              key: const ValueKey('bookmark-tag-input'),
              controller: _input,
              enabled: !_saving,
              decoration: InputDecoration(
                labelText: '标签名称',
                hintText: '逐个添加，最多 10 个',
                errorText: _inputError,
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addTag(),
            ),
            TextButton.icon(
              key: const ValueKey('bookmark-add-tag'),
              onPressed: _saving ? null : _addTag,
              icon: const Icon(Icons.add),
              label: const Text('添加标签'),
            ),
            if (suggestions.any((tag) => !_tags.contains(tag)))
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final tag in suggestions.where(
                    (tag) => !_tags.contains(tag),
                  ))
                    ActionChip(
                      label: Text(tag),
                      onPressed: _saving
                          ? null
                          : () {
                              _input.text = tag;
                              _addTag();
                            },
                    ),
                ],
              ),
            if (_submitted && state.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  bookmarkFailureText(state.error),
                  key: const ValueKey('bookmark-editor-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('bookmark-save'),
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? '正在保存' : '保存收藏'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String bookmarkFailureText(Object? error) {
  final kind = error is AppFailure ? error.kind : null;
  return switch (kind) {
    AppFailureKind.authenticationRequired => '登录已失效，请重新登录',
    AppFailureKind.permissionDenied => '暂时无法修改这件作品的收藏',
    AppFailureKind.notFound => '这件作品已不可用',
    AppFailureKind.rateLimited => '请求较频繁，请稍后重试',
    AppFailureKind.network => '网络连接失败，请重试确认',
    AppFailureKind.timeout => '连接超时，请重试确认',
    _ => '收藏状态同步失败，请重试确认',
  };
}
