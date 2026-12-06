import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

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
        title: Text(context.l10n.rankingPageTitle),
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
                              RankingMode.day => context.l10n.dailyRanking,
                              RankingMode.week => context.l10n.weeklyRanking,
                              RankingMode.month => context.l10n.monthlyRanking,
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
                          label: Text(_date ?? context.l10n.rankingPageLabel),
                        ),
                        if (_date != null)
                          TextButton(
                            onPressed: () => setState(() => _date = null),
                            child: Text(context.l10n.rankingPageChild),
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
              emptyTitle: context.l10n.rankingPageEmptyTitle,
              emptyMessage: context.l10n.rankingPageEmptyMessage,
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
      title: Text(context.l10n.rankingPageTitle2),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const ValueKey('ranking-date-input'),
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.datetime,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: context.l10n.rankingPageLabelText,
            hintText: 'YYYY-MM-DD',
            helperText: context.l10n.rankingPageHelperText,
            helperMaxLines: 2,
            errorMaxLines: 2,
          ),
          validator: (value) {
            final date = parseRankingDate(value?.trim() ?? '');
            if (date == null) return context.l10n.rankingPageValidator;
            if (date.isAfter(widget.today)) {
              return context.l10n.rankingPageValidator2;
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(context.l10n.confirmAction)),
      ],
    );
  }
}
