// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalPreferencesTable extends LocalPreferences
    with TableInfo<$LocalPreferencesTable, LocalPreferencesRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _browsingEnabledMeta = const VerificationMeta(
    'browsingEnabled',
  );
  @override
  late final GeneratedColumn<bool> browsingEnabled = GeneratedColumn<bool>(
    'browsing_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("browsing_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _searchEnabledMeta = const VerificationMeta(
    'searchEnabled',
  );
  @override
  late final GeneratedColumn<bool> searchEnabled = GeneratedColumn<bool>(
    'search_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("search_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountScope,
    browsingEnabled,
    searchEnabled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPreferencesRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('browsing_enabled')) {
      context.handle(
        _browsingEnabledMeta,
        browsingEnabled.isAcceptableOrUnknown(
          data['browsing_enabled']!,
          _browsingEnabledMeta,
        ),
      );
    }
    if (data.containsKey('search_enabled')) {
      context.handle(
        _searchEnabledMeta,
        searchEnabled.isAcceptableOrUnknown(
          data['search_enabled']!,
          _searchEnabledMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope};
  @override
  LocalPreferencesRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPreferencesRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      browsingEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}browsing_enabled'],
      )!,
      searchEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}search_enabled'],
      )!,
    );
  }

  @override
  $LocalPreferencesTable createAlias(String alias) {
    return $LocalPreferencesTable(attachedDatabase, alias);
  }
}

class LocalPreferencesRow extends DataClass
    implements Insertable<LocalPreferencesRow> {
  final String accountScope;
  final bool browsingEnabled;
  final bool searchEnabled;
  const LocalPreferencesRow({
    required this.accountScope,
    required this.browsingEnabled,
    required this.searchEnabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['browsing_enabled'] = Variable<bool>(browsingEnabled);
    map['search_enabled'] = Variable<bool>(searchEnabled);
    return map;
  }

  LocalPreferencesCompanion toCompanion(bool nullToAbsent) {
    return LocalPreferencesCompanion(
      accountScope: Value(accountScope),
      browsingEnabled: Value(browsingEnabled),
      searchEnabled: Value(searchEnabled),
    );
  }

  factory LocalPreferencesRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPreferencesRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      browsingEnabled: serializer.fromJson<bool>(json['browsingEnabled']),
      searchEnabled: serializer.fromJson<bool>(json['searchEnabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'browsingEnabled': serializer.toJson<bool>(browsingEnabled),
      'searchEnabled': serializer.toJson<bool>(searchEnabled),
    };
  }

  LocalPreferencesRow copyWith({
    String? accountScope,
    bool? browsingEnabled,
    bool? searchEnabled,
  }) => LocalPreferencesRow(
    accountScope: accountScope ?? this.accountScope,
    browsingEnabled: browsingEnabled ?? this.browsingEnabled,
    searchEnabled: searchEnabled ?? this.searchEnabled,
  );
  LocalPreferencesRow copyWithCompanion(LocalPreferencesCompanion data) {
    return LocalPreferencesRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      browsingEnabled: data.browsingEnabled.present
          ? data.browsingEnabled.value
          : this.browsingEnabled,
      searchEnabled: data.searchEnabled.present
          ? data.searchEnabled.value
          : this.searchEnabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPreferencesRow(')
          ..write('accountScope: $accountScope, ')
          ..write('browsingEnabled: $browsingEnabled, ')
          ..write('searchEnabled: $searchEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountScope, browsingEnabled, searchEnabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPreferencesRow &&
          other.accountScope == this.accountScope &&
          other.browsingEnabled == this.browsingEnabled &&
          other.searchEnabled == this.searchEnabled);
}

class LocalPreferencesCompanion extends UpdateCompanion<LocalPreferencesRow> {
  final Value<String> accountScope;
  final Value<bool> browsingEnabled;
  final Value<bool> searchEnabled;
  final Value<int> rowid;
  const LocalPreferencesCompanion({
    this.accountScope = const Value.absent(),
    this.browsingEnabled = const Value.absent(),
    this.searchEnabled = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPreferencesCompanion.insert({
    required String accountScope,
    this.browsingEnabled = const Value.absent(),
    this.searchEnabled = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope);
  static Insertable<LocalPreferencesRow> custom({
    Expression<String>? accountScope,
    Expression<bool>? browsingEnabled,
    Expression<bool>? searchEnabled,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (browsingEnabled != null) 'browsing_enabled': browsingEnabled,
      if (searchEnabled != null) 'search_enabled': searchEnabled,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPreferencesCompanion copyWith({
    Value<String>? accountScope,
    Value<bool>? browsingEnabled,
    Value<bool>? searchEnabled,
    Value<int>? rowid,
  }) {
    return LocalPreferencesCompanion(
      accountScope: accountScope ?? this.accountScope,
      browsingEnabled: browsingEnabled ?? this.browsingEnabled,
      searchEnabled: searchEnabled ?? this.searchEnabled,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (browsingEnabled.present) {
      map['browsing_enabled'] = Variable<bool>(browsingEnabled.value);
    }
    if (searchEnabled.present) {
      map['search_enabled'] = Variable<bool>(searchEnabled.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPreferencesCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('browsingEnabled: $browsingEnabled, ')
          ..write('searchEnabled: $searchEnabled, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BrowsingVisitsTable extends BrowsingVisits
    with TableInfo<$BrowsingVisitsTable, BrowsingVisitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BrowsingVisitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artworkIdMeta = const VerificationMeta(
    'artworkId',
  );
  @override
  late final GeneratedColumn<String> artworkId = GeneratedColumn<String>(
    'artwork_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _visitedAtMeta = const VerificationMeta(
    'visitedAt',
  );
  @override
  late final GeneratedColumn<int> visitedAt = GeneratedColumn<int>(
    'visited_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountScope,
    artworkId,
    payload,
    visitedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'browsing_visits';
  @override
  VerificationContext validateIntegrity(
    Insertable<BrowsingVisitRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('artwork_id')) {
      context.handle(
        _artworkIdMeta,
        artworkId.isAcceptableOrUnknown(data['artwork_id']!, _artworkIdMeta),
      );
    } else if (isInserting) {
      context.missing(_artworkIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('visited_at')) {
      context.handle(
        _visitedAtMeta,
        visitedAt.isAcceptableOrUnknown(data['visited_at']!, _visitedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_visitedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope, artworkId};
  @override
  BrowsingVisitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BrowsingVisitRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      artworkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      visitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}visited_at'],
      )!,
    );
  }

  @override
  $BrowsingVisitsTable createAlias(String alias) {
    return $BrowsingVisitsTable(attachedDatabase, alias);
  }
}

class BrowsingVisitRow extends DataClass
    implements Insertable<BrowsingVisitRow> {
  final String accountScope;
  final String artworkId;
  final String payload;
  final int visitedAt;
  const BrowsingVisitRow({
    required this.accountScope,
    required this.artworkId,
    required this.payload,
    required this.visitedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['artwork_id'] = Variable<String>(artworkId);
    map['payload'] = Variable<String>(payload);
    map['visited_at'] = Variable<int>(visitedAt);
    return map;
  }

  BrowsingVisitsCompanion toCompanion(bool nullToAbsent) {
    return BrowsingVisitsCompanion(
      accountScope: Value(accountScope),
      artworkId: Value(artworkId),
      payload: Value(payload),
      visitedAt: Value(visitedAt),
    );
  }

  factory BrowsingVisitRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BrowsingVisitRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      artworkId: serializer.fromJson<String>(json['artworkId']),
      payload: serializer.fromJson<String>(json['payload']),
      visitedAt: serializer.fromJson<int>(json['visitedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'artworkId': serializer.toJson<String>(artworkId),
      'payload': serializer.toJson<String>(payload),
      'visitedAt': serializer.toJson<int>(visitedAt),
    };
  }

  BrowsingVisitRow copyWith({
    String? accountScope,
    String? artworkId,
    String? payload,
    int? visitedAt,
  }) => BrowsingVisitRow(
    accountScope: accountScope ?? this.accountScope,
    artworkId: artworkId ?? this.artworkId,
    payload: payload ?? this.payload,
    visitedAt: visitedAt ?? this.visitedAt,
  );
  BrowsingVisitRow copyWithCompanion(BrowsingVisitsCompanion data) {
    return BrowsingVisitRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      artworkId: data.artworkId.present ? data.artworkId.value : this.artworkId,
      payload: data.payload.present ? data.payload.value : this.payload,
      visitedAt: data.visitedAt.present ? data.visitedAt.value : this.visitedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BrowsingVisitRow(')
          ..write('accountScope: $accountScope, ')
          ..write('artworkId: $artworkId, ')
          ..write('payload: $payload, ')
          ..write('visitedAt: $visitedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountScope, artworkId, payload, visitedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BrowsingVisitRow &&
          other.accountScope == this.accountScope &&
          other.artworkId == this.artworkId &&
          other.payload == this.payload &&
          other.visitedAt == this.visitedAt);
}

class BrowsingVisitsCompanion extends UpdateCompanion<BrowsingVisitRow> {
  final Value<String> accountScope;
  final Value<String> artworkId;
  final Value<String> payload;
  final Value<int> visitedAt;
  final Value<int> rowid;
  const BrowsingVisitsCompanion({
    this.accountScope = const Value.absent(),
    this.artworkId = const Value.absent(),
    this.payload = const Value.absent(),
    this.visitedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BrowsingVisitsCompanion.insert({
    required String accountScope,
    required String artworkId,
    required String payload,
    required int visitedAt,
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope),
       artworkId = Value(artworkId),
       payload = Value(payload),
       visitedAt = Value(visitedAt);
  static Insertable<BrowsingVisitRow> custom({
    Expression<String>? accountScope,
    Expression<String>? artworkId,
    Expression<String>? payload,
    Expression<int>? visitedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (artworkId != null) 'artwork_id': artworkId,
      if (payload != null) 'payload': payload,
      if (visitedAt != null) 'visited_at': visitedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BrowsingVisitsCompanion copyWith({
    Value<String>? accountScope,
    Value<String>? artworkId,
    Value<String>? payload,
    Value<int>? visitedAt,
    Value<int>? rowid,
  }) {
    return BrowsingVisitsCompanion(
      accountScope: accountScope ?? this.accountScope,
      artworkId: artworkId ?? this.artworkId,
      payload: payload ?? this.payload,
      visitedAt: visitedAt ?? this.visitedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (artworkId.present) {
      map['artwork_id'] = Variable<String>(artworkId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (visitedAt.present) {
      map['visited_at'] = Variable<int>(visitedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BrowsingVisitsCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('artworkId: $artworkId, ')
          ..write('payload: $payload, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SearchEntriesTable extends SearchEntries
    with TableInfo<$SearchEntriesTable, SearchEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SearchEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wordMeta = const VerificationMeta('word');
  @override
  late final GeneratedColumn<String> word = GeneratedColumn<String>(
    'word',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchedAtMeta = const VerificationMeta(
    'searchedAt',
  );
  @override
  late final GeneratedColumn<int> searchedAt = GeneratedColumn<int>(
    'searched_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountScope, word, kind, searchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'search_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SearchEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('word')) {
      context.handle(
        _wordMeta,
        word.isAcceptableOrUnknown(data['word']!, _wordMeta),
      );
    } else if (isInserting) {
      context.missing(_wordMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('searched_at')) {
      context.handle(
        _searchedAtMeta,
        searchedAt.isAcceptableOrUnknown(data['searched_at']!, _searchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_searchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope, word, kind};
  @override
  SearchEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SearchEntryRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      word: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}word'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      searchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}searched_at'],
      )!,
    );
  }

  @override
  $SearchEntriesTable createAlias(String alias) {
    return $SearchEntriesTable(attachedDatabase, alias);
  }
}

class SearchEntryRow extends DataClass implements Insertable<SearchEntryRow> {
  final String accountScope;
  final String word;
  final String kind;
  final int searchedAt;
  const SearchEntryRow({
    required this.accountScope,
    required this.word,
    required this.kind,
    required this.searchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['word'] = Variable<String>(word);
    map['kind'] = Variable<String>(kind);
    map['searched_at'] = Variable<int>(searchedAt);
    return map;
  }

  SearchEntriesCompanion toCompanion(bool nullToAbsent) {
    return SearchEntriesCompanion(
      accountScope: Value(accountScope),
      word: Value(word),
      kind: Value(kind),
      searchedAt: Value(searchedAt),
    );
  }

  factory SearchEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SearchEntryRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      word: serializer.fromJson<String>(json['word']),
      kind: serializer.fromJson<String>(json['kind']),
      searchedAt: serializer.fromJson<int>(json['searchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'word': serializer.toJson<String>(word),
      'kind': serializer.toJson<String>(kind),
      'searchedAt': serializer.toJson<int>(searchedAt),
    };
  }

  SearchEntryRow copyWith({
    String? accountScope,
    String? word,
    String? kind,
    int? searchedAt,
  }) => SearchEntryRow(
    accountScope: accountScope ?? this.accountScope,
    word: word ?? this.word,
    kind: kind ?? this.kind,
    searchedAt: searchedAt ?? this.searchedAt,
  );
  SearchEntryRow copyWithCompanion(SearchEntriesCompanion data) {
    return SearchEntryRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      word: data.word.present ? data.word.value : this.word,
      kind: data.kind.present ? data.kind.value : this.kind,
      searchedAt: data.searchedAt.present
          ? data.searchedAt.value
          : this.searchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SearchEntryRow(')
          ..write('accountScope: $accountScope, ')
          ..write('word: $word, ')
          ..write('kind: $kind, ')
          ..write('searchedAt: $searchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountScope, word, kind, searchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SearchEntryRow &&
          other.accountScope == this.accountScope &&
          other.word == this.word &&
          other.kind == this.kind &&
          other.searchedAt == this.searchedAt);
}

class SearchEntriesCompanion extends UpdateCompanion<SearchEntryRow> {
  final Value<String> accountScope;
  final Value<String> word;
  final Value<String> kind;
  final Value<int> searchedAt;
  final Value<int> rowid;
  const SearchEntriesCompanion({
    this.accountScope = const Value.absent(),
    this.word = const Value.absent(),
    this.kind = const Value.absent(),
    this.searchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SearchEntriesCompanion.insert({
    required String accountScope,
    required String word,
    required String kind,
    required int searchedAt,
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope),
       word = Value(word),
       kind = Value(kind),
       searchedAt = Value(searchedAt);
  static Insertable<SearchEntryRow> custom({
    Expression<String>? accountScope,
    Expression<String>? word,
    Expression<String>? kind,
    Expression<int>? searchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (word != null) 'word': word,
      if (kind != null) 'kind': kind,
      if (searchedAt != null) 'searched_at': searchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SearchEntriesCompanion copyWith({
    Value<String>? accountScope,
    Value<String>? word,
    Value<String>? kind,
    Value<int>? searchedAt,
    Value<int>? rowid,
  }) {
    return SearchEntriesCompanion(
      accountScope: accountScope ?? this.accountScope,
      word: word ?? this.word,
      kind: kind ?? this.kind,
      searchedAt: searchedAt ?? this.searchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (word.present) {
      map['word'] = Variable<String>(word.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (searchedAt.present) {
      map['searched_at'] = Variable<int>(searchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SearchEntriesCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('word: $word, ')
          ..write('kind: $kind, ')
          ..write('searchedAt: $searchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetadataSnapshotsTable extends MetadataSnapshots
    with TableInfo<$MetadataSnapshotsTable, MetadataSnapshotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetadataSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotKeyMeta = const VerificationMeta(
    'snapshotKey',
  );
  @override
  late final GeneratedColumn<String> snapshotKey = GeneratedColumn<String>(
    'snapshot_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<int> savedAt = GeneratedColumn<int>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountScope,
    snapshotKey,
    kind,
    payload,
    savedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'metadata_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetadataSnapshotRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('snapshot_key')) {
      context.handle(
        _snapshotKeyMeta,
        snapshotKey.isAcceptableOrUnknown(
          data['snapshot_key']!,
          _snapshotKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_snapshotKeyMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope, snapshotKey};
  @override
  MetadataSnapshotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetadataSnapshotRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      snapshotKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_key'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}saved_at'],
      )!,
    );
  }

  @override
  $MetadataSnapshotsTable createAlias(String alias) {
    return $MetadataSnapshotsTable(attachedDatabase, alias);
  }
}

class MetadataSnapshotRow extends DataClass
    implements Insertable<MetadataSnapshotRow> {
  final String accountScope;
  final String snapshotKey;
  final String kind;
  final String payload;
  final int savedAt;
  const MetadataSnapshotRow({
    required this.accountScope,
    required this.snapshotKey,
    required this.kind,
    required this.payload,
    required this.savedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['snapshot_key'] = Variable<String>(snapshotKey);
    map['kind'] = Variable<String>(kind);
    map['payload'] = Variable<String>(payload);
    map['saved_at'] = Variable<int>(savedAt);
    return map;
  }

  MetadataSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return MetadataSnapshotsCompanion(
      accountScope: Value(accountScope),
      snapshotKey: Value(snapshotKey),
      kind: Value(kind),
      payload: Value(payload),
      savedAt: Value(savedAt),
    );
  }

  factory MetadataSnapshotRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetadataSnapshotRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      snapshotKey: serializer.fromJson<String>(json['snapshotKey']),
      kind: serializer.fromJson<String>(json['kind']),
      payload: serializer.fromJson<String>(json['payload']),
      savedAt: serializer.fromJson<int>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'snapshotKey': serializer.toJson<String>(snapshotKey),
      'kind': serializer.toJson<String>(kind),
      'payload': serializer.toJson<String>(payload),
      'savedAt': serializer.toJson<int>(savedAt),
    };
  }

  MetadataSnapshotRow copyWith({
    String? accountScope,
    String? snapshotKey,
    String? kind,
    String? payload,
    int? savedAt,
  }) => MetadataSnapshotRow(
    accountScope: accountScope ?? this.accountScope,
    snapshotKey: snapshotKey ?? this.snapshotKey,
    kind: kind ?? this.kind,
    payload: payload ?? this.payload,
    savedAt: savedAt ?? this.savedAt,
  );
  MetadataSnapshotRow copyWithCompanion(MetadataSnapshotsCompanion data) {
    return MetadataSnapshotRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      snapshotKey: data.snapshotKey.present
          ? data.snapshotKey.value
          : this.snapshotKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      payload: data.payload.present ? data.payload.value : this.payload,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetadataSnapshotRow(')
          ..write('accountScope: $accountScope, ')
          ..write('snapshotKey: $snapshotKey, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(accountScope, snapshotKey, kind, payload, savedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MetadataSnapshotRow &&
          other.accountScope == this.accountScope &&
          other.snapshotKey == this.snapshotKey &&
          other.kind == this.kind &&
          other.payload == this.payload &&
          other.savedAt == this.savedAt);
}

class MetadataSnapshotsCompanion extends UpdateCompanion<MetadataSnapshotRow> {
  final Value<String> accountScope;
  final Value<String> snapshotKey;
  final Value<String> kind;
  final Value<String> payload;
  final Value<int> savedAt;
  final Value<int> rowid;
  const MetadataSnapshotsCompanion({
    this.accountScope = const Value.absent(),
    this.snapshotKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.payload = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetadataSnapshotsCompanion.insert({
    required String accountScope,
    required String snapshotKey,
    required String kind,
    required String payload,
    required int savedAt,
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope),
       snapshotKey = Value(snapshotKey),
       kind = Value(kind),
       payload = Value(payload),
       savedAt = Value(savedAt);
  static Insertable<MetadataSnapshotRow> custom({
    Expression<String>? accountScope,
    Expression<String>? snapshotKey,
    Expression<String>? kind,
    Expression<String>? payload,
    Expression<int>? savedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (snapshotKey != null) 'snapshot_key': snapshotKey,
      if (kind != null) 'kind': kind,
      if (payload != null) 'payload': payload,
      if (savedAt != null) 'saved_at': savedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MetadataSnapshotsCompanion copyWith({
    Value<String>? accountScope,
    Value<String>? snapshotKey,
    Value<String>? kind,
    Value<String>? payload,
    Value<int>? savedAt,
    Value<int>? rowid,
  }) {
    return MetadataSnapshotsCompanion(
      accountScope: accountScope ?? this.accountScope,
      snapshotKey: snapshotKey ?? this.snapshotKey,
      kind: kind ?? this.kind,
      payload: payload ?? this.payload,
      savedAt: savedAt ?? this.savedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (snapshotKey.present) {
      map['snapshot_key'] = Variable<String>(snapshotKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<int>(savedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetadataSnapshotsCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('snapshotKey: $snapshotKey, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('savedAt: $savedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DownloadJobsTable extends DownloadJobs
    with TableInfo<$DownloadJobsTable, DownloadJobRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<String> jobId = GeneratedColumn<String>(
    'job_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountScope,
    jobId,
    payload,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadJobRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('job_id')) {
      context.handle(
        _jobIdMeta,
        jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta),
      );
    } else if (isInserting) {
      context.missing(_jobIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope, jobId};
  @override
  DownloadJobRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadJobRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      jobId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}job_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DownloadJobsTable createAlias(String alias) {
    return $DownloadJobsTable(attachedDatabase, alias);
  }
}

class DownloadJobRow extends DataClass implements Insertable<DownloadJobRow> {
  final String accountScope;
  final String jobId;
  final String payload;
  final int updatedAt;
  const DownloadJobRow({
    required this.accountScope,
    required this.jobId,
    required this.payload,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['job_id'] = Variable<String>(jobId);
    map['payload'] = Variable<String>(payload);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  DownloadJobsCompanion toCompanion(bool nullToAbsent) {
    return DownloadJobsCompanion(
      accountScope: Value(accountScope),
      jobId: Value(jobId),
      payload: Value(payload),
      updatedAt: Value(updatedAt),
    );
  }

  factory DownloadJobRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadJobRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      jobId: serializer.fromJson<String>(json['jobId']),
      payload: serializer.fromJson<String>(json['payload']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'jobId': serializer.toJson<String>(jobId),
      'payload': serializer.toJson<String>(payload),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  DownloadJobRow copyWith({
    String? accountScope,
    String? jobId,
    String? payload,
    int? updatedAt,
  }) => DownloadJobRow(
    accountScope: accountScope ?? this.accountScope,
    jobId: jobId ?? this.jobId,
    payload: payload ?? this.payload,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DownloadJobRow copyWithCompanion(DownloadJobsCompanion data) {
    return DownloadJobRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      jobId: data.jobId.present ? data.jobId.value : this.jobId,
      payload: data.payload.present ? data.payload.value : this.payload,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadJobRow(')
          ..write('accountScope: $accountScope, ')
          ..write('jobId: $jobId, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountScope, jobId, payload, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadJobRow &&
          other.accountScope == this.accountScope &&
          other.jobId == this.jobId &&
          other.payload == this.payload &&
          other.updatedAt == this.updatedAt);
}

class DownloadJobsCompanion extends UpdateCompanion<DownloadJobRow> {
  final Value<String> accountScope;
  final Value<String> jobId;
  final Value<String> payload;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const DownloadJobsCompanion({
    this.accountScope = const Value.absent(),
    this.jobId = const Value.absent(),
    this.payload = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DownloadJobsCompanion.insert({
    required String accountScope,
    required String jobId,
    required String payload,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope),
       jobId = Value(jobId),
       payload = Value(payload),
       updatedAt = Value(updatedAt);
  static Insertable<DownloadJobRow> custom({
    Expression<String>? accountScope,
    Expression<String>? jobId,
    Expression<String>? payload,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (jobId != null) 'job_id': jobId,
      if (payload != null) 'payload': payload,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DownloadJobsCompanion copyWith({
    Value<String>? accountScope,
    Value<String>? jobId,
    Value<String>? payload,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return DownloadJobsCompanion(
      accountScope: accountScope ?? this.accountScope,
      jobId: jobId ?? this.jobId,
      payload: payload ?? this.payload,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<String>(jobId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadJobsCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('jobId: $jobId, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DownloadPreferencesTable extends DownloadPreferences
    with TableInfo<$DownloadPreferencesTable, DownloadPreferencesRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wifiOnlyMeta = const VerificationMeta(
    'wifiOnly',
  );
  @override
  late final GeneratedColumn<bool> wifiOnly = GeneratedColumn<bool>(
    'wifi_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("wifi_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _maxConcurrentMeta = const VerificationMeta(
    'maxConcurrent',
  );
  @override
  late final GeneratedColumn<int> maxConcurrent = GeneratedColumn<int>(
    'max_concurrent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _qualityMeta = const VerificationMeta(
    'quality',
  );
  @override
  late final GeneratedColumn<String> quality = GeneratedColumn<String>(
    'quality',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('original'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountScope,
    wifiOnly,
    maxConcurrent,
    quality,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadPreferencesRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('wifi_only')) {
      context.handle(
        _wifiOnlyMeta,
        wifiOnly.isAcceptableOrUnknown(data['wifi_only']!, _wifiOnlyMeta),
      );
    }
    if (data.containsKey('max_concurrent')) {
      context.handle(
        _maxConcurrentMeta,
        maxConcurrent.isAcceptableOrUnknown(
          data['max_concurrent']!,
          _maxConcurrentMeta,
        ),
      );
    }
    if (data.containsKey('quality')) {
      context.handle(
        _qualityMeta,
        quality.isAcceptableOrUnknown(data['quality']!, _qualityMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope};
  @override
  DownloadPreferencesRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadPreferencesRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      wifiOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}wifi_only'],
      )!,
      maxConcurrent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_concurrent'],
      )!,
      quality: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quality'],
      )!,
    );
  }

  @override
  $DownloadPreferencesTable createAlias(String alias) {
    return $DownloadPreferencesTable(attachedDatabase, alias);
  }
}

class DownloadPreferencesRow extends DataClass
    implements Insertable<DownloadPreferencesRow> {
  final String accountScope;
  final bool wifiOnly;
  final int maxConcurrent;
  final String quality;
  const DownloadPreferencesRow({
    required this.accountScope,
    required this.wifiOnly,
    required this.maxConcurrent,
    required this.quality,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['wifi_only'] = Variable<bool>(wifiOnly);
    map['max_concurrent'] = Variable<int>(maxConcurrent);
    map['quality'] = Variable<String>(quality);
    return map;
  }

  DownloadPreferencesCompanion toCompanion(bool nullToAbsent) {
    return DownloadPreferencesCompanion(
      accountScope: Value(accountScope),
      wifiOnly: Value(wifiOnly),
      maxConcurrent: Value(maxConcurrent),
      quality: Value(quality),
    );
  }

  factory DownloadPreferencesRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadPreferencesRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      wifiOnly: serializer.fromJson<bool>(json['wifiOnly']),
      maxConcurrent: serializer.fromJson<int>(json['maxConcurrent']),
      quality: serializer.fromJson<String>(json['quality']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'wifiOnly': serializer.toJson<bool>(wifiOnly),
      'maxConcurrent': serializer.toJson<int>(maxConcurrent),
      'quality': serializer.toJson<String>(quality),
    };
  }

  DownloadPreferencesRow copyWith({
    String? accountScope,
    bool? wifiOnly,
    int? maxConcurrent,
    String? quality,
  }) => DownloadPreferencesRow(
    accountScope: accountScope ?? this.accountScope,
    wifiOnly: wifiOnly ?? this.wifiOnly,
    maxConcurrent: maxConcurrent ?? this.maxConcurrent,
    quality: quality ?? this.quality,
  );
  DownloadPreferencesRow copyWithCompanion(DownloadPreferencesCompanion data) {
    return DownloadPreferencesRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      wifiOnly: data.wifiOnly.present ? data.wifiOnly.value : this.wifiOnly,
      maxConcurrent: data.maxConcurrent.present
          ? data.maxConcurrent.value
          : this.maxConcurrent,
      quality: data.quality.present ? data.quality.value : this.quality,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadPreferencesRow(')
          ..write('accountScope: $accountScope, ')
          ..write('wifiOnly: $wifiOnly, ')
          ..write('maxConcurrent: $maxConcurrent, ')
          ..write('quality: $quality')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(accountScope, wifiOnly, maxConcurrent, quality);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadPreferencesRow &&
          other.accountScope == this.accountScope &&
          other.wifiOnly == this.wifiOnly &&
          other.maxConcurrent == this.maxConcurrent &&
          other.quality == this.quality);
}

class DownloadPreferencesCompanion
    extends UpdateCompanion<DownloadPreferencesRow> {
  final Value<String> accountScope;
  final Value<bool> wifiOnly;
  final Value<int> maxConcurrent;
  final Value<String> quality;
  final Value<int> rowid;
  const DownloadPreferencesCompanion({
    this.accountScope = const Value.absent(),
    this.wifiOnly = const Value.absent(),
    this.maxConcurrent = const Value.absent(),
    this.quality = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DownloadPreferencesCompanion.insert({
    required String accountScope,
    this.wifiOnly = const Value.absent(),
    this.maxConcurrent = const Value.absent(),
    this.quality = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope);
  static Insertable<DownloadPreferencesRow> custom({
    Expression<String>? accountScope,
    Expression<bool>? wifiOnly,
    Expression<int>? maxConcurrent,
    Expression<String>? quality,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (wifiOnly != null) 'wifi_only': wifiOnly,
      if (maxConcurrent != null) 'max_concurrent': maxConcurrent,
      if (quality != null) 'quality': quality,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DownloadPreferencesCompanion copyWith({
    Value<String>? accountScope,
    Value<bool>? wifiOnly,
    Value<int>? maxConcurrent,
    Value<String>? quality,
    Value<int>? rowid,
  }) {
    return DownloadPreferencesCompanion(
      accountScope: accountScope ?? this.accountScope,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      maxConcurrent: maxConcurrent ?? this.maxConcurrent,
      quality: quality ?? this.quality,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (wifiOnly.present) {
      map['wifi_only'] = Variable<bool>(wifiOnly.value);
    }
    if (maxConcurrent.present) {
      map['max_concurrent'] = Variable<int>(maxConcurrent.value);
    }
    if (quality.present) {
      map['quality'] = Variable<String>(quality.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadPreferencesCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('wifiOnly: $wifiOnly, ')
          ..write('maxConcurrent: $maxConcurrent, ')
          ..write('quality: $quality, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ContentControlsTable extends ContentControls
    with TableInfo<$ContentControlsTable, ContentControlsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContentControlsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountScope, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'content_controls';
  @override
  VerificationContext validateIntegrity(
    Insertable<ContentControlsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope};
  @override
  ContentControlsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContentControlsRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $ContentControlsTable createAlias(String alias) {
    return $ContentControlsTable(attachedDatabase, alias);
  }
}

class ContentControlsRow extends DataClass
    implements Insertable<ContentControlsRow> {
  final String accountScope;
  final String payload;
  const ContentControlsRow({required this.accountScope, required this.payload});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  ContentControlsCompanion toCompanion(bool nullToAbsent) {
    return ContentControlsCompanion(
      accountScope: Value(accountScope),
      payload: Value(payload),
    );
  }

  factory ContentControlsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContentControlsRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'payload': serializer.toJson<String>(payload),
    };
  }

  ContentControlsRow copyWith({String? accountScope, String? payload}) =>
      ContentControlsRow(
        accountScope: accountScope ?? this.accountScope,
        payload: payload ?? this.payload,
      );
  ContentControlsRow copyWithCompanion(ContentControlsCompanion data) {
    return ContentControlsRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContentControlsRow(')
          ..write('accountScope: $accountScope, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountScope, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContentControlsRow &&
          other.accountScope == this.accountScope &&
          other.payload == this.payload);
}

class ContentControlsCompanion extends UpdateCompanion<ContentControlsRow> {
  final Value<String> accountScope;
  final Value<String> payload;
  final Value<int> rowid;
  const ContentControlsCompanion({
    this.accountScope = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ContentControlsCompanion.insert({
    required String accountScope,
    required String payload,
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope),
       payload = Value(payload);
  static Insertable<ContentControlsRow> custom({
    Expression<String>? accountScope,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ContentControlsCompanion copyWith({
    Value<String>? accountScope,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return ContentControlsCompanion(
      accountScope: accountScope ?? this.accountScope,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContentControlsCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingStatesTable extends ReadingStates
    with TableInfo<$ReadingStatesTable, ReadingStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountScopeMeta = const VerificationMeta(
    'accountScope',
  );
  @override
  late final GeneratedColumn<String> accountScope = GeneratedColumn<String>(
    'account_scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryKeyMeta = const VerificationMeta(
    'entryKey',
  );
  @override
  late final GeneratedColumn<String> entryKey = GeneratedColumn<String>(
    'entry_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountScope,
    entryKey,
    payload,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_scope')) {
      context.handle(
        _accountScopeMeta,
        accountScope.isAcceptableOrUnknown(
          data['account_scope']!,
          _accountScopeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountScopeMeta);
    }
    if (data.containsKey('entry_key')) {
      context.handle(
        _entryKeyMeta,
        entryKey.isAcceptableOrUnknown(data['entry_key']!, _entryKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_entryKeyMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountScope, entryKey};
  @override
  ReadingStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingStateRow(
      accountScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_scope'],
      )!,
      entryKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_key'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReadingStatesTable createAlias(String alias) {
    return $ReadingStatesTable(attachedDatabase, alias);
  }
}

class ReadingStateRow extends DataClass implements Insertable<ReadingStateRow> {
  final String accountScope;
  final String entryKey;
  final String payload;
  final int updatedAt;
  const ReadingStateRow({
    required this.accountScope,
    required this.entryKey,
    required this.payload,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_scope'] = Variable<String>(accountScope);
    map['entry_key'] = Variable<String>(entryKey);
    map['payload'] = Variable<String>(payload);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ReadingStatesCompanion toCompanion(bool nullToAbsent) {
    return ReadingStatesCompanion(
      accountScope: Value(accountScope),
      entryKey: Value(entryKey),
      payload: Value(payload),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadingStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingStateRow(
      accountScope: serializer.fromJson<String>(json['accountScope']),
      entryKey: serializer.fromJson<String>(json['entryKey']),
      payload: serializer.fromJson<String>(json['payload']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountScope': serializer.toJson<String>(accountScope),
      'entryKey': serializer.toJson<String>(entryKey),
      'payload': serializer.toJson<String>(payload),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ReadingStateRow copyWith({
    String? accountScope,
    String? entryKey,
    String? payload,
    int? updatedAt,
  }) => ReadingStateRow(
    accountScope: accountScope ?? this.accountScope,
    entryKey: entryKey ?? this.entryKey,
    payload: payload ?? this.payload,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReadingStateRow copyWithCompanion(ReadingStatesCompanion data) {
    return ReadingStateRow(
      accountScope: data.accountScope.present
          ? data.accountScope.value
          : this.accountScope,
      entryKey: data.entryKey.present ? data.entryKey.value : this.entryKey,
      payload: data.payload.present ? data.payload.value : this.payload,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingStateRow(')
          ..write('accountScope: $accountScope, ')
          ..write('entryKey: $entryKey, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountScope, entryKey, payload, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingStateRow &&
          other.accountScope == this.accountScope &&
          other.entryKey == this.entryKey &&
          other.payload == this.payload &&
          other.updatedAt == this.updatedAt);
}

class ReadingStatesCompanion extends UpdateCompanion<ReadingStateRow> {
  final Value<String> accountScope;
  final Value<String> entryKey;
  final Value<String> payload;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ReadingStatesCompanion({
    this.accountScope = const Value.absent(),
    this.entryKey = const Value.absent(),
    this.payload = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingStatesCompanion.insert({
    required String accountScope,
    required String entryKey,
    required String payload,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : accountScope = Value(accountScope),
       entryKey = Value(entryKey),
       payload = Value(payload),
       updatedAt = Value(updatedAt);
  static Insertable<ReadingStateRow> custom({
    Expression<String>? accountScope,
    Expression<String>? entryKey,
    Expression<String>? payload,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountScope != null) 'account_scope': accountScope,
      if (entryKey != null) 'entry_key': entryKey,
      if (payload != null) 'payload': payload,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingStatesCompanion copyWith({
    Value<String>? accountScope,
    Value<String>? entryKey,
    Value<String>? payload,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ReadingStatesCompanion(
      accountScope: accountScope ?? this.accountScope,
      entryKey: entryKey ?? this.entryKey,
      payload: payload ?? this.payload,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountScope.present) {
      map['account_scope'] = Variable<String>(accountScope.value);
    }
    if (entryKey.present) {
      map['entry_key'] = Variable<String>(entryKey.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingStatesCompanion(')
          ..write('accountScope: $accountScope, ')
          ..write('entryKey: $entryKey, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalPreferencesTable localPreferences = $LocalPreferencesTable(
    this,
  );
  late final $BrowsingVisitsTable browsingVisits = $BrowsingVisitsTable(this);
  late final $SearchEntriesTable searchEntries = $SearchEntriesTable(this);
  late final $MetadataSnapshotsTable metadataSnapshots =
      $MetadataSnapshotsTable(this);
  late final $DownloadJobsTable downloadJobs = $DownloadJobsTable(this);
  late final $DownloadPreferencesTable downloadPreferences =
      $DownloadPreferencesTable(this);
  late final $ContentControlsTable contentControls = $ContentControlsTable(
    this,
  );
  late final $ReadingStatesTable readingStates = $ReadingStatesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localPreferences,
    browsingVisits,
    searchEntries,
    metadataSnapshots,
    downloadJobs,
    downloadPreferences,
    contentControls,
    readingStates,
  ];
}

typedef $$LocalPreferencesTableCreateCompanionBuilder =
    LocalPreferencesCompanion Function({
      required String accountScope,
      Value<bool> browsingEnabled,
      Value<bool> searchEnabled,
      Value<int> rowid,
    });
typedef $$LocalPreferencesTableUpdateCompanionBuilder =
    LocalPreferencesCompanion Function({
      Value<String> accountScope,
      Value<bool> browsingEnabled,
      Value<bool> searchEnabled,
      Value<int> rowid,
    });

class $$LocalPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPreferencesTable> {
  $$LocalPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get browsingEnabled => $composableBuilder(
    column: $table.browsingEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get searchEnabled => $composableBuilder(
    column: $table.searchEnabled,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPreferencesTable> {
  $$LocalPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get browsingEnabled => $composableBuilder(
    column: $table.browsingEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get searchEnabled => $composableBuilder(
    column: $table.searchEnabled,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPreferencesTable> {
  $$LocalPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get browsingEnabled => $composableBuilder(
    column: $table.browsingEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get searchEnabled => $composableBuilder(
    column: $table.searchEnabled,
    builder: (column) => column,
  );
}

class $$LocalPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPreferencesTable,
          LocalPreferencesRow,
          $$LocalPreferencesTableFilterComposer,
          $$LocalPreferencesTableOrderingComposer,
          $$LocalPreferencesTableAnnotationComposer,
          $$LocalPreferencesTableCreateCompanionBuilder,
          $$LocalPreferencesTableUpdateCompanionBuilder,
          (
            LocalPreferencesRow,
            BaseReferences<
              _$AppDatabase,
              $LocalPreferencesTable,
              LocalPreferencesRow
            >,
          ),
          LocalPreferencesRow,
          PrefetchHooks Function()
        > {
  $$LocalPreferencesTableTableManager(
    _$AppDatabase db,
    $LocalPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<bool> browsingEnabled = const Value.absent(),
                Value<bool> searchEnabled = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPreferencesCompanion(
                accountScope: accountScope,
                browsingEnabled: browsingEnabled,
                searchEnabled: searchEnabled,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                Value<bool> browsingEnabled = const Value.absent(),
                Value<bool> searchEnabled = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPreferencesCompanion.insert(
                accountScope: accountScope,
                browsingEnabled: browsingEnabled,
                searchEnabled: searchEnabled,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPreferencesTable, LocalPreferencesRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalPreferencesTable,
                    LocalPreferencesRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPreferencesTable,
      LocalPreferencesRow,
      $$LocalPreferencesTableFilterComposer,
      $$LocalPreferencesTableOrderingComposer,
      $$LocalPreferencesTableAnnotationComposer,
      $$LocalPreferencesTableCreateCompanionBuilder,
      $$LocalPreferencesTableUpdateCompanionBuilder,
      (
        LocalPreferencesRow,
        BaseReferences<
          _$AppDatabase,
          $LocalPreferencesTable,
          LocalPreferencesRow
        >,
      ),
      LocalPreferencesRow,
      PrefetchHooks Function()
    >;
typedef $$BrowsingVisitsTableCreateCompanionBuilder =
    BrowsingVisitsCompanion Function({
      required String accountScope,
      required String artworkId,
      required String payload,
      required int visitedAt,
      Value<int> rowid,
    });
typedef $$BrowsingVisitsTableUpdateCompanionBuilder =
    BrowsingVisitsCompanion Function({
      Value<String> accountScope,
      Value<String> artworkId,
      Value<String> payload,
      Value<int> visitedAt,
      Value<int> rowid,
    });

class $$BrowsingVisitsTableFilterComposer
    extends Composer<_$AppDatabase, $BrowsingVisitsTable> {
  $$BrowsingVisitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artworkId => $composableBuilder(
    column: $table.artworkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BrowsingVisitsTableOrderingComposer
    extends Composer<_$AppDatabase, $BrowsingVisitsTable> {
  $$BrowsingVisitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkId => $composableBuilder(
    column: $table.artworkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BrowsingVisitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BrowsingVisitsTable> {
  $$BrowsingVisitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<String> get artworkId =>
      $composableBuilder(column: $table.artworkId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => column);
}

class $$BrowsingVisitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BrowsingVisitsTable,
          BrowsingVisitRow,
          $$BrowsingVisitsTableFilterComposer,
          $$BrowsingVisitsTableOrderingComposer,
          $$BrowsingVisitsTableAnnotationComposer,
          $$BrowsingVisitsTableCreateCompanionBuilder,
          $$BrowsingVisitsTableUpdateCompanionBuilder,
          (
            BrowsingVisitRow,
            BaseReferences<
              _$AppDatabase,
              $BrowsingVisitsTable,
              BrowsingVisitRow
            >,
          ),
          BrowsingVisitRow,
          PrefetchHooks Function()
        > {
  $$BrowsingVisitsTableTableManager(
    _$AppDatabase db,
    $BrowsingVisitsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BrowsingVisitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BrowsingVisitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BrowsingVisitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<String> artworkId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> visitedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BrowsingVisitsCompanion(
                accountScope: accountScope,
                artworkId: artworkId,
                payload: payload,
                visitedAt: visitedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                required String artworkId,
                required String payload,
                required int visitedAt,
                Value<int> rowid = const Value.absent(),
              }) => BrowsingVisitsCompanion.insert(
                accountScope: accountScope,
                artworkId: artworkId,
                payload: payload,
                visitedAt: visitedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BrowsingVisitsTable, BrowsingVisitRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BrowsingVisitsTable,
                    BrowsingVisitRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BrowsingVisitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BrowsingVisitsTable,
      BrowsingVisitRow,
      $$BrowsingVisitsTableFilterComposer,
      $$BrowsingVisitsTableOrderingComposer,
      $$BrowsingVisitsTableAnnotationComposer,
      $$BrowsingVisitsTableCreateCompanionBuilder,
      $$BrowsingVisitsTableUpdateCompanionBuilder,
      (
        BrowsingVisitRow,
        BaseReferences<_$AppDatabase, $BrowsingVisitsTable, BrowsingVisitRow>,
      ),
      BrowsingVisitRow,
      PrefetchHooks Function()
    >;
typedef $$SearchEntriesTableCreateCompanionBuilder =
    SearchEntriesCompanion Function({
      required String accountScope,
      required String word,
      required String kind,
      required int searchedAt,
      Value<int> rowid,
    });
typedef $$SearchEntriesTableUpdateCompanionBuilder =
    SearchEntriesCompanion Function({
      Value<String> accountScope,
      Value<String> word,
      Value<String> kind,
      Value<int> searchedAt,
      Value<int> rowid,
    });

class $$SearchEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SearchEntriesTable> {
  $$SearchEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get searchedAt => $composableBuilder(
    column: $table.searchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SearchEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SearchEntriesTable> {
  $$SearchEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get searchedAt => $composableBuilder(
    column: $table.searchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SearchEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SearchEntriesTable> {
  $$SearchEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<String> get word =>
      $composableBuilder(column: $table.word, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get searchedAt => $composableBuilder(
    column: $table.searchedAt,
    builder: (column) => column,
  );
}

class $$SearchEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SearchEntriesTable,
          SearchEntryRow,
          $$SearchEntriesTableFilterComposer,
          $$SearchEntriesTableOrderingComposer,
          $$SearchEntriesTableAnnotationComposer,
          $$SearchEntriesTableCreateCompanionBuilder,
          $$SearchEntriesTableUpdateCompanionBuilder,
          (
            SearchEntryRow,
            BaseReferences<_$AppDatabase, $SearchEntriesTable, SearchEntryRow>,
          ),
          SearchEntryRow,
          PrefetchHooks Function()
        > {
  $$SearchEntriesTableTableManager(_$AppDatabase db, $SearchEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SearchEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SearchEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SearchEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<String> word = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> searchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SearchEntriesCompanion(
                accountScope: accountScope,
                word: word,
                kind: kind,
                searchedAt: searchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                required String word,
                required String kind,
                required int searchedAt,
                Value<int> rowid = const Value.absent(),
              }) => SearchEntriesCompanion.insert(
                accountScope: accountScope,
                word: word,
                kind: kind,
                searchedAt: searchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SearchEntriesTable, SearchEntryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SearchEntriesTable,
                    SearchEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SearchEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SearchEntriesTable,
      SearchEntryRow,
      $$SearchEntriesTableFilterComposer,
      $$SearchEntriesTableOrderingComposer,
      $$SearchEntriesTableAnnotationComposer,
      $$SearchEntriesTableCreateCompanionBuilder,
      $$SearchEntriesTableUpdateCompanionBuilder,
      (
        SearchEntryRow,
        BaseReferences<_$AppDatabase, $SearchEntriesTable, SearchEntryRow>,
      ),
      SearchEntryRow,
      PrefetchHooks Function()
    >;
typedef $$MetadataSnapshotsTableCreateCompanionBuilder =
    MetadataSnapshotsCompanion Function({
      required String accountScope,
      required String snapshotKey,
      required String kind,
      required String payload,
      required int savedAt,
      Value<int> rowid,
    });
typedef $$MetadataSnapshotsTableUpdateCompanionBuilder =
    MetadataSnapshotsCompanion Function({
      Value<String> accountScope,
      Value<String> snapshotKey,
      Value<String> kind,
      Value<String> payload,
      Value<int> savedAt,
      Value<int> rowid,
    });

class $$MetadataSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $MetadataSnapshotsTable> {
  $$MetadataSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotKey => $composableBuilder(
    column: $table.snapshotKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetadataSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $MetadataSnapshotsTable> {
  $$MetadataSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotKey => $composableBuilder(
    column: $table.snapshotKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetadataSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MetadataSnapshotsTable> {
  $$MetadataSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotKey => $composableBuilder(
    column: $table.snapshotKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);
}

class $$MetadataSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MetadataSnapshotsTable,
          MetadataSnapshotRow,
          $$MetadataSnapshotsTableFilterComposer,
          $$MetadataSnapshotsTableOrderingComposer,
          $$MetadataSnapshotsTableAnnotationComposer,
          $$MetadataSnapshotsTableCreateCompanionBuilder,
          $$MetadataSnapshotsTableUpdateCompanionBuilder,
          (
            MetadataSnapshotRow,
            BaseReferences<
              _$AppDatabase,
              $MetadataSnapshotsTable,
              MetadataSnapshotRow
            >,
          ),
          MetadataSnapshotRow,
          PrefetchHooks Function()
        > {
  $$MetadataSnapshotsTableTableManager(
    _$AppDatabase db,
    $MetadataSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetadataSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetadataSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetadataSnapshotsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<String> snapshotKey = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> savedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MetadataSnapshotsCompanion(
                accountScope: accountScope,
                snapshotKey: snapshotKey,
                kind: kind,
                payload: payload,
                savedAt: savedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                required String snapshotKey,
                required String kind,
                required String payload,
                required int savedAt,
                Value<int> rowid = const Value.absent(),
              }) => MetadataSnapshotsCompanion.insert(
                accountScope: accountScope,
                snapshotKey: snapshotKey,
                kind: kind,
                payload: payload,
                savedAt: savedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetadataSnapshotsTable, MetadataSnapshotRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MetadataSnapshotsTable,
                    MetadataSnapshotRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetadataSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MetadataSnapshotsTable,
      MetadataSnapshotRow,
      $$MetadataSnapshotsTableFilterComposer,
      $$MetadataSnapshotsTableOrderingComposer,
      $$MetadataSnapshotsTableAnnotationComposer,
      $$MetadataSnapshotsTableCreateCompanionBuilder,
      $$MetadataSnapshotsTableUpdateCompanionBuilder,
      (
        MetadataSnapshotRow,
        BaseReferences<
          _$AppDatabase,
          $MetadataSnapshotsTable,
          MetadataSnapshotRow
        >,
      ),
      MetadataSnapshotRow,
      PrefetchHooks Function()
    >;
typedef $$DownloadJobsTableCreateCompanionBuilder =
    DownloadJobsCompanion Function({
      required String accountScope,
      required String jobId,
      required String payload,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$DownloadJobsTableUpdateCompanionBuilder =
    DownloadJobsCompanion Function({
      Value<String> accountScope,
      Value<String> jobId,
      Value<String> payload,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$DownloadJobsTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadJobsTable> {
  $$DownloadJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DownloadJobsTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadJobsTable> {
  $$DownloadJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadJobsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadJobsTable> {
  $$DownloadJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<String> get jobId =>
      $composableBuilder(column: $table.jobId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DownloadJobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadJobsTable,
          DownloadJobRow,
          $$DownloadJobsTableFilterComposer,
          $$DownloadJobsTableOrderingComposer,
          $$DownloadJobsTableAnnotationComposer,
          $$DownloadJobsTableCreateCompanionBuilder,
          $$DownloadJobsTableUpdateCompanionBuilder,
          (
            DownloadJobRow,
            BaseReferences<_$AppDatabase, $DownloadJobsTable, DownloadJobRow>,
          ),
          DownloadJobRow,
          PrefetchHooks Function()
        > {
  $$DownloadJobsTableTableManager(_$AppDatabase db, $DownloadJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<String> jobId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadJobsCompanion(
                accountScope: accountScope,
                jobId: jobId,
                payload: payload,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                required String jobId,
                required String payload,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DownloadJobsCompanion.insert(
                accountScope: accountScope,
                jobId: jobId,
                payload: payload,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DownloadJobsTable, DownloadJobRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DownloadJobsTable,
                    DownloadJobRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DownloadJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadJobsTable,
      DownloadJobRow,
      $$DownloadJobsTableFilterComposer,
      $$DownloadJobsTableOrderingComposer,
      $$DownloadJobsTableAnnotationComposer,
      $$DownloadJobsTableCreateCompanionBuilder,
      $$DownloadJobsTableUpdateCompanionBuilder,
      (
        DownloadJobRow,
        BaseReferences<_$AppDatabase, $DownloadJobsTable, DownloadJobRow>,
      ),
      DownloadJobRow,
      PrefetchHooks Function()
    >;
typedef $$DownloadPreferencesTableCreateCompanionBuilder =
    DownloadPreferencesCompanion Function({
      required String accountScope,
      Value<bool> wifiOnly,
      Value<int> maxConcurrent,
      Value<String> quality,
      Value<int> rowid,
    });
typedef $$DownloadPreferencesTableUpdateCompanionBuilder =
    DownloadPreferencesCompanion Function({
      Value<String> accountScope,
      Value<bool> wifiOnly,
      Value<int> maxConcurrent,
      Value<String> quality,
      Value<int> rowid,
    });

class $$DownloadPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadPreferencesTable> {
  $$DownloadPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wifiOnly => $composableBuilder(
    column: $table.wifiOnly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxConcurrent => $composableBuilder(
    column: $table.maxConcurrent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DownloadPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadPreferencesTable> {
  $$DownloadPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wifiOnly => $composableBuilder(
    column: $table.wifiOnly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxConcurrent => $composableBuilder(
    column: $table.maxConcurrent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadPreferencesTable> {
  $$DownloadPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get wifiOnly =>
      $composableBuilder(column: $table.wifiOnly, builder: (column) => column);

  GeneratedColumn<int> get maxConcurrent => $composableBuilder(
    column: $table.maxConcurrent,
    builder: (column) => column,
  );

  GeneratedColumn<String> get quality =>
      $composableBuilder(column: $table.quality, builder: (column) => column);
}

class $$DownloadPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadPreferencesTable,
          DownloadPreferencesRow,
          $$DownloadPreferencesTableFilterComposer,
          $$DownloadPreferencesTableOrderingComposer,
          $$DownloadPreferencesTableAnnotationComposer,
          $$DownloadPreferencesTableCreateCompanionBuilder,
          $$DownloadPreferencesTableUpdateCompanionBuilder,
          (
            DownloadPreferencesRow,
            BaseReferences<
              _$AppDatabase,
              $DownloadPreferencesTable,
              DownloadPreferencesRow
            >,
          ),
          DownloadPreferencesRow,
          PrefetchHooks Function()
        > {
  $$DownloadPreferencesTableTableManager(
    _$AppDatabase db,
    $DownloadPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadPreferencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DownloadPreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<bool> wifiOnly = const Value.absent(),
                Value<int> maxConcurrent = const Value.absent(),
                Value<String> quality = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadPreferencesCompanion(
                accountScope: accountScope,
                wifiOnly: wifiOnly,
                maxConcurrent: maxConcurrent,
                quality: quality,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                Value<bool> wifiOnly = const Value.absent(),
                Value<int> maxConcurrent = const Value.absent(),
                Value<String> quality = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadPreferencesCompanion.insert(
                accountScope: accountScope,
                wifiOnly: wifiOnly,
                maxConcurrent: maxConcurrent,
                quality: quality,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $DownloadPreferencesTable,
                    DownloadPreferencesRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DownloadPreferencesTable,
                    DownloadPreferencesRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DownloadPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadPreferencesTable,
      DownloadPreferencesRow,
      $$DownloadPreferencesTableFilterComposer,
      $$DownloadPreferencesTableOrderingComposer,
      $$DownloadPreferencesTableAnnotationComposer,
      $$DownloadPreferencesTableCreateCompanionBuilder,
      $$DownloadPreferencesTableUpdateCompanionBuilder,
      (
        DownloadPreferencesRow,
        BaseReferences<
          _$AppDatabase,
          $DownloadPreferencesTable,
          DownloadPreferencesRow
        >,
      ),
      DownloadPreferencesRow,
      PrefetchHooks Function()
    >;
typedef $$ContentControlsTableCreateCompanionBuilder =
    ContentControlsCompanion Function({
      required String accountScope,
      required String payload,
      Value<int> rowid,
    });
typedef $$ContentControlsTableUpdateCompanionBuilder =
    ContentControlsCompanion Function({
      Value<String> accountScope,
      Value<String> payload,
      Value<int> rowid,
    });

class $$ContentControlsTableFilterComposer
    extends Composer<_$AppDatabase, $ContentControlsTable> {
  $$ContentControlsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ContentControlsTableOrderingComposer
    extends Composer<_$AppDatabase, $ContentControlsTable> {
  $$ContentControlsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ContentControlsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ContentControlsTable> {
  $$ContentControlsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$ContentControlsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ContentControlsTable,
          ContentControlsRow,
          $$ContentControlsTableFilterComposer,
          $$ContentControlsTableOrderingComposer,
          $$ContentControlsTableAnnotationComposer,
          $$ContentControlsTableCreateCompanionBuilder,
          $$ContentControlsTableUpdateCompanionBuilder,
          (
            ContentControlsRow,
            BaseReferences<
              _$AppDatabase,
              $ContentControlsTable,
              ContentControlsRow
            >,
          ),
          ContentControlsRow,
          PrefetchHooks Function()
        > {
  $$ContentControlsTableTableManager(
    _$AppDatabase db,
    $ContentControlsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContentControlsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContentControlsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContentControlsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContentControlsCompanion(
                accountScope: accountScope,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => ContentControlsCompanion.insert(
                accountScope: accountScope,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ContentControlsTable, ContentControlsRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ContentControlsTable,
                    ContentControlsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ContentControlsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ContentControlsTable,
      ContentControlsRow,
      $$ContentControlsTableFilterComposer,
      $$ContentControlsTableOrderingComposer,
      $$ContentControlsTableAnnotationComposer,
      $$ContentControlsTableCreateCompanionBuilder,
      $$ContentControlsTableUpdateCompanionBuilder,
      (
        ContentControlsRow,
        BaseReferences<
          _$AppDatabase,
          $ContentControlsTable,
          ContentControlsRow
        >,
      ),
      ContentControlsRow,
      PrefetchHooks Function()
    >;
typedef $$ReadingStatesTableCreateCompanionBuilder =
    ReadingStatesCompanion Function({
      required String accountScope,
      required String entryKey,
      required String payload,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$ReadingStatesTableUpdateCompanionBuilder =
    ReadingStatesCompanion Function({
      Value<String> accountScope,
      Value<String> entryKey,
      Value<String> payload,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$ReadingStatesTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingStatesTable> {
  $$ReadingStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryKey => $composableBuilder(
    column: $table.entryKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingStatesTable> {
  $$ReadingStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryKey => $composableBuilder(
    column: $table.entryKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingStatesTable> {
  $$ReadingStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountScope => $composableBuilder(
    column: $table.accountScope,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entryKey =>
      $composableBuilder(column: $table.entryKey, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReadingStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingStatesTable,
          ReadingStateRow,
          $$ReadingStatesTableFilterComposer,
          $$ReadingStatesTableOrderingComposer,
          $$ReadingStatesTableAnnotationComposer,
          $$ReadingStatesTableCreateCompanionBuilder,
          $$ReadingStatesTableUpdateCompanionBuilder,
          (
            ReadingStateRow,
            BaseReferences<_$AppDatabase, $ReadingStatesTable, ReadingStateRow>,
          ),
          ReadingStateRow,
          PrefetchHooks Function()
        > {
  $$ReadingStatesTableTableManager(_$AppDatabase db, $ReadingStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountScope = const Value.absent(),
                Value<String> entryKey = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingStatesCompanion(
                accountScope: accountScope,
                entryKey: entryKey,
                payload: payload,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountScope,
                required String entryKey,
                required String payload,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ReadingStatesCompanion.insert(
                accountScope: accountScope,
                entryKey: entryKey,
                payload: payload,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadingStatesTable, ReadingStateRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ReadingStatesTable,
                    ReadingStateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingStatesTable,
      ReadingStateRow,
      $$ReadingStatesTableFilterComposer,
      $$ReadingStatesTableOrderingComposer,
      $$ReadingStatesTableAnnotationComposer,
      $$ReadingStatesTableCreateCompanionBuilder,
      $$ReadingStatesTableUpdateCompanionBuilder,
      (
        ReadingStateRow,
        BaseReferences<_$AppDatabase, $ReadingStatesTable, ReadingStateRow>,
      ),
      ReadingStateRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalPreferencesTableTableManager get localPreferences =>
      $$LocalPreferencesTableTableManager(_db, _db.localPreferences);
  $$BrowsingVisitsTableTableManager get browsingVisits =>
      $$BrowsingVisitsTableTableManager(_db, _db.browsingVisits);
  $$SearchEntriesTableTableManager get searchEntries =>
      $$SearchEntriesTableTableManager(_db, _db.searchEntries);
  $$MetadataSnapshotsTableTableManager get metadataSnapshots =>
      $$MetadataSnapshotsTableTableManager(_db, _db.metadataSnapshots);
  $$DownloadJobsTableTableManager get downloadJobs =>
      $$DownloadJobsTableTableManager(_db, _db.downloadJobs);
  $$DownloadPreferencesTableTableManager get downloadPreferences =>
      $$DownloadPreferencesTableTableManager(_db, _db.downloadPreferences);
  $$ContentControlsTableTableManager get contentControls =>
      $$ContentControlsTableTableManager(_db, _db.contentControls);
  $$ReadingStatesTableTableManager get readingStates =>
      $$ReadingStatesTableTableManager(_db, _db.readingStates);
}
