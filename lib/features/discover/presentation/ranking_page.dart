import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../application/ranking_date.dart';

class RankingPage extends ConsumerStatefulWidget {
  const RankingPage({this.now = DateTime.now, super.key});

  final DateTime Function() now;

  @override
  ConsumerState<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends ConsumerState<RankingPage> {
  RankingMode _mode = RankingMode.day;
  String? _date;

  Future<void> _chooseDate() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => _RankingDateDialog(
        initialDate: _date,
        today: rankingCalendarToday(widget.now()),
      ),
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  @override
  Widget build(BuildContext context) {
    final query = FeedQuery.ranking(mode: _mode, date: _date);
    final scope = ref.watch(artworkAccountScopeProvider);
    final feed = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('排行榜'),
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/discover');
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: ArtworkFeedView(
          state: feed,
          onRefresh: controller.refresh,
          onLoadMore: controller.loadMore,
          scrollKey: const PageStorageKey('ranking-scroll'),
          scrollIdentity: (query, controller, scope),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final mode in RankingMode.values)
                          ChoiceChip(
                            label: Text(switch (mode) {
                              RankingMode.day => '日榜',
                              RankingMode.week => '周榜',
                              RankingMode.month => '月榜',
                            }),
                            selected: _mode == mode,
                            onSelected: (_) => setState(() => _mode = mode),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton.icon(
                          key: const ValueKey('ranking-date'),
                          onPressed: _chooseDate,
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(_date ?? '最新榜单'),
                        ),
                        if (_date != null)
                          TextButton(
                            onPressed: () => setState(() => _date = null),
                            child: const Text('回到最新'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ArtworkFeedSliver(
              state: feed,
              onRefresh: controller.refresh,
              onLoadMore: controller.loadMore,
              emptyTitle: '这期榜单暂无作品',
              emptyMessage: '可以切换榜单或选择其他日期。',
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _RankingDateDialog extends StatefulWidget {
  const _RankingDateDialog({required this.initialDate, required this.today});

  final String? initialDate;
  final DateTime today;

  @override
  State<_RankingDateDialog> createState() => _RankingDateDialogState();
}

class _RankingDateDialogState extends State<_RankingDateDialog> {
  late final _controller = TextEditingController(
    text: widget.initialDate ?? formatRankingDate(widget.today),
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('选择榜单日期'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const ValueKey('ranking-date-input'),
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.datetime,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: '日期',
            hintText: 'YYYY-MM-DD',
            helperText: '使用日本时间的日历日期',
            helperMaxLines: 2,
            errorMaxLines: 2,
          ),
          validator: (value) {
            final date = parseRankingDate(value?.trim() ?? '');
            if (date == null) return '请输入有效日期，例如 2026-12-01';
            if (date.isAfter(widget.today)) return '请选择今天或以前的日期';
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(onPressed: _submit, child: const Text('确定')),
      ],
    );
  }
}
