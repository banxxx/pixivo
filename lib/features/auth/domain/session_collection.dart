import 'session_record.dart';

/// Authentication-owned data. Never expose this collection to presentation.
final class StoredAccount {
  StoredAccount({required this.id, this.session}) {
    if (id.trim().isEmpty || (session != null && session!.accountId != id)) {
      throw ArgumentError('Invalid account record.');
    }
  }

  final String id;
  final SessionRecord? session;

  @override
  String toString() => 'StoredAccount';
}

final class SessionCollection {
  SessionCollection({
    Iterable<StoredAccount> accounts = const [],
    this.activeId,
  }) : accounts = List.unmodifiable(accounts) {
    final ids = this.accounts.map((account) => account.id).toSet();
    if (ids.length != this.accounts.length ||
        (activeId != null && !ids.contains(activeId))) {
      throw ArgumentError('Invalid account collection.');
    }
  }

  factory SessionCollection.single(SessionRecord record) => SessionCollection(
    accounts: [StoredAccount(id: record.accountId, session: record)],
    activeId: record.accountId,
  );

  final List<StoredAccount> accounts;
  final String? activeId;

  StoredAccount? account(String? id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  SessionCollection select(String? id) =>
      SessionCollection(accounts: accounts, activeId: id);

  SessionCollection put(StoredAccount value) => SessionCollection(
    accounts: [
      for (final account in accounts)
        if (account.id == value.id) value else account,
      if (account(value.id) == null) value,
    ],
    activeId: activeId,
  );

  SessionCollection remove(String id) => SessionCollection(
    accounts: accounts.where((account) => account.id != id),
    activeId: activeId == id ? null : activeId,
  );

  @override
  String toString() => 'SessionCollection';
}
