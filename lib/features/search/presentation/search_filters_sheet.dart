import 'package:material_ui/material_ui.dart';

import '../../artworks/domain/feed_query.dart';
import '../application/search_filters.dart';

String searchTargetLabel(SearchTarget target) => switch (target) {
  SearchTarget.partialMatchForTags => '标签部分匹配',
  SearchTarget.exactMatchForTags => '标签精确匹配',
  SearchTarget.titleAndCaption => '标题与说明',
};

String searchSortLabel(SearchSort sort) => switch (sort) {
  SearchSort.dateDescending => '最新发布',
  SearchSort.dateAscending => '最早发布',
};

class SearchFiltersSheet extends StatefulWidget {
  const SearchFiltersSheet({required this.filters, super.key});

  final SearchFilters filters;

  @override
  State<SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends State<SearchFiltersSheet> {
  final _formKey = GlobalKey<FormState>();
  late SearchTarget _target;
  late SearchSort _sort;
  late final TextEditingController _startDate;
  late final TextEditingController _endDate;

  @override
  void initState() {
    super.initState();
    _target = widget.filters.target;
    _sort = widget.filters.sort;
    _startDate = TextEditingController(text: widget.filters.startDate ?? '');
    _endDate = TextEditingController(text: widget.filters.endDate ?? '');
  }

  @override
  void dispose() {
    _startDate.dispose();
    _endDate.dispose();
    super.dispose();
  }

  String? _dateError(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final date = DateTime.tryParse(text);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text) ||
        date == null ||
        date.toIso8601String().substring(0, 10) != text) {
      return '请输入有效的 YYYY-MM-DD 日期';
    }
    return null;
  }

  String? _endDateError(String? value) {
    final error = _dateError(value);
    if (error != null) return error;
    final start = _startDate.text.trim();
    final end = value?.trim() ?? '';
    if (start.isNotEmpty &&
        end.isNotEmpty &&
        _dateError(start) == null &&
        start.compareTo(end) > 0) {
      return '结束日期应晚于或等于开始日期';
    }
    return null;
  }

  void _apply() {
    if (!_formKey.currentState!.validate()) return;
    final start = _startDate.text.trim();
    final end = _endDate.text.trim();
    Navigator.of(context).pop(
      SearchFilters(
        target: _target,
        sort: _sort,
        startDate: start.isEmpty ? null : start,
        endDate: end.isEmpty ? null : end,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('筛选作品', style: textTheme.titleLarge),
                  const SizedBox(height: 24),
                  Text('搜索范围', style: textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final target in SearchTarget.values)
                        ChoiceChip(
                          label: Text(searchTargetLabel(target)),
                          selected: _target == target,
                          onSelected: (_) => setState(() => _target = target),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('排列顺序', style: textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final sort in SearchSort.values)
                        ChoiceChip(
                          label: Text(searchSortLabel(sort)),
                          selected: _sort == sort,
                          onSelected: (_) => setState(() => _sort = sort),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text('投稿日期', style: textTheme.titleSmall),
                      ),
                      TextButton(
                        onPressed: () {
                          _formKey.currentState!.reset();
                          _startDate.clear();
                          _endDate.clear();
                        },
                        child: const Text('不限日期'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    key: const ValueKey('search-start-date'),
                    controller: _startDate,
                    decoration: const InputDecoration(
                      labelText: '开始日期（可选）',
                      hintText: 'YYYY-MM-DD',
                    ),
                    keyboardType: TextInputType.datetime,
                    textInputAction: TextInputAction.next,
                    validator: _dateError,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('search-end-date'),
                    controller: _endDate,
                    decoration: const InputDecoration(
                      labelText: '结束日期（可选）',
                      hintText: 'YYYY-MM-DD',
                    ),
                    keyboardType: TextInputType.datetime,
                    textInputAction: TextInputAction.done,
                    validator: _endDateError,
                    onFieldSubmitted: (_) => _apply(),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('取消'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _apply,
                          child: const Text('应用筛选'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
