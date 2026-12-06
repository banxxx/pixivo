import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../auth/application/auth_providers.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/bookmark_tags_sheet.dart';

class BookmarkTagsPage extends ConsumerWidget {
  const BookmarkTagsPage({
    this.initialVisibility = BookmarkVisibility.public,
    super.key,
  });

  final BookmarkVisibility initialVisibility;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.bookmarkTagsPageTitle),
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/bookmarks');
            }
          },
        ),
        actions: [
          TextButton(
            key: const ValueKey('bookmark-tags-new'),
            onPressed: userId == null
                ? null
                : () => context.push(
                    '/bookmarks/tags/new?visibility=${initialVisibility.name}',
                  ),
            child: Text(context.l10n.bookmarkTagsPageChild),
          ),
        ],
      ),
      body: userId == null
          ? const ArtworkLoginMessage()
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        initialVisibility == BookmarkVisibility.public
                            ? context.l10n.bookmarkTagCreatePageLabel
                            : context.l10n.bookmarkTagCreatePageLabel2,
                      ),
                    ),
                  ),
                  Expanded(
                    child: BookmarkTagsList(
                      query: BookmarkTagsQuery(
                        userId: userId,
                        visibility: initialVisibility,
                      ),
                      showLoadedCount: true,
                      onSelected: (tag) => context.push(
                        Uri(
                          path: '/bookmarks',
                          queryParameters: {
                            'visibility': initialVisibility.name,
                            'tag': ?tag,
                          },
                        ).toString(),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      context.l10n.bookmarkTagsPageChild2,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
