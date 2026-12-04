import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/bookmark_detail.dart';
import 'artwork_account_scope.dart';
import 'artwork_providers.dart';
import 'bookmark_controller.dart';

final bookmarkDetailProvider = FutureProvider.autoDispose
    .family<BookmarkDetail, String>((ref, id) async {
      final scope = ref.watch(artworkAccountScopeProvider);
      final repository = ref.watch(artworkRepositoryProvider);
      final controller = ref.read(bookmarkControllerProvider.notifier);
      final revision = controller.snapshotRevision;
      final cancellation = CancellationSignal();
      ref.onDispose(cancellation.cancel);
      final detail = await repository.getBookmarkDetail(
        id,
        cancellation: cancellation,
      );
      cancellation.throwIfCancelled();
      if (!ref.mounted || scope != ref.read(artworkAccountScopeProvider)) {
        throw const RequestCancelled();
      }
      controller.acceptDetail(id, detail, requestRevision: revision);
      return detail;
    }, retry: (_, _) => null);
