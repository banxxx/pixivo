import '../../../../core/errors/app_failure.dart';
import '../../../../core/pagination/page_result.dart';
import '../../domain/bookmark_detail.dart';
import '../../domain/bookmark_tag.dart';
import '../../domain/bookmark_tags_query.dart';
import '../../domain/bookmark_visibility.dart';
import 'bookmark_tags_cursor.dart';

final class BookmarkMapper {
  BookmarkMapper({Set<String> allowedApiHosts = const {'app-api.pixiv.net'}})
    : _allowedApiHosts = Set.unmodifiable(allowedApiHosts);

  final Set<String> _allowedApiHosts;

  BookmarkDetail mapDetailResponse(Object? response) {
    final envelope = _envelope(response);
    final detail = envelope['bookmark_detail'];
    if (detail is! Map<String, dynamic> ||
        detail['is_bookmarked'] is! bool ||
        detail['tags'] is! List) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final selected = <String>{};
    final suggested = <String>{};
    for (final item in detail['tags'] as List) {
      if (item is! Map<String, dynamic> ||
          item['name'] is! String ||
          (item['name'] as String).trim().isEmpty ||
          item['is_registered'] is! bool) {
        // An incomplete selection must never become an empty editing draft.
        throw const AppFailure(AppFailureKind.invalidData);
      }
      final name = item['name'] as String;
      if (item['is_registered'] == true) {
        selected.add(name);
      } else {
        suggested.add(name);
      }
    }
    suggested.removeAll(selected);
    final isBookmarked = detail['is_bookmarked'] as bool;
    return BookmarkDetail(
      isBookmarked: isBookmarked,
      visibility: isBookmarked
          ? switch (detail['restrict']) {
              'public' => BookmarkVisibility.public,
              'private' => BookmarkVisibility.private,
              _ => null,
            }
          : null,
      tags: isBookmarked ? selected.toList() : const [],
      suggestedTags: {...suggested, if (!isBookmarked) ...selected}.toList(),
    );
  }

  PageResult<BookmarkTag> mapTagsResponse(
    Object? response, {
    required BookmarkTagsQuery query,
    required String accountScope,
    required int accountEpoch,
  }) {
    final envelope = _envelope(response);
    final values = envelope['bookmark_tags'];
    if (values is! List) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final tags = <String, BookmarkTag>{};
    for (final value in values) {
      if (value is! Map<String, dynamic>) continue;
      final name = value['name'];
      if (name is! String || name.trim().isEmpty) continue;
      final count = value['count'];
      tags.putIfAbsent(
        name,
        () => BookmarkTag(
          name: name,
          count: count is int && count >= 0 ? count : null,
        ),
      );
    }
    if (values.isNotEmpty && tags.isEmpty) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final nextUrl = envelope['next_url'];
    return PageResult(
      items: tags.values.toList(),
      nextCursor: nextUrl == null
          ? null
          : BookmarkTagsCursor.fromNextUrl(
              nextUrl,
              query: query,
              accountScope: accountScope,
              accountEpoch: accountEpoch,
              allowedApiHosts: _allowedApiHosts,
            ),
    );
  }
}

Map<String, dynamic> _envelope(Object? response) {
  if (response is! Map<String, dynamic>) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
  final error = response['error'];
  if (error != null && error != false) {
    throw const AppFailure(AppFailureKind.unknown);
  }
  return response;
}
