// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_database.dart';

// ignore_for_file: type=lint
class SavedVocabularyItems extends Table
    with TableInfo<SavedVocabularyItems, SavedVocabularyItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SavedVocabularyItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _wordSenseStableIdMeta =
      const VerificationMeta('wordSenseStableId');
  late final GeneratedColumn<String> wordSenseStableId =
      GeneratedColumn<String>('word_sense_stable_id', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL UNIQUE');
  static const VerificationMeta _headwordSnapshotMeta =
      const VerificationMeta('headwordSnapshot');
  late final GeneratedColumn<String> headwordSnapshot = GeneratedColumn<String>(
      'headword_snapshot', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _definitionSnapshotMeta =
      const VerificationMeta('definitionSnapshot');
  late final GeneratedColumn<String> definitionSnapshot =
      GeneratedColumn<String>('definition_snapshot', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _isOrphanedMeta =
      const VerificationMeta('isOrphaned');
  late final GeneratedColumn<bool> isOrphaned = GeneratedColumn<bool>(
      'is_orphaned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      $customConstraints: 'NOT NULL DEFAULT FALSE',
      defaultValue: const CustomExpression('FALSE'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        wordSenseStableId,
        headwordSnapshot,
        definitionSnapshot,
        isOrphaned,
        createdAt,
        lastModified
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_vocabulary_items';
  @override
  VerificationContext validateIntegrity(
      Insertable<SavedVocabularyItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('word_sense_stable_id')) {
      context.handle(
          _wordSenseStableIdMeta,
          wordSenseStableId.isAcceptableOrUnknown(
              data['word_sense_stable_id']!, _wordSenseStableIdMeta));
    } else if (isInserting) {
      context.missing(_wordSenseStableIdMeta);
    }
    if (data.containsKey('headword_snapshot')) {
      context.handle(
          _headwordSnapshotMeta,
          headwordSnapshot.isAcceptableOrUnknown(
              data['headword_snapshot']!, _headwordSnapshotMeta));
    } else if (isInserting) {
      context.missing(_headwordSnapshotMeta);
    }
    if (data.containsKey('definition_snapshot')) {
      context.handle(
          _definitionSnapshotMeta,
          definitionSnapshot.isAcceptableOrUnknown(
              data['definition_snapshot']!, _definitionSnapshotMeta));
    } else if (isInserting) {
      context.missing(_definitionSnapshotMeta);
    }
    if (data.containsKey('is_orphaned')) {
      context.handle(
          _isOrphanedMeta,
          isOrphaned.isAcceptableOrUnknown(
              data['is_orphaned']!, _isOrphanedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedVocabularyItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedVocabularyItem(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      wordSenseStableId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}word_sense_stable_id'])!,
      headwordSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}headword_snapshot'])!,
      definitionSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}definition_snapshot'])!,
      isOrphaned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_orphaned'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  SavedVocabularyItems createAlias(String alias) {
    return SavedVocabularyItems(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class SavedVocabularyItem extends DataClass
    implements Insertable<SavedVocabularyItem> {
  final String id;
  final String wordSenseStableId;

  /// idempotent save (Property 33)
  final String headwordSnapshot;
  final String definitionSnapshot;
  final bool isOrphaned;
  final DateTime createdAt;
  final DateTime lastModified;
  const SavedVocabularyItem(
      {required this.id,
      required this.wordSenseStableId,
      required this.headwordSnapshot,
      required this.definitionSnapshot,
      required this.isOrphaned,
      required this.createdAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['word_sense_stable_id'] = Variable<String>(wordSenseStableId);
    map['headword_snapshot'] = Variable<String>(headwordSnapshot);
    map['definition_snapshot'] = Variable<String>(definitionSnapshot);
    map['is_orphaned'] = Variable<bool>(isOrphaned);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  SavedVocabularyItemsCompanion toCompanion(bool nullToAbsent) {
    return SavedVocabularyItemsCompanion(
      id: Value(id),
      wordSenseStableId: Value(wordSenseStableId),
      headwordSnapshot: Value(headwordSnapshot),
      definitionSnapshot: Value(definitionSnapshot),
      isOrphaned: Value(isOrphaned),
      createdAt: Value(createdAt),
      lastModified: Value(lastModified),
    );
  }

  factory SavedVocabularyItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedVocabularyItem(
      id: serializer.fromJson<String>(json['id']),
      wordSenseStableId:
          serializer.fromJson<String>(json['word_sense_stable_id']),
      headwordSnapshot: serializer.fromJson<String>(json['headword_snapshot']),
      definitionSnapshot:
          serializer.fromJson<String>(json['definition_snapshot']),
      isOrphaned: serializer.fromJson<bool>(json['is_orphaned']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'word_sense_stable_id': serializer.toJson<String>(wordSenseStableId),
      'headword_snapshot': serializer.toJson<String>(headwordSnapshot),
      'definition_snapshot': serializer.toJson<String>(definitionSnapshot),
      'is_orphaned': serializer.toJson<bool>(isOrphaned),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  SavedVocabularyItem copyWith(
          {String? id,
          String? wordSenseStableId,
          String? headwordSnapshot,
          String? definitionSnapshot,
          bool? isOrphaned,
          DateTime? createdAt,
          DateTime? lastModified}) =>
      SavedVocabularyItem(
        id: id ?? this.id,
        wordSenseStableId: wordSenseStableId ?? this.wordSenseStableId,
        headwordSnapshot: headwordSnapshot ?? this.headwordSnapshot,
        definitionSnapshot: definitionSnapshot ?? this.definitionSnapshot,
        isOrphaned: isOrphaned ?? this.isOrphaned,
        createdAt: createdAt ?? this.createdAt,
        lastModified: lastModified ?? this.lastModified,
      );
  SavedVocabularyItem copyWithCompanion(SavedVocabularyItemsCompanion data) {
    return SavedVocabularyItem(
      id: data.id.present ? data.id.value : this.id,
      wordSenseStableId: data.wordSenseStableId.present
          ? data.wordSenseStableId.value
          : this.wordSenseStableId,
      headwordSnapshot: data.headwordSnapshot.present
          ? data.headwordSnapshot.value
          : this.headwordSnapshot,
      definitionSnapshot: data.definitionSnapshot.present
          ? data.definitionSnapshot.value
          : this.definitionSnapshot,
      isOrphaned:
          data.isOrphaned.present ? data.isOrphaned.value : this.isOrphaned,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedVocabularyItem(')
          ..write('id: $id, ')
          ..write('wordSenseStableId: $wordSenseStableId, ')
          ..write('headwordSnapshot: $headwordSnapshot, ')
          ..write('definitionSnapshot: $definitionSnapshot, ')
          ..write('isOrphaned: $isOrphaned, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, wordSenseStableId, headwordSnapshot,
      definitionSnapshot, isOrphaned, createdAt, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedVocabularyItem &&
          other.id == this.id &&
          other.wordSenseStableId == this.wordSenseStableId &&
          other.headwordSnapshot == this.headwordSnapshot &&
          other.definitionSnapshot == this.definitionSnapshot &&
          other.isOrphaned == this.isOrphaned &&
          other.createdAt == this.createdAt &&
          other.lastModified == this.lastModified);
}

class SavedVocabularyItemsCompanion
    extends UpdateCompanion<SavedVocabularyItem> {
  final Value<String> id;
  final Value<String> wordSenseStableId;
  final Value<String> headwordSnapshot;
  final Value<String> definitionSnapshot;
  final Value<bool> isOrphaned;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const SavedVocabularyItemsCompanion({
    this.id = const Value.absent(),
    this.wordSenseStableId = const Value.absent(),
    this.headwordSnapshot = const Value.absent(),
    this.definitionSnapshot = const Value.absent(),
    this.isOrphaned = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedVocabularyItemsCompanion.insert({
    required String id,
    required String wordSenseStableId,
    required String headwordSnapshot,
    required String definitionSnapshot,
    this.isOrphaned = const Value.absent(),
    required DateTime createdAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        wordSenseStableId = Value(wordSenseStableId),
        headwordSnapshot = Value(headwordSnapshot),
        definitionSnapshot = Value(definitionSnapshot),
        createdAt = Value(createdAt),
        lastModified = Value(lastModified);
  static Insertable<SavedVocabularyItem> custom({
    Expression<String>? id,
    Expression<String>? wordSenseStableId,
    Expression<String>? headwordSnapshot,
    Expression<String>? definitionSnapshot,
    Expression<bool>? isOrphaned,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordSenseStableId != null) 'word_sense_stable_id': wordSenseStableId,
      if (headwordSnapshot != null) 'headword_snapshot': headwordSnapshot,
      if (definitionSnapshot != null) 'definition_snapshot': definitionSnapshot,
      if (isOrphaned != null) 'is_orphaned': isOrphaned,
      if (createdAt != null) 'created_at': createdAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedVocabularyItemsCompanion copyWith(
      {Value<String>? id,
      Value<String>? wordSenseStableId,
      Value<String>? headwordSnapshot,
      Value<String>? definitionSnapshot,
      Value<bool>? isOrphaned,
      Value<DateTime>? createdAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return SavedVocabularyItemsCompanion(
      id: id ?? this.id,
      wordSenseStableId: wordSenseStableId ?? this.wordSenseStableId,
      headwordSnapshot: headwordSnapshot ?? this.headwordSnapshot,
      definitionSnapshot: definitionSnapshot ?? this.definitionSnapshot,
      isOrphaned: isOrphaned ?? this.isOrphaned,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (wordSenseStableId.present) {
      map['word_sense_stable_id'] = Variable<String>(wordSenseStableId.value);
    }
    if (headwordSnapshot.present) {
      map['headword_snapshot'] = Variable<String>(headwordSnapshot.value);
    }
    if (definitionSnapshot.present) {
      map['definition_snapshot'] = Variable<String>(definitionSnapshot.value);
    }
    if (isOrphaned.present) {
      map['is_orphaned'] = Variable<bool>(isOrphaned.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedVocabularyItemsCompanion(')
          ..write('id: $id, ')
          ..write('wordSenseStableId: $wordSenseStableId, ')
          ..write('headwordSnapshot: $headwordSnapshot, ')
          ..write('definitionSnapshot: $definitionSnapshot, ')
          ..write('isOrphaned: $isOrphaned, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Collections extends Table with TableInfo<Collections, Collection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Collections(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collections';
  @override
  VerificationContext validateIntegrity(Insertable<Collection> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Collection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Collection(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  Collections createAlias(String alias) {
    return Collections(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Collection extends DataClass implements Insertable<Collection> {
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime lastModified;
  const Collection(
      {required this.id,
      required this.name,
      required this.createdAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  CollectionsCompanion toCompanion(bool nullToAbsent) {
    return CollectionsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      lastModified: Value(lastModified),
    );
  }

  factory Collection.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Collection(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  Collection copyWith(
          {String? id,
          String? name,
          DateTime? createdAt,
          DateTime? lastModified}) =>
      Collection(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
        lastModified: lastModified ?? this.lastModified,
      );
  Collection copyWithCompanion(CollectionsCompanion data) {
    return Collection(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Collection(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Collection &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.lastModified == this.lastModified);
}

class CollectionsCompanion extends UpdateCompanion<Collection> {
  final Value<String> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const CollectionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionsCompanion.insert({
    required String id,
    required String name,
    required DateTime createdAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        createdAt = Value(createdAt),
        lastModified = Value(lastModified);
  static Insertable<Collection> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<DateTime>? createdAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return CollectionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CollectionMemberships extends Table
    with TableInfo<CollectionMemberships, CollectionMembership> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CollectionMemberships(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _savedItemIdMeta =
      const VerificationMeta('savedItemId');
  late final GeneratedColumn<String> savedItemId = GeneratedColumn<String>(
      'saved_item_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES saved_vocabulary_items(id)');
  static const VerificationMeta _collectionIdMeta =
      const VerificationMeta('collectionId');
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
      'collection_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES collections(id)');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, savedItemId, collectionId, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collection_memberships';
  @override
  VerificationContext validateIntegrity(
      Insertable<CollectionMembership> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('saved_item_id')) {
      context.handle(
          _savedItemIdMeta,
          savedItemId.isAcceptableOrUnknown(
              data['saved_item_id']!, _savedItemIdMeta));
    } else if (isInserting) {
      context.missing(_savedItemIdMeta);
    }
    if (data.containsKey('collection_id')) {
      context.handle(
          _collectionIdMeta,
          collectionId.isAcceptableOrUnknown(
              data['collection_id']!, _collectionIdMeta));
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {savedItemId, collectionId},
      ];
  @override
  CollectionMembership map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionMembership(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      savedItemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}saved_item_id'])!,
      collectionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}collection_id'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  CollectionMemberships createAlias(String alias) {
    return CollectionMemberships(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints =>
      const ['UNIQUE (saved_item_id, collection_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class CollectionMembership extends DataClass
    implements Insertable<CollectionMembership> {
  final String id;
  final String savedItemId;
  final String collectionId;
  final DateTime lastModified;
  const CollectionMembership(
      {required this.id,
      required this.savedItemId,
      required this.collectionId,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['saved_item_id'] = Variable<String>(savedItemId);
    map['collection_id'] = Variable<String>(collectionId);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  CollectionMembershipsCompanion toCompanion(bool nullToAbsent) {
    return CollectionMembershipsCompanion(
      id: Value(id),
      savedItemId: Value(savedItemId),
      collectionId: Value(collectionId),
      lastModified: Value(lastModified),
    );
  }

  factory CollectionMembership.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionMembership(
      id: serializer.fromJson<String>(json['id']),
      savedItemId: serializer.fromJson<String>(json['saved_item_id']),
      collectionId: serializer.fromJson<String>(json['collection_id']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'saved_item_id': serializer.toJson<String>(savedItemId),
      'collection_id': serializer.toJson<String>(collectionId),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  CollectionMembership copyWith(
          {String? id,
          String? savedItemId,
          String? collectionId,
          DateTime? lastModified}) =>
      CollectionMembership(
        id: id ?? this.id,
        savedItemId: savedItemId ?? this.savedItemId,
        collectionId: collectionId ?? this.collectionId,
        lastModified: lastModified ?? this.lastModified,
      );
  CollectionMembership copyWithCompanion(CollectionMembershipsCompanion data) {
    return CollectionMembership(
      id: data.id.present ? data.id.value : this.id,
      savedItemId:
          data.savedItemId.present ? data.savedItemId.value : this.savedItemId,
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionMembership(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('collectionId: $collectionId, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, savedItemId, collectionId, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionMembership &&
          other.id == this.id &&
          other.savedItemId == this.savedItemId &&
          other.collectionId == this.collectionId &&
          other.lastModified == this.lastModified);
}

class CollectionMembershipsCompanion
    extends UpdateCompanion<CollectionMembership> {
  final Value<String> id;
  final Value<String> savedItemId;
  final Value<String> collectionId;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const CollectionMembershipsCompanion({
    this.id = const Value.absent(),
    this.savedItemId = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionMembershipsCompanion.insert({
    required String id,
    required String savedItemId,
    required String collectionId,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        savedItemId = Value(savedItemId),
        collectionId = Value(collectionId),
        lastModified = Value(lastModified);
  static Insertable<CollectionMembership> custom({
    Expression<String>? id,
    Expression<String>? savedItemId,
    Expression<String>? collectionId,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (savedItemId != null) 'saved_item_id': savedItemId,
      if (collectionId != null) 'collection_id': collectionId,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionMembershipsCompanion copyWith(
      {Value<String>? id,
      Value<String>? savedItemId,
      Value<String>? collectionId,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return CollectionMembershipsCompanion(
      id: id ?? this.id,
      savedItemId: savedItemId ?? this.savedItemId,
      collectionId: collectionId ?? this.collectionId,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (savedItemId.present) {
      map['saved_item_id'] = Variable<String>(savedItemId.value);
    }
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionMembershipsCompanion(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('collectionId: $collectionId, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Tags extends Table with TableInfo<Tags, Tag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Tags(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _savedItemIdMeta =
      const VerificationMeta('savedItemId');
  late final GeneratedColumn<String> savedItemId = GeneratedColumn<String>(
      'saved_item_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES saved_vocabulary_items(id)');
  static const VerificationMeta _tagTextMeta =
      const VerificationMeta('tagText');
  late final GeneratedColumn<String> tagText = GeneratedColumn<String>(
      'tag_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, savedItemId, tagText, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(Insertable<Tag> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('saved_item_id')) {
      context.handle(
          _savedItemIdMeta,
          savedItemId.isAcceptableOrUnknown(
              data['saved_item_id']!, _savedItemIdMeta));
    } else if (isInserting) {
      context.missing(_savedItemIdMeta);
    }
    if (data.containsKey('tag_text')) {
      context.handle(_tagTextMeta,
          tagText.isAcceptableOrUnknown(data['tag_text']!, _tagTextMeta));
    } else if (isInserting) {
      context.missing(_tagTextMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {savedItemId, tagText},
      ];
  @override
  Tag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tag(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      savedItemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}saved_item_id'])!,
      tagText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tag_text'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  Tags createAlias(String alias) {
    return Tags(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints =>
      const ['UNIQUE (saved_item_id, tag_text)'];
  @override
  bool get dontWriteConstraints => true;
}

class Tag extends DataClass implements Insertable<Tag> {
  final String id;
  final String savedItemId;
  final String tagText;
  final DateTime lastModified;
  const Tag(
      {required this.id,
      required this.savedItemId,
      required this.tagText,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['saved_item_id'] = Variable<String>(savedItemId);
    map['tag_text'] = Variable<String>(tagText);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      savedItemId: Value(savedItemId),
      tagText: Value(tagText),
      lastModified: Value(lastModified),
    );
  }

  factory Tag.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tag(
      id: serializer.fromJson<String>(json['id']),
      savedItemId: serializer.fromJson<String>(json['saved_item_id']),
      tagText: serializer.fromJson<String>(json['tag_text']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'saved_item_id': serializer.toJson<String>(savedItemId),
      'tag_text': serializer.toJson<String>(tagText),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  Tag copyWith(
          {String? id,
          String? savedItemId,
          String? tagText,
          DateTime? lastModified}) =>
      Tag(
        id: id ?? this.id,
        savedItemId: savedItemId ?? this.savedItemId,
        tagText: tagText ?? this.tagText,
        lastModified: lastModified ?? this.lastModified,
      );
  Tag copyWithCompanion(TagsCompanion data) {
    return Tag(
      id: data.id.present ? data.id.value : this.id,
      savedItemId:
          data.savedItemId.present ? data.savedItemId.value : this.savedItemId,
      tagText: data.tagText.present ? data.tagText.value : this.tagText,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tag(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('tagText: $tagText, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, savedItemId, tagText, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tag &&
          other.id == this.id &&
          other.savedItemId == this.savedItemId &&
          other.tagText == this.tagText &&
          other.lastModified == this.lastModified);
}

class TagsCompanion extends UpdateCompanion<Tag> {
  final Value<String> id;
  final Value<String> savedItemId;
  final Value<String> tagText;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.savedItemId = const Value.absent(),
    this.tagText = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String id,
    required String savedItemId,
    required String tagText,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        savedItemId = Value(savedItemId),
        tagText = Value(tagText),
        lastModified = Value(lastModified);
  static Insertable<Tag> custom({
    Expression<String>? id,
    Expression<String>? savedItemId,
    Expression<String>? tagText,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (savedItemId != null) 'saved_item_id': savedItemId,
      if (tagText != null) 'tag_text': tagText,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith(
      {Value<String>? id,
      Value<String>? savedItemId,
      Value<String>? tagText,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return TagsCompanion(
      id: id ?? this.id,
      savedItemId: savedItemId ?? this.savedItemId,
      tagText: tagText ?? this.tagText,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (savedItemId.present) {
      map['saved_item_id'] = Variable<String>(savedItemId.value);
    }
    if (tagText.present) {
      map['tag_text'] = Variable<String>(tagText.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('tagText: $tagText, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Notes extends Table with TableInfo<Notes, Note> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Notes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _savedItemIdMeta =
      const VerificationMeta('savedItemId');
  late final GeneratedColumn<String> savedItemId = GeneratedColumn<String>(
      'saved_item_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL UNIQUE REFERENCES saved_vocabulary_items(id)');
  static const VerificationMeta _noteTextMeta =
      const VerificationMeta('noteText');
  late final GeneratedColumn<String> noteText = GeneratedColumn<String>(
      'note_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, savedItemId, noteText, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notes';
  @override
  VerificationContext validateIntegrity(Insertable<Note> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('saved_item_id')) {
      context.handle(
          _savedItemIdMeta,
          savedItemId.isAcceptableOrUnknown(
              data['saved_item_id']!, _savedItemIdMeta));
    } else if (isInserting) {
      context.missing(_savedItemIdMeta);
    }
    if (data.containsKey('note_text')) {
      context.handle(_noteTextMeta,
          noteText.isAcceptableOrUnknown(data['note_text']!, _noteTextMeta));
    } else if (isInserting) {
      context.missing(_noteTextMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Note map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Note(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      savedItemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}saved_item_id'])!,
      noteText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note_text'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  Notes createAlias(String alias) {
    return Notes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Note extends DataClass implements Insertable<Note> {
  final String id;
  final String savedItemId;
  final String noteText;

  /// not `text`: clashes with Drift's Table.text
  final DateTime lastModified;
  const Note(
      {required this.id,
      required this.savedItemId,
      required this.noteText,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['saved_item_id'] = Variable<String>(savedItemId);
    map['note_text'] = Variable<String>(noteText);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  NotesCompanion toCompanion(bool nullToAbsent) {
    return NotesCompanion(
      id: Value(id),
      savedItemId: Value(savedItemId),
      noteText: Value(noteText),
      lastModified: Value(lastModified),
    );
  }

  factory Note.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Note(
      id: serializer.fromJson<String>(json['id']),
      savedItemId: serializer.fromJson<String>(json['saved_item_id']),
      noteText: serializer.fromJson<String>(json['note_text']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'saved_item_id': serializer.toJson<String>(savedItemId),
      'note_text': serializer.toJson<String>(noteText),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  Note copyWith(
          {String? id,
          String? savedItemId,
          String? noteText,
          DateTime? lastModified}) =>
      Note(
        id: id ?? this.id,
        savedItemId: savedItemId ?? this.savedItemId,
        noteText: noteText ?? this.noteText,
        lastModified: lastModified ?? this.lastModified,
      );
  Note copyWithCompanion(NotesCompanion data) {
    return Note(
      id: data.id.present ? data.id.value : this.id,
      savedItemId:
          data.savedItemId.present ? data.savedItemId.value : this.savedItemId,
      noteText: data.noteText.present ? data.noteText.value : this.noteText,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Note(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('noteText: $noteText, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, savedItemId, noteText, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Note &&
          other.id == this.id &&
          other.savedItemId == this.savedItemId &&
          other.noteText == this.noteText &&
          other.lastModified == this.lastModified);
}

class NotesCompanion extends UpdateCompanion<Note> {
  final Value<String> id;
  final Value<String> savedItemId;
  final Value<String> noteText;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const NotesCompanion({
    this.id = const Value.absent(),
    this.savedItemId = const Value.absent(),
    this.noteText = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotesCompanion.insert({
    required String id,
    required String savedItemId,
    required String noteText,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        savedItemId = Value(savedItemId),
        noteText = Value(noteText),
        lastModified = Value(lastModified);
  static Insertable<Note> custom({
    Expression<String>? id,
    Expression<String>? savedItemId,
    Expression<String>? noteText,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (savedItemId != null) 'saved_item_id': savedItemId,
      if (noteText != null) 'note_text': noteText,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotesCompanion copyWith(
      {Value<String>? id,
      Value<String>? savedItemId,
      Value<String>? noteText,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return NotesCompanion(
      id: id ?? this.id,
      savedItemId: savedItemId ?? this.savedItemId,
      noteText: noteText ?? this.noteText,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (savedItemId.present) {
      map['saved_item_id'] = Variable<String>(savedItemId.value);
    }
    if (noteText.present) {
      map['note_text'] = Variable<String>(noteText.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotesCompanion(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('noteText: $noteText, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Flashcards extends Table with TableInfo<Flashcards, Flashcard> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Flashcards(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _savedItemIdMeta =
      const VerificationMeta('savedItemId');
  late final GeneratedColumn<String> savedItemId = GeneratedColumn<String>(
      'saved_item_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL UNIQUE REFERENCES saved_vocabulary_items(id)');
  static const VerificationMeta _frontMeta = const VerificationMeta('front');
  late final GeneratedColumn<String> front = GeneratedColumn<String>(
      'front', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _backMeta = const VerificationMeta('back');
  late final GeneratedColumn<String> back = GeneratedColumn<String>(
      'back', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _algorithmStateJsonMeta =
      const VerificationMeta('algorithmStateJson');
  late final GeneratedColumn<String> algorithmStateJson =
      GeneratedColumn<String>('algorithm_state_json', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _nextReviewTimeMeta =
      const VerificationMeta('nextReviewTime');
  late final GeneratedColumn<DateTime> nextReviewTime =
      GeneratedColumn<DateTime>('next_review_time', aliasedName, false,
          type: DriftSqlType.dateTime,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        savedItemId,
        front,
        back,
        algorithmStateJson,
        nextReviewTime,
        lastModified
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'flashcards';
  @override
  VerificationContext validateIntegrity(Insertable<Flashcard> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('saved_item_id')) {
      context.handle(
          _savedItemIdMeta,
          savedItemId.isAcceptableOrUnknown(
              data['saved_item_id']!, _savedItemIdMeta));
    } else if (isInserting) {
      context.missing(_savedItemIdMeta);
    }
    if (data.containsKey('front')) {
      context.handle(
          _frontMeta, front.isAcceptableOrUnknown(data['front']!, _frontMeta));
    } else if (isInserting) {
      context.missing(_frontMeta);
    }
    if (data.containsKey('back')) {
      context.handle(
          _backMeta, back.isAcceptableOrUnknown(data['back']!, _backMeta));
    } else if (isInserting) {
      context.missing(_backMeta);
    }
    if (data.containsKey('algorithm_state_json')) {
      context.handle(
          _algorithmStateJsonMeta,
          algorithmStateJson.isAcceptableOrUnknown(
              data['algorithm_state_json']!, _algorithmStateJsonMeta));
    } else if (isInserting) {
      context.missing(_algorithmStateJsonMeta);
    }
    if (data.containsKey('next_review_time')) {
      context.handle(
          _nextReviewTimeMeta,
          nextReviewTime.isAcceptableOrUnknown(
              data['next_review_time']!, _nextReviewTimeMeta));
    } else if (isInserting) {
      context.missing(_nextReviewTimeMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Flashcard map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Flashcard(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      savedItemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}saved_item_id'])!,
      front: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}front'])!,
      back: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}back'])!,
      algorithmStateJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}algorithm_state_json'])!,
      nextReviewTime: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}next_review_time'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  Flashcards createAlias(String alias) {
    return Flashcards(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Flashcard extends DataClass implements Insertable<Flashcard> {
  final String id;
  final String savedItemId;
  final String front;
  final String back;

  /// Opaque SrsAlgorithm state, keyed by an `algorithm` discriminator.
  final String algorithmStateJson;
  final DateTime nextReviewTime;
  final DateTime lastModified;
  const Flashcard(
      {required this.id,
      required this.savedItemId,
      required this.front,
      required this.back,
      required this.algorithmStateJson,
      required this.nextReviewTime,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['saved_item_id'] = Variable<String>(savedItemId);
    map['front'] = Variable<String>(front);
    map['back'] = Variable<String>(back);
    map['algorithm_state_json'] = Variable<String>(algorithmStateJson);
    map['next_review_time'] = Variable<DateTime>(nextReviewTime);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  FlashcardsCompanion toCompanion(bool nullToAbsent) {
    return FlashcardsCompanion(
      id: Value(id),
      savedItemId: Value(savedItemId),
      front: Value(front),
      back: Value(back),
      algorithmStateJson: Value(algorithmStateJson),
      nextReviewTime: Value(nextReviewTime),
      lastModified: Value(lastModified),
    );
  }

  factory Flashcard.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Flashcard(
      id: serializer.fromJson<String>(json['id']),
      savedItemId: serializer.fromJson<String>(json['saved_item_id']),
      front: serializer.fromJson<String>(json['front']),
      back: serializer.fromJson<String>(json['back']),
      algorithmStateJson:
          serializer.fromJson<String>(json['algorithm_state_json']),
      nextReviewTime: serializer.fromJson<DateTime>(json['next_review_time']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'saved_item_id': serializer.toJson<String>(savedItemId),
      'front': serializer.toJson<String>(front),
      'back': serializer.toJson<String>(back),
      'algorithm_state_json': serializer.toJson<String>(algorithmStateJson),
      'next_review_time': serializer.toJson<DateTime>(nextReviewTime),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  Flashcard copyWith(
          {String? id,
          String? savedItemId,
          String? front,
          String? back,
          String? algorithmStateJson,
          DateTime? nextReviewTime,
          DateTime? lastModified}) =>
      Flashcard(
        id: id ?? this.id,
        savedItemId: savedItemId ?? this.savedItemId,
        front: front ?? this.front,
        back: back ?? this.back,
        algorithmStateJson: algorithmStateJson ?? this.algorithmStateJson,
        nextReviewTime: nextReviewTime ?? this.nextReviewTime,
        lastModified: lastModified ?? this.lastModified,
      );
  Flashcard copyWithCompanion(FlashcardsCompanion data) {
    return Flashcard(
      id: data.id.present ? data.id.value : this.id,
      savedItemId:
          data.savedItemId.present ? data.savedItemId.value : this.savedItemId,
      front: data.front.present ? data.front.value : this.front,
      back: data.back.present ? data.back.value : this.back,
      algorithmStateJson: data.algorithmStateJson.present
          ? data.algorithmStateJson.value
          : this.algorithmStateJson,
      nextReviewTime: data.nextReviewTime.present
          ? data.nextReviewTime.value
          : this.nextReviewTime,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Flashcard(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('front: $front, ')
          ..write('back: $back, ')
          ..write('algorithmStateJson: $algorithmStateJson, ')
          ..write('nextReviewTime: $nextReviewTime, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, savedItemId, front, back,
      algorithmStateJson, nextReviewTime, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Flashcard &&
          other.id == this.id &&
          other.savedItemId == this.savedItemId &&
          other.front == this.front &&
          other.back == this.back &&
          other.algorithmStateJson == this.algorithmStateJson &&
          other.nextReviewTime == this.nextReviewTime &&
          other.lastModified == this.lastModified);
}

class FlashcardsCompanion extends UpdateCompanion<Flashcard> {
  final Value<String> id;
  final Value<String> savedItemId;
  final Value<String> front;
  final Value<String> back;
  final Value<String> algorithmStateJson;
  final Value<DateTime> nextReviewTime;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const FlashcardsCompanion({
    this.id = const Value.absent(),
    this.savedItemId = const Value.absent(),
    this.front = const Value.absent(),
    this.back = const Value.absent(),
    this.algorithmStateJson = const Value.absent(),
    this.nextReviewTime = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FlashcardsCompanion.insert({
    required String id,
    required String savedItemId,
    required String front,
    required String back,
    required String algorithmStateJson,
    required DateTime nextReviewTime,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        savedItemId = Value(savedItemId),
        front = Value(front),
        back = Value(back),
        algorithmStateJson = Value(algorithmStateJson),
        nextReviewTime = Value(nextReviewTime),
        lastModified = Value(lastModified);
  static Insertable<Flashcard> custom({
    Expression<String>? id,
    Expression<String>? savedItemId,
    Expression<String>? front,
    Expression<String>? back,
    Expression<String>? algorithmStateJson,
    Expression<DateTime>? nextReviewTime,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (savedItemId != null) 'saved_item_id': savedItemId,
      if (front != null) 'front': front,
      if (back != null) 'back': back,
      if (algorithmStateJson != null)
        'algorithm_state_json': algorithmStateJson,
      if (nextReviewTime != null) 'next_review_time': nextReviewTime,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FlashcardsCompanion copyWith(
      {Value<String>? id,
      Value<String>? savedItemId,
      Value<String>? front,
      Value<String>? back,
      Value<String>? algorithmStateJson,
      Value<DateTime>? nextReviewTime,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return FlashcardsCompanion(
      id: id ?? this.id,
      savedItemId: savedItemId ?? this.savedItemId,
      front: front ?? this.front,
      back: back ?? this.back,
      algorithmStateJson: algorithmStateJson ?? this.algorithmStateJson,
      nextReviewTime: nextReviewTime ?? this.nextReviewTime,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (savedItemId.present) {
      map['saved_item_id'] = Variable<String>(savedItemId.value);
    }
    if (front.present) {
      map['front'] = Variable<String>(front.value);
    }
    if (back.present) {
      map['back'] = Variable<String>(back.value);
    }
    if (algorithmStateJson.present) {
      map['algorithm_state_json'] = Variable<String>(algorithmStateJson.value);
    }
    if (nextReviewTime.present) {
      map['next_review_time'] = Variable<DateTime>(nextReviewTime.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FlashcardsCompanion(')
          ..write('id: $id, ')
          ..write('savedItemId: $savedItemId, ')
          ..write('front: $front, ')
          ..write('back: $back, ')
          ..write('algorithmStateJson: $algorithmStateJson, ')
          ..write('nextReviewTime: $nextReviewTime, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ReviewHistory extends Table
    with TableInfo<ReviewHistory, ReviewHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ReviewHistory(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _flashcardIdMeta =
      const VerificationMeta('flashcardId');
  late final GeneratedColumn<String> flashcardId = GeneratedColumn<String>(
      'flashcard_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES flashcards(id)');
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
      'rating', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _reviewedAtMeta =
      const VerificationMeta('reviewedAt');
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
      'reviewed_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _previousNextReviewTimeMeta =
      const VerificationMeta('previousNextReviewTime');
  late final GeneratedColumn<DateTime> previousNextReviewTime =
      GeneratedColumn<DateTime>('previous_next_review_time', aliasedName, false,
          type: DriftSqlType.dateTime,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _newNextReviewTimeMeta =
      const VerificationMeta('newNextReviewTime');
  late final GeneratedColumn<DateTime> newNextReviewTime =
      GeneratedColumn<DateTime>('new_next_review_time', aliasedName, false,
          type: DriftSqlType.dateTime,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        flashcardId,
        rating,
        reviewedAt,
        previousNextReviewTime,
        newNextReviewTime,
        lastModified
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_history';
  @override
  VerificationContext validateIntegrity(Insertable<ReviewHistoryData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flashcard_id')) {
      context.handle(
          _flashcardIdMeta,
          flashcardId.isAcceptableOrUnknown(
              data['flashcard_id']!, _flashcardIdMeta));
    } else if (isInserting) {
      context.missing(_flashcardIdMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(_ratingMeta,
          rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta));
    } else if (isInserting) {
      context.missing(_ratingMeta);
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
          _reviewedAtMeta,
          reviewedAt.isAcceptableOrUnknown(
              data['reviewed_at']!, _reviewedAtMeta));
    } else if (isInserting) {
      context.missing(_reviewedAtMeta);
    }
    if (data.containsKey('previous_next_review_time')) {
      context.handle(
          _previousNextReviewTimeMeta,
          previousNextReviewTime.isAcceptableOrUnknown(
              data['previous_next_review_time']!, _previousNextReviewTimeMeta));
    } else if (isInserting) {
      context.missing(_previousNextReviewTimeMeta);
    }
    if (data.containsKey('new_next_review_time')) {
      context.handle(
          _newNextReviewTimeMeta,
          newNextReviewTime.isAcceptableOrUnknown(
              data['new_next_review_time']!, _newNextReviewTimeMeta));
    } else if (isInserting) {
      context.missing(_newNextReviewTimeMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewHistoryData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      flashcardId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}flashcard_id'])!,
      rating: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rating'])!,
      reviewedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}reviewed_at'])!,
      previousNextReviewTime: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}previous_next_review_time'])!,
      newNextReviewTime: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}new_next_review_time'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  ReviewHistory createAlias(String alias) {
    return ReviewHistory(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ReviewHistoryData extends DataClass
    implements Insertable<ReviewHistoryData> {
  final String id;
  final String flashcardId;
  final int rating;
  final DateTime reviewedAt;
  final DateTime previousNextReviewTime;
  final DateTime newNextReviewTime;
  final DateTime lastModified;
  const ReviewHistoryData(
      {required this.id,
      required this.flashcardId,
      required this.rating,
      required this.reviewedAt,
      required this.previousNextReviewTime,
      required this.newNextReviewTime,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flashcard_id'] = Variable<String>(flashcardId);
    map['rating'] = Variable<int>(rating);
    map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    map['previous_next_review_time'] =
        Variable<DateTime>(previousNextReviewTime);
    map['new_next_review_time'] = Variable<DateTime>(newNextReviewTime);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  ReviewHistoryCompanion toCompanion(bool nullToAbsent) {
    return ReviewHistoryCompanion(
      id: Value(id),
      flashcardId: Value(flashcardId),
      rating: Value(rating),
      reviewedAt: Value(reviewedAt),
      previousNextReviewTime: Value(previousNextReviewTime),
      newNextReviewTime: Value(newNextReviewTime),
      lastModified: Value(lastModified),
    );
  }

  factory ReviewHistoryData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewHistoryData(
      id: serializer.fromJson<String>(json['id']),
      flashcardId: serializer.fromJson<String>(json['flashcard_id']),
      rating: serializer.fromJson<int>(json['rating']),
      reviewedAt: serializer.fromJson<DateTime>(json['reviewed_at']),
      previousNextReviewTime:
          serializer.fromJson<DateTime>(json['previous_next_review_time']),
      newNextReviewTime:
          serializer.fromJson<DateTime>(json['new_next_review_time']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flashcard_id': serializer.toJson<String>(flashcardId),
      'rating': serializer.toJson<int>(rating),
      'reviewed_at': serializer.toJson<DateTime>(reviewedAt),
      'previous_next_review_time':
          serializer.toJson<DateTime>(previousNextReviewTime),
      'new_next_review_time': serializer.toJson<DateTime>(newNextReviewTime),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  ReviewHistoryData copyWith(
          {String? id,
          String? flashcardId,
          int? rating,
          DateTime? reviewedAt,
          DateTime? previousNextReviewTime,
          DateTime? newNextReviewTime,
          DateTime? lastModified}) =>
      ReviewHistoryData(
        id: id ?? this.id,
        flashcardId: flashcardId ?? this.flashcardId,
        rating: rating ?? this.rating,
        reviewedAt: reviewedAt ?? this.reviewedAt,
        previousNextReviewTime:
            previousNextReviewTime ?? this.previousNextReviewTime,
        newNextReviewTime: newNextReviewTime ?? this.newNextReviewTime,
        lastModified: lastModified ?? this.lastModified,
      );
  ReviewHistoryData copyWithCompanion(ReviewHistoryCompanion data) {
    return ReviewHistoryData(
      id: data.id.present ? data.id.value : this.id,
      flashcardId:
          data.flashcardId.present ? data.flashcardId.value : this.flashcardId,
      rating: data.rating.present ? data.rating.value : this.rating,
      reviewedAt:
          data.reviewedAt.present ? data.reviewedAt.value : this.reviewedAt,
      previousNextReviewTime: data.previousNextReviewTime.present
          ? data.previousNextReviewTime.value
          : this.previousNextReviewTime,
      newNextReviewTime: data.newNextReviewTime.present
          ? data.newNextReviewTime.value
          : this.newNextReviewTime,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewHistoryData(')
          ..write('id: $id, ')
          ..write('flashcardId: $flashcardId, ')
          ..write('rating: $rating, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('previousNextReviewTime: $previousNextReviewTime, ')
          ..write('newNextReviewTime: $newNextReviewTime, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, flashcardId, rating, reviewedAt,
      previousNextReviewTime, newNextReviewTime, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewHistoryData &&
          other.id == this.id &&
          other.flashcardId == this.flashcardId &&
          other.rating == this.rating &&
          other.reviewedAt == this.reviewedAt &&
          other.previousNextReviewTime == this.previousNextReviewTime &&
          other.newNextReviewTime == this.newNextReviewTime &&
          other.lastModified == this.lastModified);
}

class ReviewHistoryCompanion extends UpdateCompanion<ReviewHistoryData> {
  final Value<String> id;
  final Value<String> flashcardId;
  final Value<int> rating;
  final Value<DateTime> reviewedAt;
  final Value<DateTime> previousNextReviewTime;
  final Value<DateTime> newNextReviewTime;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const ReviewHistoryCompanion({
    this.id = const Value.absent(),
    this.flashcardId = const Value.absent(),
    this.rating = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.previousNextReviewTime = const Value.absent(),
    this.newNextReviewTime = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReviewHistoryCompanion.insert({
    required String id,
    required String flashcardId,
    required int rating,
    required DateTime reviewedAt,
    required DateTime previousNextReviewTime,
    required DateTime newNextReviewTime,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        flashcardId = Value(flashcardId),
        rating = Value(rating),
        reviewedAt = Value(reviewedAt),
        previousNextReviewTime = Value(previousNextReviewTime),
        newNextReviewTime = Value(newNextReviewTime),
        lastModified = Value(lastModified);
  static Insertable<ReviewHistoryData> custom({
    Expression<String>? id,
    Expression<String>? flashcardId,
    Expression<int>? rating,
    Expression<DateTime>? reviewedAt,
    Expression<DateTime>? previousNextReviewTime,
    Expression<DateTime>? newNextReviewTime,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flashcardId != null) 'flashcard_id': flashcardId,
      if (rating != null) 'rating': rating,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
      if (previousNextReviewTime != null)
        'previous_next_review_time': previousNextReviewTime,
      if (newNextReviewTime != null) 'new_next_review_time': newNextReviewTime,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReviewHistoryCompanion copyWith(
      {Value<String>? id,
      Value<String>? flashcardId,
      Value<int>? rating,
      Value<DateTime>? reviewedAt,
      Value<DateTime>? previousNextReviewTime,
      Value<DateTime>? newNextReviewTime,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return ReviewHistoryCompanion(
      id: id ?? this.id,
      flashcardId: flashcardId ?? this.flashcardId,
      rating: rating ?? this.rating,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      previousNextReviewTime:
          previousNextReviewTime ?? this.previousNextReviewTime,
      newNextReviewTime: newNextReviewTime ?? this.newNextReviewTime,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flashcardId.present) {
      map['flashcard_id'] = Variable<String>(flashcardId.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    if (previousNextReviewTime.present) {
      map['previous_next_review_time'] =
          Variable<DateTime>(previousNextReviewTime.value);
    }
    if (newNextReviewTime.present) {
      map['new_next_review_time'] = Variable<DateTime>(newNextReviewTime.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewHistoryCompanion(')
          ..write('id: $id, ')
          ..write('flashcardId: $flashcardId, ')
          ..write('rating: $rating, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('previousNextReviewTime: $previousNextReviewTime, ')
          ..write('newNextReviewTime: $newNextReviewTime, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ReviewSessions extends Table
    with TableInfo<ReviewSessions, ReviewSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ReviewSessions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
      'started_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _endedAtMeta =
      const VerificationMeta('endedAt');
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
      'ended_at', aliasedName, true,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      $customConstraints: '');
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
      'state', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'NOT NULL DEFAULT \'started\' CHECK (state IN (\'started\', \'ended\'))',
      defaultValue: const CustomExpression('\'started\''));
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, startedAt, endedAt, state, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_sessions';
  @override
  VerificationContext validateIntegrity(Insertable<ReviewSession> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta,
          endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    }
    if (data.containsKey('state')) {
      context.handle(
          _stateMeta, state.isAcceptableOrUnknown(data['state']!, _stateMeta));
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewSession(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}started_at'])!,
      endedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}ended_at']),
      state: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}state'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  ReviewSessions createAlias(String alias) {
    return ReviewSessions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ReviewSession extends DataClass implements Insertable<ReviewSession> {
  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;

  /// Explicit session state (Req 13.9): 'started' or 'ended'.
  final String state;
  final DateTime lastModified;
  const ReviewSession(
      {required this.id,
      required this.startedAt,
      this.endedAt,
      required this.state,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    map['state'] = Variable<String>(state);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  ReviewSessionsCompanion toCompanion(bool nullToAbsent) {
    return ReviewSessionsCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      state: Value(state),
      lastModified: Value(lastModified),
    );
  }

  factory ReviewSession.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewSession(
      id: serializer.fromJson<String>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['started_at']),
      endedAt: serializer.fromJson<DateTime?>(json['ended_at']),
      state: serializer.fromJson<String>(json['state']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'started_at': serializer.toJson<DateTime>(startedAt),
      'ended_at': serializer.toJson<DateTime?>(endedAt),
      'state': serializer.toJson<String>(state),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  ReviewSession copyWith(
          {String? id,
          DateTime? startedAt,
          Value<DateTime?> endedAt = const Value.absent(),
          String? state,
          DateTime? lastModified}) =>
      ReviewSession(
        id: id ?? this.id,
        startedAt: startedAt ?? this.startedAt,
        endedAt: endedAt.present ? endedAt.value : this.endedAt,
        state: state ?? this.state,
        lastModified: lastModified ?? this.lastModified,
      );
  ReviewSession copyWithCompanion(ReviewSessionsCompanion data) {
    return ReviewSession(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      state: data.state.present ? data.state.value : this.state,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewSession(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('state: $state, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startedAt, endedAt, state, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewSession &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.state == this.state &&
          other.lastModified == this.lastModified);
}

class ReviewSessionsCompanion extends UpdateCompanion<ReviewSession> {
  final Value<String> id;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<String> state;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const ReviewSessionsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.state = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReviewSessionsCompanion.insert({
    required String id,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.state = const Value.absent(),
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        startedAt = Value(startedAt),
        lastModified = Value(lastModified);
  static Insertable<ReviewSession> custom({
    Expression<String>? id,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<String>? state,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (state != null) 'state': state,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReviewSessionsCompanion copyWith(
      {Value<String>? id,
      Value<DateTime>? startedAt,
      Value<DateTime?>? endedAt,
      Value<String>? state,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return ReviewSessionsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      state: state ?? this.state,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewSessionsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('state: $state, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LookupHistoryEntries extends Table
    with TableInfo<LookupHistoryEntries, LookupHistoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LookupHistoryEntries(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _wordSenseStableIdMeta =
      const VerificationMeta('wordSenseStableId');
  late final GeneratedColumn<String> wordSenseStableId =
      GeneratedColumn<String>('word_sense_stable_id', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _queryTextMeta =
      const VerificationMeta('queryText');
  late final GeneratedColumn<String> queryText = GeneratedColumn<String>(
      'query_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lookupContextJsonMeta =
      const VerificationMeta('lookupContextJson');
  late final GeneratedColumn<String> lookupContextJson =
      GeneratedColumn<String>('lookup_context_json', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _lookedUpAtMeta =
      const VerificationMeta('lookedUpAt');
  late final GeneratedColumn<DateTime> lookedUpAt = GeneratedColumn<DateTime>(
      'looked_up_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        wordSenseStableId,
        queryText,
        lookupContextJson,
        lookedUpAt,
        lastModified
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lookup_history_entries';
  @override
  VerificationContext validateIntegrity(Insertable<LookupHistoryEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('word_sense_stable_id')) {
      context.handle(
          _wordSenseStableIdMeta,
          wordSenseStableId.isAcceptableOrUnknown(
              data['word_sense_stable_id']!, _wordSenseStableIdMeta));
    } else if (isInserting) {
      context.missing(_wordSenseStableIdMeta);
    }
    if (data.containsKey('query_text')) {
      context.handle(_queryTextMeta,
          queryText.isAcceptableOrUnknown(data['query_text']!, _queryTextMeta));
    } else if (isInserting) {
      context.missing(_queryTextMeta);
    }
    if (data.containsKey('lookup_context_json')) {
      context.handle(
          _lookupContextJsonMeta,
          lookupContextJson.isAcceptableOrUnknown(
              data['lookup_context_json']!, _lookupContextJsonMeta));
    } else if (isInserting) {
      context.missing(_lookupContextJsonMeta);
    }
    if (data.containsKey('looked_up_at')) {
      context.handle(
          _lookedUpAtMeta,
          lookedUpAt.isAcceptableOrUnknown(
              data['looked_up_at']!, _lookedUpAtMeta));
    } else if (isInserting) {
      context.missing(_lookedUpAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LookupHistoryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LookupHistoryEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      wordSenseStableId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}word_sense_stable_id'])!,
      queryText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}query_text'])!,
      lookupContextJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}lookup_context_json'])!,
      lookedUpAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}looked_up_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  LookupHistoryEntries createAlias(String alias) {
    return LookupHistoryEntries(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LookupHistoryEntry extends DataClass
    implements Insertable<LookupHistoryEntry> {
  final String id;
  final String wordSenseStableId;

  /// no cross-database FK (Req 3.7)
  final String queryText;
  final String lookupContextJson;
  final DateTime lookedUpAt;
  final DateTime lastModified;
  const LookupHistoryEntry(
      {required this.id,
      required this.wordSenseStableId,
      required this.queryText,
      required this.lookupContextJson,
      required this.lookedUpAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['word_sense_stable_id'] = Variable<String>(wordSenseStableId);
    map['query_text'] = Variable<String>(queryText);
    map['lookup_context_json'] = Variable<String>(lookupContextJson);
    map['looked_up_at'] = Variable<DateTime>(lookedUpAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  LookupHistoryEntriesCompanion toCompanion(bool nullToAbsent) {
    return LookupHistoryEntriesCompanion(
      id: Value(id),
      wordSenseStableId: Value(wordSenseStableId),
      queryText: Value(queryText),
      lookupContextJson: Value(lookupContextJson),
      lookedUpAt: Value(lookedUpAt),
      lastModified: Value(lastModified),
    );
  }

  factory LookupHistoryEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LookupHistoryEntry(
      id: serializer.fromJson<String>(json['id']),
      wordSenseStableId:
          serializer.fromJson<String>(json['word_sense_stable_id']),
      queryText: serializer.fromJson<String>(json['query_text']),
      lookupContextJson:
          serializer.fromJson<String>(json['lookup_context_json']),
      lookedUpAt: serializer.fromJson<DateTime>(json['looked_up_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'word_sense_stable_id': serializer.toJson<String>(wordSenseStableId),
      'query_text': serializer.toJson<String>(queryText),
      'lookup_context_json': serializer.toJson<String>(lookupContextJson),
      'looked_up_at': serializer.toJson<DateTime>(lookedUpAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  LookupHistoryEntry copyWith(
          {String? id,
          String? wordSenseStableId,
          String? queryText,
          String? lookupContextJson,
          DateTime? lookedUpAt,
          DateTime? lastModified}) =>
      LookupHistoryEntry(
        id: id ?? this.id,
        wordSenseStableId: wordSenseStableId ?? this.wordSenseStableId,
        queryText: queryText ?? this.queryText,
        lookupContextJson: lookupContextJson ?? this.lookupContextJson,
        lookedUpAt: lookedUpAt ?? this.lookedUpAt,
        lastModified: lastModified ?? this.lastModified,
      );
  LookupHistoryEntry copyWithCompanion(LookupHistoryEntriesCompanion data) {
    return LookupHistoryEntry(
      id: data.id.present ? data.id.value : this.id,
      wordSenseStableId: data.wordSenseStableId.present
          ? data.wordSenseStableId.value
          : this.wordSenseStableId,
      queryText: data.queryText.present ? data.queryText.value : this.queryText,
      lookupContextJson: data.lookupContextJson.present
          ? data.lookupContextJson.value
          : this.lookupContextJson,
      lookedUpAt:
          data.lookedUpAt.present ? data.lookedUpAt.value : this.lookedUpAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LookupHistoryEntry(')
          ..write('id: $id, ')
          ..write('wordSenseStableId: $wordSenseStableId, ')
          ..write('queryText: $queryText, ')
          ..write('lookupContextJson: $lookupContextJson, ')
          ..write('lookedUpAt: $lookedUpAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, wordSenseStableId, queryText,
      lookupContextJson, lookedUpAt, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LookupHistoryEntry &&
          other.id == this.id &&
          other.wordSenseStableId == this.wordSenseStableId &&
          other.queryText == this.queryText &&
          other.lookupContextJson == this.lookupContextJson &&
          other.lookedUpAt == this.lookedUpAt &&
          other.lastModified == this.lastModified);
}

class LookupHistoryEntriesCompanion
    extends UpdateCompanion<LookupHistoryEntry> {
  final Value<String> id;
  final Value<String> wordSenseStableId;
  final Value<String> queryText;
  final Value<String> lookupContextJson;
  final Value<DateTime> lookedUpAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const LookupHistoryEntriesCompanion({
    this.id = const Value.absent(),
    this.wordSenseStableId = const Value.absent(),
    this.queryText = const Value.absent(),
    this.lookupContextJson = const Value.absent(),
    this.lookedUpAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LookupHistoryEntriesCompanion.insert({
    required String id,
    required String wordSenseStableId,
    required String queryText,
    required String lookupContextJson,
    required DateTime lookedUpAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        wordSenseStableId = Value(wordSenseStableId),
        queryText = Value(queryText),
        lookupContextJson = Value(lookupContextJson),
        lookedUpAt = Value(lookedUpAt),
        lastModified = Value(lastModified);
  static Insertable<LookupHistoryEntry> custom({
    Expression<String>? id,
    Expression<String>? wordSenseStableId,
    Expression<String>? queryText,
    Expression<String>? lookupContextJson,
    Expression<DateTime>? lookedUpAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordSenseStableId != null) 'word_sense_stable_id': wordSenseStableId,
      if (queryText != null) 'query_text': queryText,
      if (lookupContextJson != null) 'lookup_context_json': lookupContextJson,
      if (lookedUpAt != null) 'looked_up_at': lookedUpAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LookupHistoryEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? wordSenseStableId,
      Value<String>? queryText,
      Value<String>? lookupContextJson,
      Value<DateTime>? lookedUpAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return LookupHistoryEntriesCompanion(
      id: id ?? this.id,
      wordSenseStableId: wordSenseStableId ?? this.wordSenseStableId,
      queryText: queryText ?? this.queryText,
      lookupContextJson: lookupContextJson ?? this.lookupContextJson,
      lookedUpAt: lookedUpAt ?? this.lookedUpAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (wordSenseStableId.present) {
      map['word_sense_stable_id'] = Variable<String>(wordSenseStableId.value);
    }
    if (queryText.present) {
      map['query_text'] = Variable<String>(queryText.value);
    }
    if (lookupContextJson.present) {
      map['lookup_context_json'] = Variable<String>(lookupContextJson.value);
    }
    if (lookedUpAt.present) {
      map['looked_up_at'] = Variable<DateTime>(lookedUpAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LookupHistoryEntriesCompanion(')
          ..write('id: $id, ')
          ..write('wordSenseStableId: $wordSenseStableId, ')
          ..write('queryText: $queryText, ')
          ..write('lookupContextJson: $lookupContextJson, ')
          ..write('lookedUpAt: $lookedUpAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ConsentGrants extends Table with TableInfo<ConsentGrants, ConsentGrant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ConsentGrants(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _providerNameMeta =
      const VerificationMeta('providerName');
  late final GeneratedColumn<String> providerName = GeneratedColumn<String>(
      'provider_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL UNIQUE');
  static const VerificationMeta _grantedMeta =
      const VerificationMeta('granted');
  late final GeneratedColumn<bool> granted = GeneratedColumn<bool>(
      'granted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _recordedAtMeta =
      const VerificationMeta('recordedAt');
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
      'recorded_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, providerName, granted, recordedAt, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consent_grants';
  @override
  VerificationContext validateIntegrity(Insertable<ConsentGrant> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('provider_name')) {
      context.handle(
          _providerNameMeta,
          providerName.isAcceptableOrUnknown(
              data['provider_name']!, _providerNameMeta));
    } else if (isInserting) {
      context.missing(_providerNameMeta);
    }
    if (data.containsKey('granted')) {
      context.handle(_grantedMeta,
          granted.isAcceptableOrUnknown(data['granted']!, _grantedMeta));
    } else if (isInserting) {
      context.missing(_grantedMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
          _recordedAtMeta,
          recordedAt.isAcceptableOrUnknown(
              data['recorded_at']!, _recordedAtMeta));
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConsentGrant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConsentGrant(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      providerName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}provider_name'])!,
      granted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}granted'])!,
      recordedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}recorded_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  ConsentGrants createAlias(String alias) {
    return ConsentGrants(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ConsentGrant extends DataClass implements Insertable<ConsentGrant> {
  final String id;
  final String providerName;
  final bool granted;
  final DateTime recordedAt;
  final DateTime lastModified;
  const ConsentGrant(
      {required this.id,
      required this.providerName,
      required this.granted,
      required this.recordedAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['provider_name'] = Variable<String>(providerName);
    map['granted'] = Variable<bool>(granted);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  ConsentGrantsCompanion toCompanion(bool nullToAbsent) {
    return ConsentGrantsCompanion(
      id: Value(id),
      providerName: Value(providerName),
      granted: Value(granted),
      recordedAt: Value(recordedAt),
      lastModified: Value(lastModified),
    );
  }

  factory ConsentGrant.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConsentGrant(
      id: serializer.fromJson<String>(json['id']),
      providerName: serializer.fromJson<String>(json['provider_name']),
      granted: serializer.fromJson<bool>(json['granted']),
      recordedAt: serializer.fromJson<DateTime>(json['recorded_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'provider_name': serializer.toJson<String>(providerName),
      'granted': serializer.toJson<bool>(granted),
      'recorded_at': serializer.toJson<DateTime>(recordedAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  ConsentGrant copyWith(
          {String? id,
          String? providerName,
          bool? granted,
          DateTime? recordedAt,
          DateTime? lastModified}) =>
      ConsentGrant(
        id: id ?? this.id,
        providerName: providerName ?? this.providerName,
        granted: granted ?? this.granted,
        recordedAt: recordedAt ?? this.recordedAt,
        lastModified: lastModified ?? this.lastModified,
      );
  ConsentGrant copyWithCompanion(ConsentGrantsCompanion data) {
    return ConsentGrant(
      id: data.id.present ? data.id.value : this.id,
      providerName: data.providerName.present
          ? data.providerName.value
          : this.providerName,
      granted: data.granted.present ? data.granted.value : this.granted,
      recordedAt:
          data.recordedAt.present ? data.recordedAt.value : this.recordedAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConsentGrant(')
          ..write('id: $id, ')
          ..write('providerName: $providerName, ')
          ..write('granted: $granted, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, providerName, granted, recordedAt, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConsentGrant &&
          other.id == this.id &&
          other.providerName == this.providerName &&
          other.granted == this.granted &&
          other.recordedAt == this.recordedAt &&
          other.lastModified == this.lastModified);
}

class ConsentGrantsCompanion extends UpdateCompanion<ConsentGrant> {
  final Value<String> id;
  final Value<String> providerName;
  final Value<bool> granted;
  final Value<DateTime> recordedAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const ConsentGrantsCompanion({
    this.id = const Value.absent(),
    this.providerName = const Value.absent(),
    this.granted = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConsentGrantsCompanion.insert({
    required String id,
    required String providerName,
    required bool granted,
    required DateTime recordedAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        providerName = Value(providerName),
        granted = Value(granted),
        recordedAt = Value(recordedAt),
        lastModified = Value(lastModified);
  static Insertable<ConsentGrant> custom({
    Expression<String>? id,
    Expression<String>? providerName,
    Expression<bool>? granted,
    Expression<DateTime>? recordedAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (providerName != null) 'provider_name': providerName,
      if (granted != null) 'granted': granted,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConsentGrantsCompanion copyWith(
      {Value<String>? id,
      Value<String>? providerName,
      Value<bool>? granted,
      Value<DateTime>? recordedAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return ConsentGrantsCompanion(
      id: id ?? this.id,
      providerName: providerName ?? this.providerName,
      granted: granted ?? this.granted,
      recordedAt: recordedAt ?? this.recordedAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (providerName.present) {
      map['provider_name'] = Variable<String>(providerName.value);
    }
    if (granted.present) {
      map['granted'] = Variable<bool>(granted.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsentGrantsCompanion(')
          ..write('id: $id, ')
          ..write('providerName: $providerName, ')
          ..write('granted: $granted, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UserPreferences extends Table
    with TableInfo<UserPreferences, UserPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UserPreferences(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL UNIQUE');
  static const VerificationMeta _valueJsonMeta =
      const VerificationMeta('valueJson');
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
      'value_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [id, key, valueJson, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_preferences';
  @override
  VerificationContext validateIntegrity(Insertable<UserPreference> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value_json')) {
      context.handle(_valueJsonMeta,
          valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta));
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserPreference(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      valueJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value_json'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  UserPreferences createAlias(String alias) {
    return UserPreferences(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UserPreference extends DataClass implements Insertable<UserPreference> {
  final String id;
  final String key;
  final String valueJson;
  final DateTime lastModified;
  const UserPreference(
      {required this.id,
      required this.key,
      required this.valueJson,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['key'] = Variable<String>(key);
    map['value_json'] = Variable<String>(valueJson);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  UserPreferencesCompanion toCompanion(bool nullToAbsent) {
    return UserPreferencesCompanion(
      id: Value(id),
      key: Value(key),
      valueJson: Value(valueJson),
      lastModified: Value(lastModified),
    );
  }

  factory UserPreference.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserPreference(
      id: serializer.fromJson<String>(json['id']),
      key: serializer.fromJson<String>(json['key']),
      valueJson: serializer.fromJson<String>(json['value_json']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'key': serializer.toJson<String>(key),
      'value_json': serializer.toJson<String>(valueJson),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  UserPreference copyWith(
          {String? id,
          String? key,
          String? valueJson,
          DateTime? lastModified}) =>
      UserPreference(
        id: id ?? this.id,
        key: key ?? this.key,
        valueJson: valueJson ?? this.valueJson,
        lastModified: lastModified ?? this.lastModified,
      );
  UserPreference copyWithCompanion(UserPreferencesCompanion data) {
    return UserPreference(
      id: data.id.present ? data.id.value : this.id,
      key: data.key.present ? data.key.value : this.key,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserPreference(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, key, valueJson, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserPreference &&
          other.id == this.id &&
          other.key == this.key &&
          other.valueJson == this.valueJson &&
          other.lastModified == this.lastModified);
}

class UserPreferencesCompanion extends UpdateCompanion<UserPreference> {
  final Value<String> id;
  final Value<String> key;
  final Value<String> valueJson;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const UserPreferencesCompanion({
    this.id = const Value.absent(),
    this.key = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserPreferencesCompanion.insert({
    required String id,
    required String key,
    required String valueJson,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        key = Value(key),
        valueJson = Value(valueJson),
        lastModified = Value(lastModified);
  static Insertable<UserPreference> custom({
    Expression<String>? id,
    Expression<String>? key,
    Expression<String>? valueJson,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (key != null) 'key': key,
      if (valueJson != null) 'value_json': valueJson,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserPreferencesCompanion copyWith(
      {Value<String>? id,
      Value<String>? key,
      Value<String>? valueJson,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return UserPreferencesCompanion(
      id: id ?? this.id,
      key: key ?? this.key,
      valueJson: valueJson ?? this.valueJson,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserPreferencesCompanion(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UserEntry extends Table with TableInfo<UserEntry, UserEntryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UserEntry(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _lemmaMeta = const VerificationMeta('lemma');
  late final GeneratedColumn<String> lemma = GeneratedColumn<String>(
      'lemma', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _foldedLemmaMeta =
      const VerificationMeta('foldedLemma');
  late final GeneratedColumn<String> foldedLemma = GeneratedColumn<String>(
      'folded_lemma', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _languageCodeMeta =
      const VerificationMeta('languageCode');
  late final GeneratedColumn<String> languageCode = GeneratedColumn<String>(
      'language_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _partOfSpeechMeta =
      const VerificationMeta('partOfSpeech');
  late final GeneratedColumn<String> partOfSpeech = GeneratedColumn<String>(
      'part_of_speech', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        lemma,
        foldedLemma,
        languageCode,
        partOfSpeech,
        createdAt,
        lastModified
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_entry';
  @override
  VerificationContext validateIntegrity(Insertable<UserEntryData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lemma')) {
      context.handle(
          _lemmaMeta, lemma.isAcceptableOrUnknown(data['lemma']!, _lemmaMeta));
    } else if (isInserting) {
      context.missing(_lemmaMeta);
    }
    if (data.containsKey('folded_lemma')) {
      context.handle(
          _foldedLemmaMeta,
          foldedLemma.isAcceptableOrUnknown(
              data['folded_lemma']!, _foldedLemmaMeta));
    } else if (isInserting) {
      context.missing(_foldedLemmaMeta);
    }
    if (data.containsKey('language_code')) {
      context.handle(
          _languageCodeMeta,
          languageCode.isAcceptableOrUnknown(
              data['language_code']!, _languageCodeMeta));
    } else if (isInserting) {
      context.missing(_languageCodeMeta);
    }
    if (data.containsKey('part_of_speech')) {
      context.handle(
          _partOfSpeechMeta,
          partOfSpeech.isAcceptableOrUnknown(
              data['part_of_speech']!, _partOfSpeechMeta));
    } else if (isInserting) {
      context.missing(_partOfSpeechMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserEntryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserEntryData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      lemma: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lemma'])!,
      foldedLemma: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}folded_lemma'])!,
      languageCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language_code'])!,
      partOfSpeech: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}part_of_speech'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  UserEntry createAlias(String alias) {
    return UserEntry(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UserEntryData extends DataClass implements Insertable<UserEntryData> {
  final String id;
  final String lemma;
  final String foldedLemma;
  final String languageCode;
  final String partOfSpeech;
  final DateTime createdAt;
  final DateTime lastModified;
  const UserEntryData(
      {required this.id,
      required this.lemma,
      required this.foldedLemma,
      required this.languageCode,
      required this.partOfSpeech,
      required this.createdAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lemma'] = Variable<String>(lemma);
    map['folded_lemma'] = Variable<String>(foldedLemma);
    map['language_code'] = Variable<String>(languageCode);
    map['part_of_speech'] = Variable<String>(partOfSpeech);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  UserEntryCompanion toCompanion(bool nullToAbsent) {
    return UserEntryCompanion(
      id: Value(id),
      lemma: Value(lemma),
      foldedLemma: Value(foldedLemma),
      languageCode: Value(languageCode),
      partOfSpeech: Value(partOfSpeech),
      createdAt: Value(createdAt),
      lastModified: Value(lastModified),
    );
  }

  factory UserEntryData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserEntryData(
      id: serializer.fromJson<String>(json['id']),
      lemma: serializer.fromJson<String>(json['lemma']),
      foldedLemma: serializer.fromJson<String>(json['folded_lemma']),
      languageCode: serializer.fromJson<String>(json['language_code']),
      partOfSpeech: serializer.fromJson<String>(json['part_of_speech']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lemma': serializer.toJson<String>(lemma),
      'folded_lemma': serializer.toJson<String>(foldedLemma),
      'language_code': serializer.toJson<String>(languageCode),
      'part_of_speech': serializer.toJson<String>(partOfSpeech),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  UserEntryData copyWith(
          {String? id,
          String? lemma,
          String? foldedLemma,
          String? languageCode,
          String? partOfSpeech,
          DateTime? createdAt,
          DateTime? lastModified}) =>
      UserEntryData(
        id: id ?? this.id,
        lemma: lemma ?? this.lemma,
        foldedLemma: foldedLemma ?? this.foldedLemma,
        languageCode: languageCode ?? this.languageCode,
        partOfSpeech: partOfSpeech ?? this.partOfSpeech,
        createdAt: createdAt ?? this.createdAt,
        lastModified: lastModified ?? this.lastModified,
      );
  UserEntryData copyWithCompanion(UserEntryCompanion data) {
    return UserEntryData(
      id: data.id.present ? data.id.value : this.id,
      lemma: data.lemma.present ? data.lemma.value : this.lemma,
      foldedLemma:
          data.foldedLemma.present ? data.foldedLemma.value : this.foldedLemma,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      partOfSpeech: data.partOfSpeech.present
          ? data.partOfSpeech.value
          : this.partOfSpeech,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserEntryData(')
          ..write('id: $id, ')
          ..write('lemma: $lemma, ')
          ..write('foldedLemma: $foldedLemma, ')
          ..write('languageCode: $languageCode, ')
          ..write('partOfSpeech: $partOfSpeech, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, lemma, foldedLemma, languageCode,
      partOfSpeech, createdAt, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserEntryData &&
          other.id == this.id &&
          other.lemma == this.lemma &&
          other.foldedLemma == this.foldedLemma &&
          other.languageCode == this.languageCode &&
          other.partOfSpeech == this.partOfSpeech &&
          other.createdAt == this.createdAt &&
          other.lastModified == this.lastModified);
}

class UserEntryCompanion extends UpdateCompanion<UserEntryData> {
  final Value<String> id;
  final Value<String> lemma;
  final Value<String> foldedLemma;
  final Value<String> languageCode;
  final Value<String> partOfSpeech;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const UserEntryCompanion({
    this.id = const Value.absent(),
    this.lemma = const Value.absent(),
    this.foldedLemma = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.partOfSpeech = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserEntryCompanion.insert({
    required String id,
    required String lemma,
    required String foldedLemma,
    required String languageCode,
    required String partOfSpeech,
    required DateTime createdAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        lemma = Value(lemma),
        foldedLemma = Value(foldedLemma),
        languageCode = Value(languageCode),
        partOfSpeech = Value(partOfSpeech),
        createdAt = Value(createdAt),
        lastModified = Value(lastModified);
  static Insertable<UserEntryData> custom({
    Expression<String>? id,
    Expression<String>? lemma,
    Expression<String>? foldedLemma,
    Expression<String>? languageCode,
    Expression<String>? partOfSpeech,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lemma != null) 'lemma': lemma,
      if (foldedLemma != null) 'folded_lemma': foldedLemma,
      if (languageCode != null) 'language_code': languageCode,
      if (partOfSpeech != null) 'part_of_speech': partOfSpeech,
      if (createdAt != null) 'created_at': createdAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserEntryCompanion copyWith(
      {Value<String>? id,
      Value<String>? lemma,
      Value<String>? foldedLemma,
      Value<String>? languageCode,
      Value<String>? partOfSpeech,
      Value<DateTime>? createdAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return UserEntryCompanion(
      id: id ?? this.id,
      lemma: lemma ?? this.lemma,
      foldedLemma: foldedLemma ?? this.foldedLemma,
      languageCode: languageCode ?? this.languageCode,
      partOfSpeech: partOfSpeech ?? this.partOfSpeech,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lemma.present) {
      map['lemma'] = Variable<String>(lemma.value);
    }
    if (foldedLemma.present) {
      map['folded_lemma'] = Variable<String>(foldedLemma.value);
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (partOfSpeech.present) {
      map['part_of_speech'] = Variable<String>(partOfSpeech.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserEntryCompanion(')
          ..write('id: $id, ')
          ..write('lemma: $lemma, ')
          ..write('foldedLemma: $foldedLemma, ')
          ..write('languageCode: $languageCode, ')
          ..write('partOfSpeech: $partOfSpeech, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UserSense extends Table with TableInfo<UserSense, UserSenseData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UserSense(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _lexemeIdMeta =
      const VerificationMeta('lexemeId');
  late final GeneratedColumn<String> lexemeId = GeneratedColumn<String>(
      'lexeme_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _hostHeadwordSnapshotMeta =
      const VerificationMeta('hostHeadwordSnapshot');
  late final GeneratedColumn<String> hostHeadwordSnapshot =
      GeneratedColumn<String>('host_headword_snapshot', aliasedName, true,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          $customConstraints: '');
  static const VerificationMeta _hostLanguageCodeMeta =
      const VerificationMeta('hostLanguageCode');
  late final GeneratedColumn<String> hostLanguageCode = GeneratedColumn<String>(
      'host_language_code', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: '');
  static const VerificationMeta _definitionTextMeta =
      const VerificationMeta('definitionText');
  late final GeneratedColumn<String> definitionText = GeneratedColumn<String>(
      'definition_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _definitionLanguageCodeMeta =
      const VerificationMeta('definitionLanguageCode');
  late final GeneratedColumn<String> definitionLanguageCode =
      GeneratedColumn<String>('definition_language_code', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _senseOrderMeta =
      const VerificationMeta('senseOrder');
  late final GeneratedColumn<int> senseOrder = GeneratedColumn<int>(
      'sense_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        lexemeId,
        hostHeadwordSnapshot,
        hostLanguageCode,
        definitionText,
        definitionLanguageCode,
        senseOrder,
        createdAt,
        lastModified
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_sense';
  @override
  VerificationContext validateIntegrity(Insertable<UserSenseData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lexeme_id')) {
      context.handle(_lexemeIdMeta,
          lexemeId.isAcceptableOrUnknown(data['lexeme_id']!, _lexemeIdMeta));
    } else if (isInserting) {
      context.missing(_lexemeIdMeta);
    }
    if (data.containsKey('host_headword_snapshot')) {
      context.handle(
          _hostHeadwordSnapshotMeta,
          hostHeadwordSnapshot.isAcceptableOrUnknown(
              data['host_headword_snapshot']!, _hostHeadwordSnapshotMeta));
    }
    if (data.containsKey('host_language_code')) {
      context.handle(
          _hostLanguageCodeMeta,
          hostLanguageCode.isAcceptableOrUnknown(
              data['host_language_code']!, _hostLanguageCodeMeta));
    }
    if (data.containsKey('definition_text')) {
      context.handle(
          _definitionTextMeta,
          definitionText.isAcceptableOrUnknown(
              data['definition_text']!, _definitionTextMeta));
    } else if (isInserting) {
      context.missing(_definitionTextMeta);
    }
    if (data.containsKey('definition_language_code')) {
      context.handle(
          _definitionLanguageCodeMeta,
          definitionLanguageCode.isAcceptableOrUnknown(
              data['definition_language_code']!, _definitionLanguageCodeMeta));
    } else if (isInserting) {
      context.missing(_definitionLanguageCodeMeta);
    }
    if (data.containsKey('sense_order')) {
      context.handle(
          _senseOrderMeta,
          senseOrder.isAcceptableOrUnknown(
              data['sense_order']!, _senseOrderMeta));
    } else if (isInserting) {
      context.missing(_senseOrderMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserSenseData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserSenseData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      lexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_id'])!,
      hostHeadwordSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}host_headword_snapshot']),
      hostLanguageCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}host_language_code']),
      definitionText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}definition_text'])!,
      definitionLanguageCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}definition_language_code'])!,
      senseOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sense_order'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  UserSense createAlias(String alias) {
    return UserSense(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UserSenseData extends DataClass implements Insertable<UserSenseData> {
  final String id;
  final String lexemeId;

  /// Set when lexeme_id is a dataset Lexeme (D9).
  final String? hostHeadwordSnapshot;
  final String? hostLanguageCode;
  final String definitionText;
  final String definitionLanguageCode;
  final int senseOrder;
  final DateTime createdAt;
  final DateTime lastModified;
  const UserSenseData(
      {required this.id,
      required this.lexemeId,
      this.hostHeadwordSnapshot,
      this.hostLanguageCode,
      required this.definitionText,
      required this.definitionLanguageCode,
      required this.senseOrder,
      required this.createdAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lexeme_id'] = Variable<String>(lexemeId);
    if (!nullToAbsent || hostHeadwordSnapshot != null) {
      map['host_headword_snapshot'] = Variable<String>(hostHeadwordSnapshot);
    }
    if (!nullToAbsent || hostLanguageCode != null) {
      map['host_language_code'] = Variable<String>(hostLanguageCode);
    }
    map['definition_text'] = Variable<String>(definitionText);
    map['definition_language_code'] = Variable<String>(definitionLanguageCode);
    map['sense_order'] = Variable<int>(senseOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  UserSenseCompanion toCompanion(bool nullToAbsent) {
    return UserSenseCompanion(
      id: Value(id),
      lexemeId: Value(lexemeId),
      hostHeadwordSnapshot: hostHeadwordSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(hostHeadwordSnapshot),
      hostLanguageCode: hostLanguageCode == null && nullToAbsent
          ? const Value.absent()
          : Value(hostLanguageCode),
      definitionText: Value(definitionText),
      definitionLanguageCode: Value(definitionLanguageCode),
      senseOrder: Value(senseOrder),
      createdAt: Value(createdAt),
      lastModified: Value(lastModified),
    );
  }

  factory UserSenseData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserSenseData(
      id: serializer.fromJson<String>(json['id']),
      lexemeId: serializer.fromJson<String>(json['lexeme_id']),
      hostHeadwordSnapshot:
          serializer.fromJson<String?>(json['host_headword_snapshot']),
      hostLanguageCode:
          serializer.fromJson<String?>(json['host_language_code']),
      definitionText: serializer.fromJson<String>(json['definition_text']),
      definitionLanguageCode:
          serializer.fromJson<String>(json['definition_language_code']),
      senseOrder: serializer.fromJson<int>(json['sense_order']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lexeme_id': serializer.toJson<String>(lexemeId),
      'host_headword_snapshot':
          serializer.toJson<String?>(hostHeadwordSnapshot),
      'host_language_code': serializer.toJson<String?>(hostLanguageCode),
      'definition_text': serializer.toJson<String>(definitionText),
      'definition_language_code':
          serializer.toJson<String>(definitionLanguageCode),
      'sense_order': serializer.toJson<int>(senseOrder),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  UserSenseData copyWith(
          {String? id,
          String? lexemeId,
          Value<String?> hostHeadwordSnapshot = const Value.absent(),
          Value<String?> hostLanguageCode = const Value.absent(),
          String? definitionText,
          String? definitionLanguageCode,
          int? senseOrder,
          DateTime? createdAt,
          DateTime? lastModified}) =>
      UserSenseData(
        id: id ?? this.id,
        lexemeId: lexemeId ?? this.lexemeId,
        hostHeadwordSnapshot: hostHeadwordSnapshot.present
            ? hostHeadwordSnapshot.value
            : this.hostHeadwordSnapshot,
        hostLanguageCode: hostLanguageCode.present
            ? hostLanguageCode.value
            : this.hostLanguageCode,
        definitionText: definitionText ?? this.definitionText,
        definitionLanguageCode:
            definitionLanguageCode ?? this.definitionLanguageCode,
        senseOrder: senseOrder ?? this.senseOrder,
        createdAt: createdAt ?? this.createdAt,
        lastModified: lastModified ?? this.lastModified,
      );
  UserSenseData copyWithCompanion(UserSenseCompanion data) {
    return UserSenseData(
      id: data.id.present ? data.id.value : this.id,
      lexemeId: data.lexemeId.present ? data.lexemeId.value : this.lexemeId,
      hostHeadwordSnapshot: data.hostHeadwordSnapshot.present
          ? data.hostHeadwordSnapshot.value
          : this.hostHeadwordSnapshot,
      hostLanguageCode: data.hostLanguageCode.present
          ? data.hostLanguageCode.value
          : this.hostLanguageCode,
      definitionText: data.definitionText.present
          ? data.definitionText.value
          : this.definitionText,
      definitionLanguageCode: data.definitionLanguageCode.present
          ? data.definitionLanguageCode.value
          : this.definitionLanguageCode,
      senseOrder:
          data.senseOrder.present ? data.senseOrder.value : this.senseOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserSenseData(')
          ..write('id: $id, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('hostHeadwordSnapshot: $hostHeadwordSnapshot, ')
          ..write('hostLanguageCode: $hostLanguageCode, ')
          ..write('definitionText: $definitionText, ')
          ..write('definitionLanguageCode: $definitionLanguageCode, ')
          ..write('senseOrder: $senseOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      lexemeId,
      hostHeadwordSnapshot,
      hostLanguageCode,
      definitionText,
      definitionLanguageCode,
      senseOrder,
      createdAt,
      lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserSenseData &&
          other.id == this.id &&
          other.lexemeId == this.lexemeId &&
          other.hostHeadwordSnapshot == this.hostHeadwordSnapshot &&
          other.hostLanguageCode == this.hostLanguageCode &&
          other.definitionText == this.definitionText &&
          other.definitionLanguageCode == this.definitionLanguageCode &&
          other.senseOrder == this.senseOrder &&
          other.createdAt == this.createdAt &&
          other.lastModified == this.lastModified);
}

class UserSenseCompanion extends UpdateCompanion<UserSenseData> {
  final Value<String> id;
  final Value<String> lexemeId;
  final Value<String?> hostHeadwordSnapshot;
  final Value<String?> hostLanguageCode;
  final Value<String> definitionText;
  final Value<String> definitionLanguageCode;
  final Value<int> senseOrder;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const UserSenseCompanion({
    this.id = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.hostHeadwordSnapshot = const Value.absent(),
    this.hostLanguageCode = const Value.absent(),
    this.definitionText = const Value.absent(),
    this.definitionLanguageCode = const Value.absent(),
    this.senseOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserSenseCompanion.insert({
    required String id,
    required String lexemeId,
    this.hostHeadwordSnapshot = const Value.absent(),
    this.hostLanguageCode = const Value.absent(),
    required String definitionText,
    required String definitionLanguageCode,
    required int senseOrder,
    required DateTime createdAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        lexemeId = Value(lexemeId),
        definitionText = Value(definitionText),
        definitionLanguageCode = Value(definitionLanguageCode),
        senseOrder = Value(senseOrder),
        createdAt = Value(createdAt),
        lastModified = Value(lastModified);
  static Insertable<UserSenseData> custom({
    Expression<String>? id,
    Expression<String>? lexemeId,
    Expression<String>? hostHeadwordSnapshot,
    Expression<String>? hostLanguageCode,
    Expression<String>? definitionText,
    Expression<String>? definitionLanguageCode,
    Expression<int>? senseOrder,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lexemeId != null) 'lexeme_id': lexemeId,
      if (hostHeadwordSnapshot != null)
        'host_headword_snapshot': hostHeadwordSnapshot,
      if (hostLanguageCode != null) 'host_language_code': hostLanguageCode,
      if (definitionText != null) 'definition_text': definitionText,
      if (definitionLanguageCode != null)
        'definition_language_code': definitionLanguageCode,
      if (senseOrder != null) 'sense_order': senseOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserSenseCompanion copyWith(
      {Value<String>? id,
      Value<String>? lexemeId,
      Value<String?>? hostHeadwordSnapshot,
      Value<String?>? hostLanguageCode,
      Value<String>? definitionText,
      Value<String>? definitionLanguageCode,
      Value<int>? senseOrder,
      Value<DateTime>? createdAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return UserSenseCompanion(
      id: id ?? this.id,
      lexemeId: lexemeId ?? this.lexemeId,
      hostHeadwordSnapshot: hostHeadwordSnapshot ?? this.hostHeadwordSnapshot,
      hostLanguageCode: hostLanguageCode ?? this.hostLanguageCode,
      definitionText: definitionText ?? this.definitionText,
      definitionLanguageCode:
          definitionLanguageCode ?? this.definitionLanguageCode,
      senseOrder: senseOrder ?? this.senseOrder,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lexemeId.present) {
      map['lexeme_id'] = Variable<String>(lexemeId.value);
    }
    if (hostHeadwordSnapshot.present) {
      map['host_headword_snapshot'] =
          Variable<String>(hostHeadwordSnapshot.value);
    }
    if (hostLanguageCode.present) {
      map['host_language_code'] = Variable<String>(hostLanguageCode.value);
    }
    if (definitionText.present) {
      map['definition_text'] = Variable<String>(definitionText.value);
    }
    if (definitionLanguageCode.present) {
      map['definition_language_code'] =
          Variable<String>(definitionLanguageCode.value);
    }
    if (senseOrder.present) {
      map['sense_order'] = Variable<int>(senseOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserSenseCompanion(')
          ..write('id: $id, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('hostHeadwordSnapshot: $hostHeadwordSnapshot, ')
          ..write('hostLanguageCode: $hostLanguageCode, ')
          ..write('definitionText: $definitionText, ')
          ..write('definitionLanguageCode: $definitionLanguageCode, ')
          ..write('senseOrder: $senseOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UserTranslation extends Table
    with TableInfo<UserTranslation, UserTranslationData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UserTranslation(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _wordSenseIdMeta =
      const VerificationMeta('wordSenseId');
  late final GeneratedColumn<String> wordSenseId = GeneratedColumn<String>(
      'word_sense_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _targetTextMeta =
      const VerificationMeta('targetText');
  late final GeneratedColumn<String> targetText = GeneratedColumn<String>(
      'target_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _foldedTargetTextMeta =
      const VerificationMeta('foldedTargetText');
  late final GeneratedColumn<String> foldedTargetText = GeneratedColumn<String>(
      'folded_target_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _targetLanguageCodeMeta =
      const VerificationMeta('targetLanguageCode');
  late final GeneratedColumn<String> targetLanguageCode =
      GeneratedColumn<String>('target_language_code', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        wordSenseId,
        targetText,
        foldedTargetText,
        targetLanguageCode,
        createdAt,
        lastModified
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_translation';
  @override
  VerificationContext validateIntegrity(
      Insertable<UserTranslationData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('word_sense_id')) {
      context.handle(
          _wordSenseIdMeta,
          wordSenseId.isAcceptableOrUnknown(
              data['word_sense_id']!, _wordSenseIdMeta));
    } else if (isInserting) {
      context.missing(_wordSenseIdMeta);
    }
    if (data.containsKey('target_text')) {
      context.handle(
          _targetTextMeta,
          targetText.isAcceptableOrUnknown(
              data['target_text']!, _targetTextMeta));
    } else if (isInserting) {
      context.missing(_targetTextMeta);
    }
    if (data.containsKey('folded_target_text')) {
      context.handle(
          _foldedTargetTextMeta,
          foldedTargetText.isAcceptableOrUnknown(
              data['folded_target_text']!, _foldedTargetTextMeta));
    } else if (isInserting) {
      context.missing(_foldedTargetTextMeta);
    }
    if (data.containsKey('target_language_code')) {
      context.handle(
          _targetLanguageCodeMeta,
          targetLanguageCode.isAcceptableOrUnknown(
              data['target_language_code']!, _targetLanguageCodeMeta));
    } else if (isInserting) {
      context.missing(_targetLanguageCodeMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserTranslationData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserTranslationData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      wordSenseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_sense_id'])!,
      targetText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_text'])!,
      foldedTargetText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}folded_target_text'])!,
      targetLanguageCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}target_language_code'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  UserTranslation createAlias(String alias) {
    return UserTranslation(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UserTranslationData extends DataClass
    implements Insertable<UserTranslationData> {
  final String id;
  final String wordSenseId;
  final String targetText;
  final String foldedTargetText;
  final String targetLanguageCode;
  final DateTime createdAt;
  final DateTime lastModified;
  const UserTranslationData(
      {required this.id,
      required this.wordSenseId,
      required this.targetText,
      required this.foldedTargetText,
      required this.targetLanguageCode,
      required this.createdAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['word_sense_id'] = Variable<String>(wordSenseId);
    map['target_text'] = Variable<String>(targetText);
    map['folded_target_text'] = Variable<String>(foldedTargetText);
    map['target_language_code'] = Variable<String>(targetLanguageCode);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  UserTranslationCompanion toCompanion(bool nullToAbsent) {
    return UserTranslationCompanion(
      id: Value(id),
      wordSenseId: Value(wordSenseId),
      targetText: Value(targetText),
      foldedTargetText: Value(foldedTargetText),
      targetLanguageCode: Value(targetLanguageCode),
      createdAt: Value(createdAt),
      lastModified: Value(lastModified),
    );
  }

  factory UserTranslationData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserTranslationData(
      id: serializer.fromJson<String>(json['id']),
      wordSenseId: serializer.fromJson<String>(json['word_sense_id']),
      targetText: serializer.fromJson<String>(json['target_text']),
      foldedTargetText: serializer.fromJson<String>(json['folded_target_text']),
      targetLanguageCode:
          serializer.fromJson<String>(json['target_language_code']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'word_sense_id': serializer.toJson<String>(wordSenseId),
      'target_text': serializer.toJson<String>(targetText),
      'folded_target_text': serializer.toJson<String>(foldedTargetText),
      'target_language_code': serializer.toJson<String>(targetLanguageCode),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  UserTranslationData copyWith(
          {String? id,
          String? wordSenseId,
          String? targetText,
          String? foldedTargetText,
          String? targetLanguageCode,
          DateTime? createdAt,
          DateTime? lastModified}) =>
      UserTranslationData(
        id: id ?? this.id,
        wordSenseId: wordSenseId ?? this.wordSenseId,
        targetText: targetText ?? this.targetText,
        foldedTargetText: foldedTargetText ?? this.foldedTargetText,
        targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
        createdAt: createdAt ?? this.createdAt,
        lastModified: lastModified ?? this.lastModified,
      );
  UserTranslationData copyWithCompanion(UserTranslationCompanion data) {
    return UserTranslationData(
      id: data.id.present ? data.id.value : this.id,
      wordSenseId:
          data.wordSenseId.present ? data.wordSenseId.value : this.wordSenseId,
      targetText:
          data.targetText.present ? data.targetText.value : this.targetText,
      foldedTargetText: data.foldedTargetText.present
          ? data.foldedTargetText.value
          : this.foldedTargetText,
      targetLanguageCode: data.targetLanguageCode.present
          ? data.targetLanguageCode.value
          : this.targetLanguageCode,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserTranslationData(')
          ..write('id: $id, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('targetText: $targetText, ')
          ..write('foldedTargetText: $foldedTargetText, ')
          ..write('targetLanguageCode: $targetLanguageCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, wordSenseId, targetText, foldedTargetText,
      targetLanguageCode, createdAt, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserTranslationData &&
          other.id == this.id &&
          other.wordSenseId == this.wordSenseId &&
          other.targetText == this.targetText &&
          other.foldedTargetText == this.foldedTargetText &&
          other.targetLanguageCode == this.targetLanguageCode &&
          other.createdAt == this.createdAt &&
          other.lastModified == this.lastModified);
}

class UserTranslationCompanion extends UpdateCompanion<UserTranslationData> {
  final Value<String> id;
  final Value<String> wordSenseId;
  final Value<String> targetText;
  final Value<String> foldedTargetText;
  final Value<String> targetLanguageCode;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const UserTranslationCompanion({
    this.id = const Value.absent(),
    this.wordSenseId = const Value.absent(),
    this.targetText = const Value.absent(),
    this.foldedTargetText = const Value.absent(),
    this.targetLanguageCode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserTranslationCompanion.insert({
    required String id,
    required String wordSenseId,
    required String targetText,
    required String foldedTargetText,
    required String targetLanguageCode,
    required DateTime createdAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        wordSenseId = Value(wordSenseId),
        targetText = Value(targetText),
        foldedTargetText = Value(foldedTargetText),
        targetLanguageCode = Value(targetLanguageCode),
        createdAt = Value(createdAt),
        lastModified = Value(lastModified);
  static Insertable<UserTranslationData> custom({
    Expression<String>? id,
    Expression<String>? wordSenseId,
    Expression<String>? targetText,
    Expression<String>? foldedTargetText,
    Expression<String>? targetLanguageCode,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordSenseId != null) 'word_sense_id': wordSenseId,
      if (targetText != null) 'target_text': targetText,
      if (foldedTargetText != null) 'folded_target_text': foldedTargetText,
      if (targetLanguageCode != null)
        'target_language_code': targetLanguageCode,
      if (createdAt != null) 'created_at': createdAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserTranslationCompanion copyWith(
      {Value<String>? id,
      Value<String>? wordSenseId,
      Value<String>? targetText,
      Value<String>? foldedTargetText,
      Value<String>? targetLanguageCode,
      Value<DateTime>? createdAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return UserTranslationCompanion(
      id: id ?? this.id,
      wordSenseId: wordSenseId ?? this.wordSenseId,
      targetText: targetText ?? this.targetText,
      foldedTargetText: foldedTargetText ?? this.foldedTargetText,
      targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (wordSenseId.present) {
      map['word_sense_id'] = Variable<String>(wordSenseId.value);
    }
    if (targetText.present) {
      map['target_text'] = Variable<String>(targetText.value);
    }
    if (foldedTargetText.present) {
      map['folded_target_text'] = Variable<String>(foldedTargetText.value);
    }
    if (targetLanguageCode.present) {
      map['target_language_code'] = Variable<String>(targetLanguageCode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserTranslationCompanion(')
          ..write('id: $id, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('targetText: $targetText, ')
          ..write('foldedTargetText: $foldedTargetText, ')
          ..write('targetLanguageCode: $targetLanguageCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UserExample extends Table with TableInfo<UserExample, UserExampleData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UserExample(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _wordSenseIdMeta =
      const VerificationMeta('wordSenseId');
  late final GeneratedColumn<String> wordSenseId = GeneratedColumn<String>(
      'word_sense_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES user_sense(id)');
  static const VerificationMeta _sentenceTextMeta =
      const VerificationMeta('sentenceText');
  late final GeneratedColumn<String> sentenceText = GeneratedColumn<String>(
      'sentence_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _languageCodeMeta =
      const VerificationMeta('languageCode');
  late final GeneratedColumn<String> languageCode = GeneratedColumn<String>(
      'language_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, wordSenseId, sentenceText, languageCode, createdAt, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_example';
  @override
  VerificationContext validateIntegrity(Insertable<UserExampleData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('word_sense_id')) {
      context.handle(
          _wordSenseIdMeta,
          wordSenseId.isAcceptableOrUnknown(
              data['word_sense_id']!, _wordSenseIdMeta));
    } else if (isInserting) {
      context.missing(_wordSenseIdMeta);
    }
    if (data.containsKey('sentence_text')) {
      context.handle(
          _sentenceTextMeta,
          sentenceText.isAcceptableOrUnknown(
              data['sentence_text']!, _sentenceTextMeta));
    } else if (isInserting) {
      context.missing(_sentenceTextMeta);
    }
    if (data.containsKey('language_code')) {
      context.handle(
          _languageCodeMeta,
          languageCode.isAcceptableOrUnknown(
              data['language_code']!, _languageCodeMeta));
    } else if (isInserting) {
      context.missing(_languageCodeMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserExampleData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserExampleData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      wordSenseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_sense_id'])!,
      sentenceText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sentence_text'])!,
      languageCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language_code'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  UserExample createAlias(String alias) {
    return UserExample(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UserExampleData extends DataClass implements Insertable<UserExampleData> {
  final String id;
  final String wordSenseId;
  final String sentenceText;
  final String languageCode;
  final DateTime createdAt;
  final DateTime lastModified;
  const UserExampleData(
      {required this.id,
      required this.wordSenseId,
      required this.sentenceText,
      required this.languageCode,
      required this.createdAt,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['word_sense_id'] = Variable<String>(wordSenseId);
    map['sentence_text'] = Variable<String>(sentenceText);
    map['language_code'] = Variable<String>(languageCode);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  UserExampleCompanion toCompanion(bool nullToAbsent) {
    return UserExampleCompanion(
      id: Value(id),
      wordSenseId: Value(wordSenseId),
      sentenceText: Value(sentenceText),
      languageCode: Value(languageCode),
      createdAt: Value(createdAt),
      lastModified: Value(lastModified),
    );
  }

  factory UserExampleData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserExampleData(
      id: serializer.fromJson<String>(json['id']),
      wordSenseId: serializer.fromJson<String>(json['word_sense_id']),
      sentenceText: serializer.fromJson<String>(json['sentence_text']),
      languageCode: serializer.fromJson<String>(json['language_code']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'word_sense_id': serializer.toJson<String>(wordSenseId),
      'sentence_text': serializer.toJson<String>(sentenceText),
      'language_code': serializer.toJson<String>(languageCode),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  UserExampleData copyWith(
          {String? id,
          String? wordSenseId,
          String? sentenceText,
          String? languageCode,
          DateTime? createdAt,
          DateTime? lastModified}) =>
      UserExampleData(
        id: id ?? this.id,
        wordSenseId: wordSenseId ?? this.wordSenseId,
        sentenceText: sentenceText ?? this.sentenceText,
        languageCode: languageCode ?? this.languageCode,
        createdAt: createdAt ?? this.createdAt,
        lastModified: lastModified ?? this.lastModified,
      );
  UserExampleData copyWithCompanion(UserExampleCompanion data) {
    return UserExampleData(
      id: data.id.present ? data.id.value : this.id,
      wordSenseId:
          data.wordSenseId.present ? data.wordSenseId.value : this.wordSenseId,
      sentenceText: data.sentenceText.present
          ? data.sentenceText.value
          : this.sentenceText,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserExampleData(')
          ..write('id: $id, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('sentenceText: $sentenceText, ')
          ..write('languageCode: $languageCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, wordSenseId, sentenceText, languageCode, createdAt, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserExampleData &&
          other.id == this.id &&
          other.wordSenseId == this.wordSenseId &&
          other.sentenceText == this.sentenceText &&
          other.languageCode == this.languageCode &&
          other.createdAt == this.createdAt &&
          other.lastModified == this.lastModified);
}

class UserExampleCompanion extends UpdateCompanion<UserExampleData> {
  final Value<String> id;
  final Value<String> wordSenseId;
  final Value<String> sentenceText;
  final Value<String> languageCode;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const UserExampleCompanion({
    this.id = const Value.absent(),
    this.wordSenseId = const Value.absent(),
    this.sentenceText = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserExampleCompanion.insert({
    required String id,
    required String wordSenseId,
    required String sentenceText,
    required String languageCode,
    required DateTime createdAt,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        wordSenseId = Value(wordSenseId),
        sentenceText = Value(sentenceText),
        languageCode = Value(languageCode),
        createdAt = Value(createdAt),
        lastModified = Value(lastModified);
  static Insertable<UserExampleData> custom({
    Expression<String>? id,
    Expression<String>? wordSenseId,
    Expression<String>? sentenceText,
    Expression<String>? languageCode,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordSenseId != null) 'word_sense_id': wordSenseId,
      if (sentenceText != null) 'sentence_text': sentenceText,
      if (languageCode != null) 'language_code': languageCode,
      if (createdAt != null) 'created_at': createdAt,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserExampleCompanion copyWith(
      {Value<String>? id,
      Value<String>? wordSenseId,
      Value<String>? sentenceText,
      Value<String>? languageCode,
      Value<DateTime>? createdAt,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return UserExampleCompanion(
      id: id ?? this.id,
      wordSenseId: wordSenseId ?? this.wordSenseId,
      sentenceText: sentenceText ?? this.sentenceText,
      languageCode: languageCode ?? this.languageCode,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (wordSenseId.present) {
      map['word_sense_id'] = Variable<String>(wordSenseId.value);
    }
    if (sentenceText.present) {
      map['sentence_text'] = Variable<String>(sentenceText.value);
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserExampleCompanion(')
          ..write('id: $id, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('sentenceText: $sentenceText, ')
          ..write('languageCode: $languageCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SkillProgress extends Table
    with TableInfo<SkillProgress, SkillProgressData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SkillProgress(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _skillMeta = const VerificationMeta('skill');
  late final GeneratedColumn<String> skill = GeneratedColumn<String>(
      'skill', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL UNIQUE');
  static const VerificationMeta _cefrLevelMeta =
      const VerificationMeta('cefrLevel');
  late final GeneratedColumn<String> cefrLevel = GeneratedColumn<String>(
      'cefr_level', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: '');
  static const VerificationMeta _progressJsonMeta =
      const VerificationMeta('progressJson');
  late final GeneratedColumn<String> progressJson = GeneratedColumn<String>(
      'progress_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _lastModifiedMeta =
      const VerificationMeta('lastModified');
  late final GeneratedColumn<DateTime> lastModified = GeneratedColumn<DateTime>(
      'last_modified', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, skill, cefrLevel, progressJson, lastModified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'skill_progress';
  @override
  VerificationContext validateIntegrity(Insertable<SkillProgressData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('skill')) {
      context.handle(
          _skillMeta, skill.isAcceptableOrUnknown(data['skill']!, _skillMeta));
    } else if (isInserting) {
      context.missing(_skillMeta);
    }
    if (data.containsKey('cefr_level')) {
      context.handle(_cefrLevelMeta,
          cefrLevel.isAcceptableOrUnknown(data['cefr_level']!, _cefrLevelMeta));
    }
    if (data.containsKey('progress_json')) {
      context.handle(
          _progressJsonMeta,
          progressJson.isAcceptableOrUnknown(
              data['progress_json']!, _progressJsonMeta));
    } else if (isInserting) {
      context.missing(_progressJsonMeta);
    }
    if (data.containsKey('last_modified')) {
      context.handle(
          _lastModifiedMeta,
          lastModified.isAcceptableOrUnknown(
              data['last_modified']!, _lastModifiedMeta));
    } else if (isInserting) {
      context.missing(_lastModifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SkillProgressData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SkillProgressData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      skill: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}skill'])!,
      cefrLevel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cefr_level']),
      progressJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}progress_json'])!,
      lastModified: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_modified'])!,
    );
  }

  @override
  SkillProgress createAlias(String alias) {
    return SkillProgress(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class SkillProgressData extends DataClass
    implements Insertable<SkillProgressData> {
  final String id;
  final String skill;
  final String? cefrLevel;
  final String progressJson;
  final DateTime lastModified;
  const SkillProgressData(
      {required this.id,
      required this.skill,
      this.cefrLevel,
      required this.progressJson,
      required this.lastModified});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['skill'] = Variable<String>(skill);
    if (!nullToAbsent || cefrLevel != null) {
      map['cefr_level'] = Variable<String>(cefrLevel);
    }
    map['progress_json'] = Variable<String>(progressJson);
    map['last_modified'] = Variable<DateTime>(lastModified);
    return map;
  }

  SkillProgressCompanion toCompanion(bool nullToAbsent) {
    return SkillProgressCompanion(
      id: Value(id),
      skill: Value(skill),
      cefrLevel: cefrLevel == null && nullToAbsent
          ? const Value.absent()
          : Value(cefrLevel),
      progressJson: Value(progressJson),
      lastModified: Value(lastModified),
    );
  }

  factory SkillProgressData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SkillProgressData(
      id: serializer.fromJson<String>(json['id']),
      skill: serializer.fromJson<String>(json['skill']),
      cefrLevel: serializer.fromJson<String?>(json['cefr_level']),
      progressJson: serializer.fromJson<String>(json['progress_json']),
      lastModified: serializer.fromJson<DateTime>(json['last_modified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'skill': serializer.toJson<String>(skill),
      'cefr_level': serializer.toJson<String?>(cefrLevel),
      'progress_json': serializer.toJson<String>(progressJson),
      'last_modified': serializer.toJson<DateTime>(lastModified),
    };
  }

  SkillProgressData copyWith(
          {String? id,
          String? skill,
          Value<String?> cefrLevel = const Value.absent(),
          String? progressJson,
          DateTime? lastModified}) =>
      SkillProgressData(
        id: id ?? this.id,
        skill: skill ?? this.skill,
        cefrLevel: cefrLevel.present ? cefrLevel.value : this.cefrLevel,
        progressJson: progressJson ?? this.progressJson,
        lastModified: lastModified ?? this.lastModified,
      );
  SkillProgressData copyWithCompanion(SkillProgressCompanion data) {
    return SkillProgressData(
      id: data.id.present ? data.id.value : this.id,
      skill: data.skill.present ? data.skill.value : this.skill,
      cefrLevel: data.cefrLevel.present ? data.cefrLevel.value : this.cefrLevel,
      progressJson: data.progressJson.present
          ? data.progressJson.value
          : this.progressJson,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SkillProgressData(')
          ..write('id: $id, ')
          ..write('skill: $skill, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('progressJson: $progressJson, ')
          ..write('lastModified: $lastModified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, skill, cefrLevel, progressJson, lastModified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SkillProgressData &&
          other.id == this.id &&
          other.skill == this.skill &&
          other.cefrLevel == this.cefrLevel &&
          other.progressJson == this.progressJson &&
          other.lastModified == this.lastModified);
}

class SkillProgressCompanion extends UpdateCompanion<SkillProgressData> {
  final Value<String> id;
  final Value<String> skill;
  final Value<String?> cefrLevel;
  final Value<String> progressJson;
  final Value<DateTime> lastModified;
  final Value<int> rowid;
  const SkillProgressCompanion({
    this.id = const Value.absent(),
    this.skill = const Value.absent(),
    this.cefrLevel = const Value.absent(),
    this.progressJson = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SkillProgressCompanion.insert({
    required String id,
    required String skill,
    this.cefrLevel = const Value.absent(),
    required String progressJson,
    required DateTime lastModified,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        skill = Value(skill),
        progressJson = Value(progressJson),
        lastModified = Value(lastModified);
  static Insertable<SkillProgressData> custom({
    Expression<String>? id,
    Expression<String>? skill,
    Expression<String>? cefrLevel,
    Expression<String>? progressJson,
    Expression<DateTime>? lastModified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (skill != null) 'skill': skill,
      if (cefrLevel != null) 'cefr_level': cefrLevel,
      if (progressJson != null) 'progress_json': progressJson,
      if (lastModified != null) 'last_modified': lastModified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SkillProgressCompanion copyWith(
      {Value<String>? id,
      Value<String>? skill,
      Value<String?>? cefrLevel,
      Value<String>? progressJson,
      Value<DateTime>? lastModified,
      Value<int>? rowid}) {
    return SkillProgressCompanion(
      id: id ?? this.id,
      skill: skill ?? this.skill,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      progressJson: progressJson ?? this.progressJson,
      lastModified: lastModified ?? this.lastModified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (skill.present) {
      map['skill'] = Variable<String>(skill.value);
    }
    if (cefrLevel.present) {
      map['cefr_level'] = Variable<String>(cefrLevel.value);
    }
    if (progressJson.present) {
      map['progress_json'] = Variable<String>(progressJson.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<DateTime>(lastModified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SkillProgressCompanion(')
          ..write('id: $id, ')
          ..write('skill: $skill, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('progressJson: $progressJson, ')
          ..write('lastModified: $lastModified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$UserDatabase extends GeneratedDatabase {
  _$UserDatabase(QueryExecutor e) : super(e);
  $UserDatabaseManager get managers => $UserDatabaseManager(this);
  late final SavedVocabularyItems savedVocabularyItems =
      SavedVocabularyItems(this);
  late final Collections collections = Collections(this);
  late final CollectionMemberships collectionMemberships =
      CollectionMemberships(this);
  late final Index idxMembershipsCollection = Index(
      'idx_memberships_collection',
      'CREATE INDEX idx_memberships_collection ON collection_memberships (collection_id)');
  late final Tags tags = Tags(this);
  late final Index idxTagsText =
      Index('idx_tags_text', 'CREATE INDEX idx_tags_text ON tags (tag_text)');
  late final Notes notes = Notes(this);
  late final Flashcards flashcards = Flashcards(this);
  late final Index idxFlashcardsNextReview = Index('idx_flashcards_next_review',
      'CREATE INDEX idx_flashcards_next_review ON flashcards (next_review_time)');
  late final ReviewHistory reviewHistory = ReviewHistory(this);
  late final Index idxReviewHistoryFlashcard = Index(
      'idx_review_history_flashcard',
      'CREATE INDEX idx_review_history_flashcard ON review_history (flashcard_id, reviewed_at)');
  late final ReviewSessions reviewSessions = ReviewSessions(this);
  late final LookupHistoryEntries lookupHistoryEntries =
      LookupHistoryEntries(this);
  late final Index idxLookupHistoryTime = Index('idx_lookup_history_time',
      'CREATE INDEX idx_lookup_history_time ON lookup_history_entries (looked_up_at)');
  late final ConsentGrants consentGrants = ConsentGrants(this);
  late final UserPreferences userPreferences = UserPreferences(this);
  late final UserEntry userEntry = UserEntry(this);
  late final Index idxUserEntryLemma = Index('idx_user_entry_lemma',
      'CREATE INDEX idx_user_entry_lemma ON user_entry (language_code, lemma)');
  late final Index idxUserEntryFolded = Index('idx_user_entry_folded',
      'CREATE INDEX idx_user_entry_folded ON user_entry (language_code, folded_lemma)');
  late final UserSense userSense = UserSense(this);
  late final Index idxUserSenseLexeme = Index('idx_user_sense_lexeme',
      'CREATE INDEX idx_user_sense_lexeme ON user_sense (lexeme_id, sense_order)');
  late final UserTranslation userTranslation = UserTranslation(this);
  late final Index idxUserTranslationSense = Index('idx_user_translation_sense',
      'CREATE INDEX idx_user_translation_sense ON user_translation (word_sense_id)');
  late final UserExample userExample = UserExample(this);
  late final Index idxUserExampleSense = Index('idx_user_example_sense',
      'CREATE INDEX idx_user_example_sense ON user_example (word_sense_id)');
  late final SkillProgress skillProgress = SkillProgress(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        savedVocabularyItems,
        collections,
        collectionMemberships,
        idxMembershipsCollection,
        tags,
        idxTagsText,
        notes,
        flashcards,
        idxFlashcardsNextReview,
        reviewHistory,
        idxReviewHistoryFlashcard,
        reviewSessions,
        lookupHistoryEntries,
        idxLookupHistoryTime,
        consentGrants,
        userPreferences,
        userEntry,
        idxUserEntryLemma,
        idxUserEntryFolded,
        userSense,
        idxUserSenseLexeme,
        userTranslation,
        idxUserTranslationSense,
        userExample,
        idxUserExampleSense,
        skillProgress
      ];
}

typedef $SavedVocabularyItemsCreateCompanionBuilder
    = SavedVocabularyItemsCompanion Function({
  required String id,
  required String wordSenseStableId,
  required String headwordSnapshot,
  required String definitionSnapshot,
  Value<bool> isOrphaned,
  required DateTime createdAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $SavedVocabularyItemsUpdateCompanionBuilder
    = SavedVocabularyItemsCompanion Function({
  Value<String> id,
  Value<String> wordSenseStableId,
  Value<String> headwordSnapshot,
  Value<String> definitionSnapshot,
  Value<bool> isOrphaned,
  Value<DateTime> createdAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $SavedVocabularyItemsReferences extends BaseReferences<
    _$UserDatabase, SavedVocabularyItems, SavedVocabularyItem> {
  $SavedVocabularyItemsReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<CollectionMemberships,
      List<CollectionMembership>> _collectionMembershipsRefsTable(
          _$UserDatabase db) =>
      MultiTypedResultKey.fromTable(db.collectionMemberships,
          aliasName:
              'saved_vocabulary_items__id__collection_memberships__saved_item_id');

  $CollectionMembershipsProcessedTableManager get collectionMembershipsRefs {
    final manager = $CollectionMembershipsTableManager(
            $_db, $_db.collectionMemberships)
        .filter((f) => f.savedItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_collectionMembershipsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Tags, List<Tag>> _tagsRefsTable(
          _$UserDatabase db) =>
      MultiTypedResultKey.fromTable(db.tags,
          aliasName: 'saved_vocabulary_items__id__tags__saved_item_id');

  $TagsProcessedTableManager get tagsRefs {
    final manager = $TagsTableManager($_db, $_db.tags)
        .filter((f) => f.savedItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tagsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Notes, List<Note>> _notesRefsTable(
          _$UserDatabase db) =>
      MultiTypedResultKey.fromTable(db.notes,
          aliasName: 'saved_vocabulary_items__id__notes__saved_item_id');

  $NotesProcessedTableManager get notesRefs {
    final manager = $NotesTableManager($_db, $_db.notes)
        .filter((f) => f.savedItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_notesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Flashcards, List<Flashcard>> _flashcardsRefsTable(
          _$UserDatabase db) =>
      MultiTypedResultKey.fromTable(db.flashcards,
          aliasName: 'saved_vocabulary_items__id__flashcards__saved_item_id');

  $FlashcardsProcessedTableManager get flashcardsRefs {
    final manager = $FlashcardsTableManager($_db, $_db.flashcards)
        .filter((f) => f.savedItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_flashcardsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $SavedVocabularyItemsFilterComposer
    extends Composer<_$UserDatabase, SavedVocabularyItems> {
  $SavedVocabularyItemsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wordSenseStableId => $composableBuilder(
      column: $table.wordSenseStableId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get headwordSnapshot => $composableBuilder(
      column: $table.headwordSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get definitionSnapshot => $composableBuilder(
      column: $table.definitionSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isOrphaned => $composableBuilder(
      column: $table.isOrphaned, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  Expression<bool> collectionMembershipsRefs(
      Expression<bool> Function($CollectionMembershipsFilterComposer f) f) {
    final $CollectionMembershipsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.collectionMemberships,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $CollectionMembershipsFilterComposer(
              $db: $db,
              $table: $db.collectionMemberships,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> tagsRefs(
      Expression<bool> Function($TagsFilterComposer f) f) {
    final $TagsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tags,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TagsFilterComposer(
              $db: $db,
              $table: $db.tags,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> notesRefs(
      Expression<bool> Function($NotesFilterComposer f) f) {
    final $NotesFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.notes,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $NotesFilterComposer(
              $db: $db,
              $table: $db.notes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> flashcardsRefs(
      Expression<bool> Function($FlashcardsFilterComposer f) f) {
    final $FlashcardsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.flashcards,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $FlashcardsFilterComposer(
              $db: $db,
              $table: $db.flashcards,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $SavedVocabularyItemsOrderingComposer
    extends Composer<_$UserDatabase, SavedVocabularyItems> {
  $SavedVocabularyItemsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wordSenseStableId => $composableBuilder(
      column: $table.wordSenseStableId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get headwordSnapshot => $composableBuilder(
      column: $table.headwordSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get definitionSnapshot => $composableBuilder(
      column: $table.definitionSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isOrphaned => $composableBuilder(
      column: $table.isOrphaned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $SavedVocabularyItemsAnnotationComposer
    extends Composer<_$UserDatabase, SavedVocabularyItems> {
  $SavedVocabularyItemsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wordSenseStableId => $composableBuilder(
      column: $table.wordSenseStableId, builder: (column) => column);

  GeneratedColumn<String> get headwordSnapshot => $composableBuilder(
      column: $table.headwordSnapshot, builder: (column) => column);

  GeneratedColumn<String> get definitionSnapshot => $composableBuilder(
      column: $table.definitionSnapshot, builder: (column) => column);

  GeneratedColumn<bool> get isOrphaned => $composableBuilder(
      column: $table.isOrphaned, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  Expression<T> collectionMembershipsRefs<T extends Object>(
      Expression<T> Function($CollectionMembershipsAnnotationComposer a) f) {
    final $CollectionMembershipsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.collectionMemberships,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $CollectionMembershipsAnnotationComposer(
              $db: $db,
              $table: $db.collectionMemberships,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> tagsRefs<T extends Object>(
      Expression<T> Function($TagsAnnotationComposer a) f) {
    final $TagsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tags,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TagsAnnotationComposer(
              $db: $db,
              $table: $db.tags,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> notesRefs<T extends Object>(
      Expression<T> Function($NotesAnnotationComposer a) f) {
    final $NotesAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.notes,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $NotesAnnotationComposer(
              $db: $db,
              $table: $db.notes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> flashcardsRefs<T extends Object>(
      Expression<T> Function($FlashcardsAnnotationComposer a) f) {
    final $FlashcardsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.flashcards,
        getReferencedColumn: (t) => t.savedItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $FlashcardsAnnotationComposer(
              $db: $db,
              $table: $db.flashcards,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $SavedVocabularyItemsTableManager extends RootTableManager<
    _$UserDatabase,
    SavedVocabularyItems,
    SavedVocabularyItem,
    $SavedVocabularyItemsFilterComposer,
    $SavedVocabularyItemsOrderingComposer,
    $SavedVocabularyItemsAnnotationComposer,
    $SavedVocabularyItemsCreateCompanionBuilder,
    $SavedVocabularyItemsUpdateCompanionBuilder,
    (SavedVocabularyItem, $SavedVocabularyItemsReferences),
    SavedVocabularyItem,
    PrefetchHooks Function(
        {bool collectionMembershipsRefs,
        bool tagsRefs,
        bool notesRefs,
        bool flashcardsRefs})> {
  $SavedVocabularyItemsTableManager(
      _$UserDatabase db, SavedVocabularyItems table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SavedVocabularyItemsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SavedVocabularyItemsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SavedVocabularyItemsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> wordSenseStableId = const Value.absent(),
            Value<String> headwordSnapshot = const Value.absent(),
            Value<String> definitionSnapshot = const Value.absent(),
            Value<bool> isOrphaned = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SavedVocabularyItemsCompanion(
            id: id,
            wordSenseStableId: wordSenseStableId,
            headwordSnapshot: headwordSnapshot,
            definitionSnapshot: definitionSnapshot,
            isOrphaned: isOrphaned,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String wordSenseStableId,
            required String headwordSnapshot,
            required String definitionSnapshot,
            Value<bool> isOrphaned = const Value.absent(),
            required DateTime createdAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              SavedVocabularyItemsCompanion.insert(
            id: id,
            wordSenseStableId: wordSenseStableId,
            headwordSnapshot: headwordSnapshot,
            definitionSnapshot: definitionSnapshot,
            isOrphaned: isOrphaned,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<SavedVocabularyItems, SavedVocabularyItem>(
                        table),
                    $SavedVocabularyItemsReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {collectionMembershipsRefs = false,
              tagsRefs = false,
              notesRefs = false,
              flashcardsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (collectionMembershipsRefs) db.collectionMemberships,
                if (tagsRefs) db.tags,
                if (notesRefs) db.notes,
                if (flashcardsRefs) db.flashcards
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (collectionMembershipsRefs)
                    await $_getPrefetchedDataByColumns<
                            SavedVocabularyItem,
                            SavedVocabularyItems,
                            CollectionMembership,
                            CollectionMemberships>(
                        currentTable: table,
                        referencedTable: $SavedVocabularyItemsReferences
                            ._collectionMembershipsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SavedVocabularyItemsReferences(db, table, p0)
                                .collectionMembershipsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'saved_item_id',
                        typedResults: items),
                  if (tagsRefs)
                    await $_getPrefetchedDataByColumns<SavedVocabularyItem,
                            SavedVocabularyItems, Tag, Tags>(
                        currentTable: table,
                        referencedTable:
                            $SavedVocabularyItemsReferences._tagsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SavedVocabularyItemsReferences(db, table, p0)
                                .tagsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'saved_item_id',
                        typedResults: items),
                  if (notesRefs)
                    await $_getPrefetchedDataByColumns<SavedVocabularyItem,
                            SavedVocabularyItems, Note, Notes>(
                        currentTable: table,
                        referencedTable:
                            $SavedVocabularyItemsReferences._notesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SavedVocabularyItemsReferences(db, table, p0)
                                .notesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'saved_item_id',
                        typedResults: items),
                  if (flashcardsRefs)
                    await $_getPrefetchedDataByColumns<SavedVocabularyItem,
                            SavedVocabularyItems, Flashcard, Flashcards>(
                        currentTable: table,
                        referencedTable: $SavedVocabularyItemsReferences
                            ._flashcardsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SavedVocabularyItemsReferences(db, table, p0)
                                .flashcardsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'saved_item_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $SavedVocabularyItemsProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    SavedVocabularyItems,
    SavedVocabularyItem,
    $SavedVocabularyItemsFilterComposer,
    $SavedVocabularyItemsOrderingComposer,
    $SavedVocabularyItemsAnnotationComposer,
    $SavedVocabularyItemsCreateCompanionBuilder,
    $SavedVocabularyItemsUpdateCompanionBuilder,
    (SavedVocabularyItem, $SavedVocabularyItemsReferences),
    SavedVocabularyItem,
    PrefetchHooks Function(
        {bool collectionMembershipsRefs,
        bool tagsRefs,
        bool notesRefs,
        bool flashcardsRefs})>;
typedef $CollectionsCreateCompanionBuilder = CollectionsCompanion Function({
  required String id,
  required String name,
  required DateTime createdAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $CollectionsUpdateCompanionBuilder = CollectionsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<DateTime> createdAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $CollectionsReferences
    extends BaseReferences<_$UserDatabase, Collections, Collection> {
  $CollectionsReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<CollectionMemberships, List<CollectionMembership>>
      _collectionMembershipsRefsTable(_$UserDatabase db) =>
          MultiTypedResultKey.fromTable(db.collectionMemberships,
              aliasName:
                  'collections__id__collection_memberships__collection_id');

  $CollectionMembershipsProcessedTableManager get collectionMembershipsRefs {
    final manager = $CollectionMembershipsTableManager(
            $_db, $_db.collectionMemberships)
        .filter(
            (f) => f.collectionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_collectionMembershipsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $CollectionsFilterComposer extends Composer<_$UserDatabase, Collections> {
  $CollectionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  Expression<bool> collectionMembershipsRefs(
      Expression<bool> Function($CollectionMembershipsFilterComposer f) f) {
    final $CollectionMembershipsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.collectionMemberships,
        getReferencedColumn: (t) => t.collectionId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $CollectionMembershipsFilterComposer(
              $db: $db,
              $table: $db.collectionMemberships,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $CollectionsOrderingComposer
    extends Composer<_$UserDatabase, Collections> {
  $CollectionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $CollectionsAnnotationComposer
    extends Composer<_$UserDatabase, Collections> {
  $CollectionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  Expression<T> collectionMembershipsRefs<T extends Object>(
      Expression<T> Function($CollectionMembershipsAnnotationComposer a) f) {
    final $CollectionMembershipsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.collectionMemberships,
        getReferencedColumn: (t) => t.collectionId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $CollectionMembershipsAnnotationComposer(
              $db: $db,
              $table: $db.collectionMemberships,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $CollectionsTableManager extends RootTableManager<
    _$UserDatabase,
    Collections,
    Collection,
    $CollectionsFilterComposer,
    $CollectionsOrderingComposer,
    $CollectionsAnnotationComposer,
    $CollectionsCreateCompanionBuilder,
    $CollectionsUpdateCompanionBuilder,
    (Collection, $CollectionsReferences),
    Collection,
    PrefetchHooks Function({bool collectionMembershipsRefs})> {
  $CollectionsTableManager(_$UserDatabase db, Collections table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CollectionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CollectionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CollectionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CollectionsCompanion(
            id: id,
            name: name,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required DateTime createdAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              CollectionsCompanion.insert(
            id: id,
            name: name,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<Collections, Collection>(table),
                    $CollectionsReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({collectionMembershipsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (collectionMembershipsRefs) db.collectionMemberships
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (collectionMembershipsRefs)
                    await $_getPrefetchedDataByColumns<Collection, Collections,
                            CollectionMembership, CollectionMemberships>(
                        currentTable: table,
                        referencedTable: $CollectionsReferences
                            ._collectionMembershipsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $CollectionsReferences(db, table, p0)
                                .collectionMembershipsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'collection_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $CollectionsProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    Collections,
    Collection,
    $CollectionsFilterComposer,
    $CollectionsOrderingComposer,
    $CollectionsAnnotationComposer,
    $CollectionsCreateCompanionBuilder,
    $CollectionsUpdateCompanionBuilder,
    (Collection, $CollectionsReferences),
    Collection,
    PrefetchHooks Function({bool collectionMembershipsRefs})>;
typedef $CollectionMembershipsCreateCompanionBuilder
    = CollectionMembershipsCompanion Function({
  required String id,
  required String savedItemId,
  required String collectionId,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $CollectionMembershipsUpdateCompanionBuilder
    = CollectionMembershipsCompanion Function({
  Value<String> id,
  Value<String> savedItemId,
  Value<String> collectionId,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $CollectionMembershipsReferences extends BaseReferences<
    _$UserDatabase, CollectionMemberships, CollectionMembership> {
  $CollectionMembershipsReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static SavedVocabularyItems _savedItemIdTable(_$UserDatabase db) =>
      db.savedVocabularyItems.createAlias(
          'collection_memberships__saved_item_id__saved_vocabulary_items__id');

  $SavedVocabularyItemsProcessedTableManager get savedItemId {
    final $_column = $_itemColumn<String>('saved_item_id')!;

    final manager =
        $SavedVocabularyItemsTableManager($_db, $_db.savedVocabularyItems)
            .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_savedItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Collections _collectionIdTable(_$UserDatabase db) => db.collections
      .createAlias('collection_memberships__collection_id__collections__id');

  $CollectionsProcessedTableManager get collectionId {
    final $_column = $_itemColumn<String>('collection_id')!;

    final manager = $CollectionsTableManager($_db, $_db.collections)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_collectionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $CollectionMembershipsFilterComposer
    extends Composer<_$UserDatabase, CollectionMemberships> {
  $CollectionMembershipsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  $SavedVocabularyItemsFilterComposer get savedItemId {
    final $SavedVocabularyItemsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsFilterComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $CollectionsFilterComposer get collectionId {
    final $CollectionsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.collectionId,
        referencedTable: $db.collections,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $CollectionsFilterComposer(
              $db: $db,
              $table: $db.collections,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $CollectionMembershipsOrderingComposer
    extends Composer<_$UserDatabase, CollectionMemberships> {
  $CollectionMembershipsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));

  $SavedVocabularyItemsOrderingComposer get savedItemId {
    final $SavedVocabularyItemsOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsOrderingComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $CollectionsOrderingComposer get collectionId {
    final $CollectionsOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.collectionId,
        referencedTable: $db.collections,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $CollectionsOrderingComposer(
              $db: $db,
              $table: $db.collections,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $CollectionMembershipsAnnotationComposer
    extends Composer<_$UserDatabase, CollectionMemberships> {
  $CollectionMembershipsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  $SavedVocabularyItemsAnnotationComposer get savedItemId {
    final $SavedVocabularyItemsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsAnnotationComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $CollectionsAnnotationComposer get collectionId {
    final $CollectionsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.collectionId,
        referencedTable: $db.collections,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $CollectionsAnnotationComposer(
              $db: $db,
              $table: $db.collections,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $CollectionMembershipsTableManager extends RootTableManager<
    _$UserDatabase,
    CollectionMemberships,
    CollectionMembership,
    $CollectionMembershipsFilterComposer,
    $CollectionMembershipsOrderingComposer,
    $CollectionMembershipsAnnotationComposer,
    $CollectionMembershipsCreateCompanionBuilder,
    $CollectionMembershipsUpdateCompanionBuilder,
    (CollectionMembership, $CollectionMembershipsReferences),
    CollectionMembership,
    PrefetchHooks Function({bool savedItemId, bool collectionId})> {
  $CollectionMembershipsTableManager(
      _$UserDatabase db, CollectionMemberships table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CollectionMembershipsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CollectionMembershipsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CollectionMembershipsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> savedItemId = const Value.absent(),
            Value<String> collectionId = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CollectionMembershipsCompanion(
            id: id,
            savedItemId: savedItemId,
            collectionId: collectionId,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String savedItemId,
            required String collectionId,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              CollectionMembershipsCompanion.insert(
            id: id,
            savedItemId: savedItemId,
            collectionId: collectionId,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<CollectionMemberships, CollectionMembership>(
                        table),
                    $CollectionMembershipsReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({savedItemId = false, collectionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (savedItemId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.savedItemId,
                    referencedTable:
                        $CollectionMembershipsReferences._savedItemIdTable(db),
                    referencedColumn: $CollectionMembershipsReferences
                        ._savedItemIdTable(db)
                        .id,
                  ) as T;
                }
                if (collectionId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.collectionId,
                    referencedTable:
                        $CollectionMembershipsReferences._collectionIdTable(db),
                    referencedColumn: $CollectionMembershipsReferences
                        ._collectionIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $CollectionMembershipsProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    CollectionMemberships,
    CollectionMembership,
    $CollectionMembershipsFilterComposer,
    $CollectionMembershipsOrderingComposer,
    $CollectionMembershipsAnnotationComposer,
    $CollectionMembershipsCreateCompanionBuilder,
    $CollectionMembershipsUpdateCompanionBuilder,
    (CollectionMembership, $CollectionMembershipsReferences),
    CollectionMembership,
    PrefetchHooks Function({bool savedItemId, bool collectionId})>;
typedef $TagsCreateCompanionBuilder = TagsCompanion Function({
  required String id,
  required String savedItemId,
  required String tagText,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $TagsUpdateCompanionBuilder = TagsCompanion Function({
  Value<String> id,
  Value<String> savedItemId,
  Value<String> tagText,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $TagsReferences extends BaseReferences<_$UserDatabase, Tags, Tag> {
  $TagsReferences(super.$_db, super.$_table, super.$_typedResult);

  static SavedVocabularyItems _savedItemIdTable(_$UserDatabase db) =>
      db.savedVocabularyItems
          .createAlias('tags__saved_item_id__saved_vocabulary_items__id');

  $SavedVocabularyItemsProcessedTableManager get savedItemId {
    final $_column = $_itemColumn<String>('saved_item_id')!;

    final manager =
        $SavedVocabularyItemsTableManager($_db, $_db.savedVocabularyItems)
            .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_savedItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $TagsFilterComposer extends Composer<_$UserDatabase, Tags> {
  $TagsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tagText => $composableBuilder(
      column: $table.tagText, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  $SavedVocabularyItemsFilterComposer get savedItemId {
    final $SavedVocabularyItemsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsFilterComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $TagsOrderingComposer extends Composer<_$UserDatabase, Tags> {
  $TagsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tagText => $composableBuilder(
      column: $table.tagText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));

  $SavedVocabularyItemsOrderingComposer get savedItemId {
    final $SavedVocabularyItemsOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsOrderingComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $TagsAnnotationComposer extends Composer<_$UserDatabase, Tags> {
  $TagsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tagText =>
      $composableBuilder(column: $table.tagText, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  $SavedVocabularyItemsAnnotationComposer get savedItemId {
    final $SavedVocabularyItemsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsAnnotationComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $TagsTableManager extends RootTableManager<
    _$UserDatabase,
    Tags,
    Tag,
    $TagsFilterComposer,
    $TagsOrderingComposer,
    $TagsAnnotationComposer,
    $TagsCreateCompanionBuilder,
    $TagsUpdateCompanionBuilder,
    (Tag, $TagsReferences),
    Tag,
    PrefetchHooks Function({bool savedItemId})> {
  $TagsTableManager(_$UserDatabase db, Tags table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TagsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TagsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TagsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> savedItemId = const Value.absent(),
            Value<String> tagText = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TagsCompanion(
            id: id,
            savedItemId: savedItemId,
            tagText: tagText,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String savedItemId,
            required String tagText,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              TagsCompanion.insert(
            id: id,
            savedItemId: savedItemId,
            tagText: tagText,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<Tags, Tag>(table),
                    $TagsReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({savedItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (savedItemId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.savedItemId,
                    referencedTable: $TagsReferences._savedItemIdTable(db),
                    referencedColumn: $TagsReferences._savedItemIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $TagsProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    Tags,
    Tag,
    $TagsFilterComposer,
    $TagsOrderingComposer,
    $TagsAnnotationComposer,
    $TagsCreateCompanionBuilder,
    $TagsUpdateCompanionBuilder,
    (Tag, $TagsReferences),
    Tag,
    PrefetchHooks Function({bool savedItemId})>;
typedef $NotesCreateCompanionBuilder = NotesCompanion Function({
  required String id,
  required String savedItemId,
  required String noteText,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $NotesUpdateCompanionBuilder = NotesCompanion Function({
  Value<String> id,
  Value<String> savedItemId,
  Value<String> noteText,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $NotesReferences
    extends BaseReferences<_$UserDatabase, Notes, Note> {
  $NotesReferences(super.$_db, super.$_table, super.$_typedResult);

  static SavedVocabularyItems _savedItemIdTable(_$UserDatabase db) =>
      db.savedVocabularyItems
          .createAlias('notes__saved_item_id__saved_vocabulary_items__id');

  $SavedVocabularyItemsProcessedTableManager get savedItemId {
    final $_column = $_itemColumn<String>('saved_item_id')!;

    final manager =
        $SavedVocabularyItemsTableManager($_db, $_db.savedVocabularyItems)
            .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_savedItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $NotesFilterComposer extends Composer<_$UserDatabase, Notes> {
  $NotesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get noteText => $composableBuilder(
      column: $table.noteText, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  $SavedVocabularyItemsFilterComposer get savedItemId {
    final $SavedVocabularyItemsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsFilterComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $NotesOrderingComposer extends Composer<_$UserDatabase, Notes> {
  $NotesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get noteText => $composableBuilder(
      column: $table.noteText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));

  $SavedVocabularyItemsOrderingComposer get savedItemId {
    final $SavedVocabularyItemsOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsOrderingComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $NotesAnnotationComposer extends Composer<_$UserDatabase, Notes> {
  $NotesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get noteText =>
      $composableBuilder(column: $table.noteText, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  $SavedVocabularyItemsAnnotationComposer get savedItemId {
    final $SavedVocabularyItemsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsAnnotationComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $NotesTableManager extends RootTableManager<
    _$UserDatabase,
    Notes,
    Note,
    $NotesFilterComposer,
    $NotesOrderingComposer,
    $NotesAnnotationComposer,
    $NotesCreateCompanionBuilder,
    $NotesUpdateCompanionBuilder,
    (Note, $NotesReferences),
    Note,
    PrefetchHooks Function({bool savedItemId})> {
  $NotesTableManager(_$UserDatabase db, Notes table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NotesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NotesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NotesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> savedItemId = const Value.absent(),
            Value<String> noteText = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              NotesCompanion(
            id: id,
            savedItemId: savedItemId,
            noteText: noteText,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String savedItemId,
            required String noteText,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              NotesCompanion.insert(
            id: id,
            savedItemId: savedItemId,
            noteText: noteText,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<Notes, Note>(table),
                    $NotesReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({savedItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (savedItemId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.savedItemId,
                    referencedTable: $NotesReferences._savedItemIdTable(db),
                    referencedColumn: $NotesReferences._savedItemIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $NotesProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    Notes,
    Note,
    $NotesFilterComposer,
    $NotesOrderingComposer,
    $NotesAnnotationComposer,
    $NotesCreateCompanionBuilder,
    $NotesUpdateCompanionBuilder,
    (Note, $NotesReferences),
    Note,
    PrefetchHooks Function({bool savedItemId})>;
typedef $FlashcardsCreateCompanionBuilder = FlashcardsCompanion Function({
  required String id,
  required String savedItemId,
  required String front,
  required String back,
  required String algorithmStateJson,
  required DateTime nextReviewTime,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $FlashcardsUpdateCompanionBuilder = FlashcardsCompanion Function({
  Value<String> id,
  Value<String> savedItemId,
  Value<String> front,
  Value<String> back,
  Value<String> algorithmStateJson,
  Value<DateTime> nextReviewTime,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $FlashcardsReferences
    extends BaseReferences<_$UserDatabase, Flashcards, Flashcard> {
  $FlashcardsReferences(super.$_db, super.$_table, super.$_typedResult);

  static SavedVocabularyItems _savedItemIdTable(_$UserDatabase db) =>
      db.savedVocabularyItems
          .createAlias('flashcards__saved_item_id__saved_vocabulary_items__id');

  $SavedVocabularyItemsProcessedTableManager get savedItemId {
    final $_column = $_itemColumn<String>('saved_item_id')!;

    final manager =
        $SavedVocabularyItemsTableManager($_db, $_db.savedVocabularyItems)
            .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_savedItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<ReviewHistory, List<ReviewHistoryData>>
      _reviewHistoryRefsTable(_$UserDatabase db) =>
          MultiTypedResultKey.fromTable(db.reviewHistory,
              aliasName: 'flashcards__id__review_history__flashcard_id');

  $ReviewHistoryProcessedTableManager get reviewHistoryRefs {
    final manager = $ReviewHistoryTableManager($_db, $_db.reviewHistory)
        .filter((f) => f.flashcardId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_reviewHistoryRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $FlashcardsFilterComposer extends Composer<_$UserDatabase, Flashcards> {
  $FlashcardsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get front => $composableBuilder(
      column: $table.front, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get back => $composableBuilder(
      column: $table.back, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get algorithmStateJson => $composableBuilder(
      column: $table.algorithmStateJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get nextReviewTime => $composableBuilder(
      column: $table.nextReviewTime,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  $SavedVocabularyItemsFilterComposer get savedItemId {
    final $SavedVocabularyItemsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsFilterComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> reviewHistoryRefs(
      Expression<bool> Function($ReviewHistoryFilterComposer f) f) {
    final $ReviewHistoryFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.reviewHistory,
        getReferencedColumn: (t) => t.flashcardId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ReviewHistoryFilterComposer(
              $db: $db,
              $table: $db.reviewHistory,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $FlashcardsOrderingComposer extends Composer<_$UserDatabase, Flashcards> {
  $FlashcardsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get front => $composableBuilder(
      column: $table.front, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get back => $composableBuilder(
      column: $table.back, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get algorithmStateJson => $composableBuilder(
      column: $table.algorithmStateJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get nextReviewTime => $composableBuilder(
      column: $table.nextReviewTime,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));

  $SavedVocabularyItemsOrderingComposer get savedItemId {
    final $SavedVocabularyItemsOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsOrderingComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $FlashcardsAnnotationComposer
    extends Composer<_$UserDatabase, Flashcards> {
  $FlashcardsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get front =>
      $composableBuilder(column: $table.front, builder: (column) => column);

  GeneratedColumn<String> get back =>
      $composableBuilder(column: $table.back, builder: (column) => column);

  GeneratedColumn<String> get algorithmStateJson => $composableBuilder(
      column: $table.algorithmStateJson, builder: (column) => column);

  GeneratedColumn<DateTime> get nextReviewTime => $composableBuilder(
      column: $table.nextReviewTime, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  $SavedVocabularyItemsAnnotationComposer get savedItemId {
    final $SavedVocabularyItemsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.savedItemId,
        referencedTable: $db.savedVocabularyItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SavedVocabularyItemsAnnotationComposer(
              $db: $db,
              $table: $db.savedVocabularyItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> reviewHistoryRefs<T extends Object>(
      Expression<T> Function($ReviewHistoryAnnotationComposer a) f) {
    final $ReviewHistoryAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.reviewHistory,
        getReferencedColumn: (t) => t.flashcardId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ReviewHistoryAnnotationComposer(
              $db: $db,
              $table: $db.reviewHistory,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $FlashcardsTableManager extends RootTableManager<
    _$UserDatabase,
    Flashcards,
    Flashcard,
    $FlashcardsFilterComposer,
    $FlashcardsOrderingComposer,
    $FlashcardsAnnotationComposer,
    $FlashcardsCreateCompanionBuilder,
    $FlashcardsUpdateCompanionBuilder,
    (Flashcard, $FlashcardsReferences),
    Flashcard,
    PrefetchHooks Function({bool savedItemId, bool reviewHistoryRefs})> {
  $FlashcardsTableManager(_$UserDatabase db, Flashcards table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $FlashcardsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $FlashcardsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $FlashcardsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> savedItemId = const Value.absent(),
            Value<String> front = const Value.absent(),
            Value<String> back = const Value.absent(),
            Value<String> algorithmStateJson = const Value.absent(),
            Value<DateTime> nextReviewTime = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FlashcardsCompanion(
            id: id,
            savedItemId: savedItemId,
            front: front,
            back: back,
            algorithmStateJson: algorithmStateJson,
            nextReviewTime: nextReviewTime,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String savedItemId,
            required String front,
            required String back,
            required String algorithmStateJson,
            required DateTime nextReviewTime,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              FlashcardsCompanion.insert(
            id: id,
            savedItemId: savedItemId,
            front: front,
            back: back,
            algorithmStateJson: algorithmStateJson,
            nextReviewTime: nextReviewTime,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<Flashcards, Flashcard>(table),
                    $FlashcardsReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {savedItemId = false, reviewHistoryRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (reviewHistoryRefs) db.reviewHistory
              ],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (savedItemId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.savedItemId,
                    referencedTable:
                        $FlashcardsReferences._savedItemIdTable(db),
                    referencedColumn:
                        $FlashcardsReferences._savedItemIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (reviewHistoryRefs)
                    await $_getPrefetchedDataByColumns<Flashcard, Flashcards,
                            ReviewHistoryData, ReviewHistory>(
                        currentTable: table,
                        referencedTable:
                            $FlashcardsReferences._reviewHistoryRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $FlashcardsReferences(db, table, p0)
                                .reviewHistoryRefs,
                        currentColumn: 'id',
                        referencedColumn: 'flashcard_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $FlashcardsProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    Flashcards,
    Flashcard,
    $FlashcardsFilterComposer,
    $FlashcardsOrderingComposer,
    $FlashcardsAnnotationComposer,
    $FlashcardsCreateCompanionBuilder,
    $FlashcardsUpdateCompanionBuilder,
    (Flashcard, $FlashcardsReferences),
    Flashcard,
    PrefetchHooks Function({bool savedItemId, bool reviewHistoryRefs})>;
typedef $ReviewHistoryCreateCompanionBuilder = ReviewHistoryCompanion Function({
  required String id,
  required String flashcardId,
  required int rating,
  required DateTime reviewedAt,
  required DateTime previousNextReviewTime,
  required DateTime newNextReviewTime,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $ReviewHistoryUpdateCompanionBuilder = ReviewHistoryCompanion Function({
  Value<String> id,
  Value<String> flashcardId,
  Value<int> rating,
  Value<DateTime> reviewedAt,
  Value<DateTime> previousNextReviewTime,
  Value<DateTime> newNextReviewTime,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $ReviewHistoryReferences
    extends BaseReferences<_$UserDatabase, ReviewHistory, ReviewHistoryData> {
  $ReviewHistoryReferences(super.$_db, super.$_table, super.$_typedResult);

  static Flashcards _flashcardIdTable(_$UserDatabase db) =>
      db.flashcards.createAlias('review_history__flashcard_id__flashcards__id');

  $FlashcardsProcessedTableManager get flashcardId {
    final $_column = $_itemColumn<String>('flashcard_id')!;

    final manager = $FlashcardsTableManager($_db, $_db.flashcards)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_flashcardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $ReviewHistoryFilterComposer
    extends Composer<_$UserDatabase, ReviewHistory> {
  $ReviewHistoryFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rating => $composableBuilder(
      column: $table.rating, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
      column: $table.reviewedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get previousNextReviewTime => $composableBuilder(
      column: $table.previousNextReviewTime,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get newNextReviewTime => $composableBuilder(
      column: $table.newNextReviewTime,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  $FlashcardsFilterComposer get flashcardId {
    final $FlashcardsFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.flashcardId,
        referencedTable: $db.flashcards,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $FlashcardsFilterComposer(
              $db: $db,
              $table: $db.flashcards,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ReviewHistoryOrderingComposer
    extends Composer<_$UserDatabase, ReviewHistory> {
  $ReviewHistoryOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rating => $composableBuilder(
      column: $table.rating, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
      column: $table.reviewedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get previousNextReviewTime => $composableBuilder(
      column: $table.previousNextReviewTime,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get newNextReviewTime => $composableBuilder(
      column: $table.newNextReviewTime,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));

  $FlashcardsOrderingComposer get flashcardId {
    final $FlashcardsOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.flashcardId,
        referencedTable: $db.flashcards,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $FlashcardsOrderingComposer(
              $db: $db,
              $table: $db.flashcards,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ReviewHistoryAnnotationComposer
    extends Composer<_$UserDatabase, ReviewHistory> {
  $ReviewHistoryAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
      column: $table.reviewedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get previousNextReviewTime => $composableBuilder(
      column: $table.previousNextReviewTime, builder: (column) => column);

  GeneratedColumn<DateTime> get newNextReviewTime => $composableBuilder(
      column: $table.newNextReviewTime, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  $FlashcardsAnnotationComposer get flashcardId {
    final $FlashcardsAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.flashcardId,
        referencedTable: $db.flashcards,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $FlashcardsAnnotationComposer(
              $db: $db,
              $table: $db.flashcards,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ReviewHistoryTableManager extends RootTableManager<
    _$UserDatabase,
    ReviewHistory,
    ReviewHistoryData,
    $ReviewHistoryFilterComposer,
    $ReviewHistoryOrderingComposer,
    $ReviewHistoryAnnotationComposer,
    $ReviewHistoryCreateCompanionBuilder,
    $ReviewHistoryUpdateCompanionBuilder,
    (ReviewHistoryData, $ReviewHistoryReferences),
    ReviewHistoryData,
    PrefetchHooks Function({bool flashcardId})> {
  $ReviewHistoryTableManager(_$UserDatabase db, ReviewHistory table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ReviewHistoryFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ReviewHistoryOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ReviewHistoryAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> flashcardId = const Value.absent(),
            Value<int> rating = const Value.absent(),
            Value<DateTime> reviewedAt = const Value.absent(),
            Value<DateTime> previousNextReviewTime = const Value.absent(),
            Value<DateTime> newNextReviewTime = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ReviewHistoryCompanion(
            id: id,
            flashcardId: flashcardId,
            rating: rating,
            reviewedAt: reviewedAt,
            previousNextReviewTime: previousNextReviewTime,
            newNextReviewTime: newNextReviewTime,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String flashcardId,
            required int rating,
            required DateTime reviewedAt,
            required DateTime previousNextReviewTime,
            required DateTime newNextReviewTime,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              ReviewHistoryCompanion.insert(
            id: id,
            flashcardId: flashcardId,
            rating: rating,
            reviewedAt: reviewedAt,
            previousNextReviewTime: previousNextReviewTime,
            newNextReviewTime: newNextReviewTime,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<ReviewHistory, ReviewHistoryData>(table),
                    $ReviewHistoryReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({flashcardId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (flashcardId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.flashcardId,
                    referencedTable:
                        $ReviewHistoryReferences._flashcardIdTable(db),
                    referencedColumn:
                        $ReviewHistoryReferences._flashcardIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $ReviewHistoryProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    ReviewHistory,
    ReviewHistoryData,
    $ReviewHistoryFilterComposer,
    $ReviewHistoryOrderingComposer,
    $ReviewHistoryAnnotationComposer,
    $ReviewHistoryCreateCompanionBuilder,
    $ReviewHistoryUpdateCompanionBuilder,
    (ReviewHistoryData, $ReviewHistoryReferences),
    ReviewHistoryData,
    PrefetchHooks Function({bool flashcardId})>;
typedef $ReviewSessionsCreateCompanionBuilder = ReviewSessionsCompanion
    Function({
  required String id,
  required DateTime startedAt,
  Value<DateTime?> endedAt,
  Value<String> state,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $ReviewSessionsUpdateCompanionBuilder = ReviewSessionsCompanion
    Function({
  Value<String> id,
  Value<DateTime> startedAt,
  Value<DateTime?> endedAt,
  Value<String> state,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

class $ReviewSessionsFilterComposer
    extends Composer<_$UserDatabase, ReviewSessions> {
  $ReviewSessionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get state => $composableBuilder(
      column: $table.state, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));
}

class $ReviewSessionsOrderingComposer
    extends Composer<_$UserDatabase, ReviewSessions> {
  $ReviewSessionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state => $composableBuilder(
      column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $ReviewSessionsAnnotationComposer
    extends Composer<_$UserDatabase, ReviewSessions> {
  $ReviewSessionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);
}

class $ReviewSessionsTableManager extends RootTableManager<
    _$UserDatabase,
    ReviewSessions,
    ReviewSession,
    $ReviewSessionsFilterComposer,
    $ReviewSessionsOrderingComposer,
    $ReviewSessionsAnnotationComposer,
    $ReviewSessionsCreateCompanionBuilder,
    $ReviewSessionsUpdateCompanionBuilder,
    (
      ReviewSession,
      BaseReferences<_$UserDatabase, ReviewSessions, ReviewSession>
    ),
    ReviewSession,
    PrefetchHooks Function()> {
  $ReviewSessionsTableManager(_$UserDatabase db, ReviewSessions table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ReviewSessionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ReviewSessionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ReviewSessionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<DateTime> startedAt = const Value.absent(),
            Value<DateTime?> endedAt = const Value.absent(),
            Value<String> state = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ReviewSessionsCompanion(
            id: id,
            startedAt: startedAt,
            endedAt: endedAt,
            state: state,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required DateTime startedAt,
            Value<DateTime?> endedAt = const Value.absent(),
            Value<String> state = const Value.absent(),
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              ReviewSessionsCompanion.insert(
            id: id,
            startedAt: startedAt,
            endedAt: endedAt,
            state: state,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<ReviewSessions, ReviewSession>(table),
                    BaseReferences<_$UserDatabase, ReviewSessions,
                        ReviewSession>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $ReviewSessionsProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    ReviewSessions,
    ReviewSession,
    $ReviewSessionsFilterComposer,
    $ReviewSessionsOrderingComposer,
    $ReviewSessionsAnnotationComposer,
    $ReviewSessionsCreateCompanionBuilder,
    $ReviewSessionsUpdateCompanionBuilder,
    (
      ReviewSession,
      BaseReferences<_$UserDatabase, ReviewSessions, ReviewSession>
    ),
    ReviewSession,
    PrefetchHooks Function()>;
typedef $LookupHistoryEntriesCreateCompanionBuilder
    = LookupHistoryEntriesCompanion Function({
  required String id,
  required String wordSenseStableId,
  required String queryText,
  required String lookupContextJson,
  required DateTime lookedUpAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $LookupHistoryEntriesUpdateCompanionBuilder
    = LookupHistoryEntriesCompanion Function({
  Value<String> id,
  Value<String> wordSenseStableId,
  Value<String> queryText,
  Value<String> lookupContextJson,
  Value<DateTime> lookedUpAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

class $LookupHistoryEntriesFilterComposer
    extends Composer<_$UserDatabase, LookupHistoryEntries> {
  $LookupHistoryEntriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wordSenseStableId => $composableBuilder(
      column: $table.wordSenseStableId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get queryText => $composableBuilder(
      column: $table.queryText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lookupContextJson => $composableBuilder(
      column: $table.lookupContextJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lookedUpAt => $composableBuilder(
      column: $table.lookedUpAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));
}

class $LookupHistoryEntriesOrderingComposer
    extends Composer<_$UserDatabase, LookupHistoryEntries> {
  $LookupHistoryEntriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wordSenseStableId => $composableBuilder(
      column: $table.wordSenseStableId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get queryText => $composableBuilder(
      column: $table.queryText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lookupContextJson => $composableBuilder(
      column: $table.lookupContextJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lookedUpAt => $composableBuilder(
      column: $table.lookedUpAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $LookupHistoryEntriesAnnotationComposer
    extends Composer<_$UserDatabase, LookupHistoryEntries> {
  $LookupHistoryEntriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wordSenseStableId => $composableBuilder(
      column: $table.wordSenseStableId, builder: (column) => column);

  GeneratedColumn<String> get queryText =>
      $composableBuilder(column: $table.queryText, builder: (column) => column);

  GeneratedColumn<String> get lookupContextJson => $composableBuilder(
      column: $table.lookupContextJson, builder: (column) => column);

  GeneratedColumn<DateTime> get lookedUpAt => $composableBuilder(
      column: $table.lookedUpAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);
}

class $LookupHistoryEntriesTableManager extends RootTableManager<
    _$UserDatabase,
    LookupHistoryEntries,
    LookupHistoryEntry,
    $LookupHistoryEntriesFilterComposer,
    $LookupHistoryEntriesOrderingComposer,
    $LookupHistoryEntriesAnnotationComposer,
    $LookupHistoryEntriesCreateCompanionBuilder,
    $LookupHistoryEntriesUpdateCompanionBuilder,
    (
      LookupHistoryEntry,
      BaseReferences<_$UserDatabase, LookupHistoryEntries, LookupHistoryEntry>
    ),
    LookupHistoryEntry,
    PrefetchHooks Function()> {
  $LookupHistoryEntriesTableManager(
      _$UserDatabase db, LookupHistoryEntries table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LookupHistoryEntriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LookupHistoryEntriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LookupHistoryEntriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> wordSenseStableId = const Value.absent(),
            Value<String> queryText = const Value.absent(),
            Value<String> lookupContextJson = const Value.absent(),
            Value<DateTime> lookedUpAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LookupHistoryEntriesCompanion(
            id: id,
            wordSenseStableId: wordSenseStableId,
            queryText: queryText,
            lookupContextJson: lookupContextJson,
            lookedUpAt: lookedUpAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String wordSenseStableId,
            required String queryText,
            required String lookupContextJson,
            required DateTime lookedUpAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              LookupHistoryEntriesCompanion.insert(
            id: id,
            wordSenseStableId: wordSenseStableId,
            queryText: queryText,
            lookupContextJson: lookupContextJson,
            lookedUpAt: lookedUpAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<LookupHistoryEntries, LookupHistoryEntry>(
                        table),
                    BaseReferences<_$UserDatabase, LookupHistoryEntries,
                        LookupHistoryEntry>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $LookupHistoryEntriesProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    LookupHistoryEntries,
    LookupHistoryEntry,
    $LookupHistoryEntriesFilterComposer,
    $LookupHistoryEntriesOrderingComposer,
    $LookupHistoryEntriesAnnotationComposer,
    $LookupHistoryEntriesCreateCompanionBuilder,
    $LookupHistoryEntriesUpdateCompanionBuilder,
    (
      LookupHistoryEntry,
      BaseReferences<_$UserDatabase, LookupHistoryEntries, LookupHistoryEntry>
    ),
    LookupHistoryEntry,
    PrefetchHooks Function()>;
typedef $ConsentGrantsCreateCompanionBuilder = ConsentGrantsCompanion Function({
  required String id,
  required String providerName,
  required bool granted,
  required DateTime recordedAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $ConsentGrantsUpdateCompanionBuilder = ConsentGrantsCompanion Function({
  Value<String> id,
  Value<String> providerName,
  Value<bool> granted,
  Value<DateTime> recordedAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

class $ConsentGrantsFilterComposer
    extends Composer<_$UserDatabase, ConsentGrants> {
  $ConsentGrantsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get providerName => $composableBuilder(
      column: $table.providerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get granted => $composableBuilder(
      column: $table.granted, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));
}

class $ConsentGrantsOrderingComposer
    extends Composer<_$UserDatabase, ConsentGrants> {
  $ConsentGrantsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get providerName => $composableBuilder(
      column: $table.providerName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get granted => $composableBuilder(
      column: $table.granted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $ConsentGrantsAnnotationComposer
    extends Composer<_$UserDatabase, ConsentGrants> {
  $ConsentGrantsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get providerName => $composableBuilder(
      column: $table.providerName, builder: (column) => column);

  GeneratedColumn<bool> get granted =>
      $composableBuilder(column: $table.granted, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);
}

class $ConsentGrantsTableManager extends RootTableManager<
    _$UserDatabase,
    ConsentGrants,
    ConsentGrant,
    $ConsentGrantsFilterComposer,
    $ConsentGrantsOrderingComposer,
    $ConsentGrantsAnnotationComposer,
    $ConsentGrantsCreateCompanionBuilder,
    $ConsentGrantsUpdateCompanionBuilder,
    (ConsentGrant, BaseReferences<_$UserDatabase, ConsentGrants, ConsentGrant>),
    ConsentGrant,
    PrefetchHooks Function()> {
  $ConsentGrantsTableManager(_$UserDatabase db, ConsentGrants table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ConsentGrantsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ConsentGrantsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ConsentGrantsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> providerName = const Value.absent(),
            Value<bool> granted = const Value.absent(),
            Value<DateTime> recordedAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ConsentGrantsCompanion(
            id: id,
            providerName: providerName,
            granted: granted,
            recordedAt: recordedAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String providerName,
            required bool granted,
            required DateTime recordedAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              ConsentGrantsCompanion.insert(
            id: id,
            providerName: providerName,
            granted: granted,
            recordedAt: recordedAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<ConsentGrants, ConsentGrant>(table),
                    BaseReferences<_$UserDatabase, ConsentGrants, ConsentGrant>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $ConsentGrantsProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    ConsentGrants,
    ConsentGrant,
    $ConsentGrantsFilterComposer,
    $ConsentGrantsOrderingComposer,
    $ConsentGrantsAnnotationComposer,
    $ConsentGrantsCreateCompanionBuilder,
    $ConsentGrantsUpdateCompanionBuilder,
    (ConsentGrant, BaseReferences<_$UserDatabase, ConsentGrants, ConsentGrant>),
    ConsentGrant,
    PrefetchHooks Function()>;
typedef $UserPreferencesCreateCompanionBuilder = UserPreferencesCompanion
    Function({
  required String id,
  required String key,
  required String valueJson,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $UserPreferencesUpdateCompanionBuilder = UserPreferencesCompanion
    Function({
  Value<String> id,
  Value<String> key,
  Value<String> valueJson,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

class $UserPreferencesFilterComposer
    extends Composer<_$UserDatabase, UserPreferences> {
  $UserPreferencesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get valueJson => $composableBuilder(
      column: $table.valueJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));
}

class $UserPreferencesOrderingComposer
    extends Composer<_$UserDatabase, UserPreferences> {
  $UserPreferencesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get valueJson => $composableBuilder(
      column: $table.valueJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $UserPreferencesAnnotationComposer
    extends Composer<_$UserDatabase, UserPreferences> {
  $UserPreferencesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get valueJson =>
      $composableBuilder(column: $table.valueJson, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);
}

class $UserPreferencesTableManager extends RootTableManager<
    _$UserDatabase,
    UserPreferences,
    UserPreference,
    $UserPreferencesFilterComposer,
    $UserPreferencesOrderingComposer,
    $UserPreferencesAnnotationComposer,
    $UserPreferencesCreateCompanionBuilder,
    $UserPreferencesUpdateCompanionBuilder,
    (
      UserPreference,
      BaseReferences<_$UserDatabase, UserPreferences, UserPreference>
    ),
    UserPreference,
    PrefetchHooks Function()> {
  $UserPreferencesTableManager(_$UserDatabase db, UserPreferences table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UserPreferencesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UserPreferencesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UserPreferencesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> key = const Value.absent(),
            Value<String> valueJson = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UserPreferencesCompanion(
            id: id,
            key: key,
            valueJson: valueJson,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String key,
            required String valueJson,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              UserPreferencesCompanion.insert(
            id: id,
            key: key,
            valueJson: valueJson,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<UserPreferences, UserPreference>(table),
                    BaseReferences<_$UserDatabase, UserPreferences,
                        UserPreference>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $UserPreferencesProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    UserPreferences,
    UserPreference,
    $UserPreferencesFilterComposer,
    $UserPreferencesOrderingComposer,
    $UserPreferencesAnnotationComposer,
    $UserPreferencesCreateCompanionBuilder,
    $UserPreferencesUpdateCompanionBuilder,
    (
      UserPreference,
      BaseReferences<_$UserDatabase, UserPreferences, UserPreference>
    ),
    UserPreference,
    PrefetchHooks Function()>;
typedef $UserEntryCreateCompanionBuilder = UserEntryCompanion Function({
  required String id,
  required String lemma,
  required String foldedLemma,
  required String languageCode,
  required String partOfSpeech,
  required DateTime createdAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $UserEntryUpdateCompanionBuilder = UserEntryCompanion Function({
  Value<String> id,
  Value<String> lemma,
  Value<String> foldedLemma,
  Value<String> languageCode,
  Value<String> partOfSpeech,
  Value<DateTime> createdAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

class $UserEntryFilterComposer extends Composer<_$UserDatabase, UserEntry> {
  $UserEntryFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get partOfSpeech => $composableBuilder(
      column: $table.partOfSpeech, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));
}

class $UserEntryOrderingComposer extends Composer<_$UserDatabase, UserEntry> {
  $UserEntryOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get languageCode => $composableBuilder(
      column: $table.languageCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get partOfSpeech => $composableBuilder(
      column: $table.partOfSpeech,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $UserEntryAnnotationComposer extends Composer<_$UserDatabase, UserEntry> {
  $UserEntryAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get lemma =>
      $composableBuilder(column: $table.lemma, builder: (column) => column);

  GeneratedColumn<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => column);

  GeneratedColumn<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => column);

  GeneratedColumn<String> get partOfSpeech => $composableBuilder(
      column: $table.partOfSpeech, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);
}

class $UserEntryTableManager extends RootTableManager<
    _$UserDatabase,
    UserEntry,
    UserEntryData,
    $UserEntryFilterComposer,
    $UserEntryOrderingComposer,
    $UserEntryAnnotationComposer,
    $UserEntryCreateCompanionBuilder,
    $UserEntryUpdateCompanionBuilder,
    (UserEntryData, BaseReferences<_$UserDatabase, UserEntry, UserEntryData>),
    UserEntryData,
    PrefetchHooks Function()> {
  $UserEntryTableManager(_$UserDatabase db, UserEntry table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UserEntryFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UserEntryOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UserEntryAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> lemma = const Value.absent(),
            Value<String> foldedLemma = const Value.absent(),
            Value<String> languageCode = const Value.absent(),
            Value<String> partOfSpeech = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UserEntryCompanion(
            id: id,
            lemma: lemma,
            foldedLemma: foldedLemma,
            languageCode: languageCode,
            partOfSpeech: partOfSpeech,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String lemma,
            required String foldedLemma,
            required String languageCode,
            required String partOfSpeech,
            required DateTime createdAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              UserEntryCompanion.insert(
            id: id,
            lemma: lemma,
            foldedLemma: foldedLemma,
            languageCode: languageCode,
            partOfSpeech: partOfSpeech,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<UserEntry, UserEntryData>(table),
                    BaseReferences<_$UserDatabase, UserEntry, UserEntryData>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $UserEntryProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    UserEntry,
    UserEntryData,
    $UserEntryFilterComposer,
    $UserEntryOrderingComposer,
    $UserEntryAnnotationComposer,
    $UserEntryCreateCompanionBuilder,
    $UserEntryUpdateCompanionBuilder,
    (UserEntryData, BaseReferences<_$UserDatabase, UserEntry, UserEntryData>),
    UserEntryData,
    PrefetchHooks Function()>;
typedef $UserSenseCreateCompanionBuilder = UserSenseCompanion Function({
  required String id,
  required String lexemeId,
  Value<String?> hostHeadwordSnapshot,
  Value<String?> hostLanguageCode,
  required String definitionText,
  required String definitionLanguageCode,
  required int senseOrder,
  required DateTime createdAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $UserSenseUpdateCompanionBuilder = UserSenseCompanion Function({
  Value<String> id,
  Value<String> lexemeId,
  Value<String?> hostHeadwordSnapshot,
  Value<String?> hostLanguageCode,
  Value<String> definitionText,
  Value<String> definitionLanguageCode,
  Value<int> senseOrder,
  Value<DateTime> createdAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $UserSenseReferences
    extends BaseReferences<_$UserDatabase, UserSense, UserSenseData> {
  $UserSenseReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<UserExample, List<UserExampleData>>
      _userExampleRefsTable(_$UserDatabase db) =>
          MultiTypedResultKey.fromTable(db.userExample,
              aliasName: 'user_sense__id__user_example__word_sense_id');

  $UserExampleProcessedTableManager get userExampleRefs {
    final manager = $UserExampleTableManager($_db, $_db.userExample)
        .filter((f) => f.wordSenseId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_userExampleRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $UserSenseFilterComposer extends Composer<_$UserDatabase, UserSense> {
  $UserSenseFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lexemeId => $composableBuilder(
      column: $table.lexemeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hostHeadwordSnapshot => $composableBuilder(
      column: $table.hostHeadwordSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hostLanguageCode => $composableBuilder(
      column: $table.hostLanguageCode,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get definitionText => $composableBuilder(
      column: $table.definitionText,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get definitionLanguageCode => $composableBuilder(
      column: $table.definitionLanguageCode,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get senseOrder => $composableBuilder(
      column: $table.senseOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  Expression<bool> userExampleRefs(
      Expression<bool> Function($UserExampleFilterComposer f) f) {
    final $UserExampleFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.userExample,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $UserExampleFilterComposer(
              $db: $db,
              $table: $db.userExample,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $UserSenseOrderingComposer extends Composer<_$UserDatabase, UserSense> {
  $UserSenseOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lexemeId => $composableBuilder(
      column: $table.lexemeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hostHeadwordSnapshot => $composableBuilder(
      column: $table.hostHeadwordSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hostLanguageCode => $composableBuilder(
      column: $table.hostLanguageCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get definitionText => $composableBuilder(
      column: $table.definitionText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get definitionLanguageCode => $composableBuilder(
      column: $table.definitionLanguageCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get senseOrder => $composableBuilder(
      column: $table.senseOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $UserSenseAnnotationComposer extends Composer<_$UserDatabase, UserSense> {
  $UserSenseAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get lexemeId =>
      $composableBuilder(column: $table.lexemeId, builder: (column) => column);

  GeneratedColumn<String> get hostHeadwordSnapshot => $composableBuilder(
      column: $table.hostHeadwordSnapshot, builder: (column) => column);

  GeneratedColumn<String> get hostLanguageCode => $composableBuilder(
      column: $table.hostLanguageCode, builder: (column) => column);

  GeneratedColumn<String> get definitionText => $composableBuilder(
      column: $table.definitionText, builder: (column) => column);

  GeneratedColumn<String> get definitionLanguageCode => $composableBuilder(
      column: $table.definitionLanguageCode, builder: (column) => column);

  GeneratedColumn<int> get senseOrder => $composableBuilder(
      column: $table.senseOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  Expression<T> userExampleRefs<T extends Object>(
      Expression<T> Function($UserExampleAnnotationComposer a) f) {
    final $UserExampleAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.userExample,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $UserExampleAnnotationComposer(
              $db: $db,
              $table: $db.userExample,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $UserSenseTableManager extends RootTableManager<
    _$UserDatabase,
    UserSense,
    UserSenseData,
    $UserSenseFilterComposer,
    $UserSenseOrderingComposer,
    $UserSenseAnnotationComposer,
    $UserSenseCreateCompanionBuilder,
    $UserSenseUpdateCompanionBuilder,
    (UserSenseData, $UserSenseReferences),
    UserSenseData,
    PrefetchHooks Function({bool userExampleRefs})> {
  $UserSenseTableManager(_$UserDatabase db, UserSense table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UserSenseFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UserSenseOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UserSenseAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> lexemeId = const Value.absent(),
            Value<String?> hostHeadwordSnapshot = const Value.absent(),
            Value<String?> hostLanguageCode = const Value.absent(),
            Value<String> definitionText = const Value.absent(),
            Value<String> definitionLanguageCode = const Value.absent(),
            Value<int> senseOrder = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UserSenseCompanion(
            id: id,
            lexemeId: lexemeId,
            hostHeadwordSnapshot: hostHeadwordSnapshot,
            hostLanguageCode: hostLanguageCode,
            definitionText: definitionText,
            definitionLanguageCode: definitionLanguageCode,
            senseOrder: senseOrder,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String lexemeId,
            Value<String?> hostHeadwordSnapshot = const Value.absent(),
            Value<String?> hostLanguageCode = const Value.absent(),
            required String definitionText,
            required String definitionLanguageCode,
            required int senseOrder,
            required DateTime createdAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              UserSenseCompanion.insert(
            id: id,
            lexemeId: lexemeId,
            hostHeadwordSnapshot: hostHeadwordSnapshot,
            hostLanguageCode: hostLanguageCode,
            definitionText: definitionText,
            definitionLanguageCode: definitionLanguageCode,
            senseOrder: senseOrder,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<UserSense, UserSenseData>(table),
                    $UserSenseReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({userExampleRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (userExampleRefs) db.userExample],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (userExampleRefs)
                    await $_getPrefetchedDataByColumns<UserSenseData, UserSense,
                            UserExampleData, UserExample>(
                        currentTable: table,
                        referencedTable:
                            $UserSenseReferences._userExampleRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $UserSenseReferences(db, table, p0).userExampleRefs,
                        currentColumn: 'id',
                        referencedColumn: 'word_sense_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $UserSenseProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    UserSense,
    UserSenseData,
    $UserSenseFilterComposer,
    $UserSenseOrderingComposer,
    $UserSenseAnnotationComposer,
    $UserSenseCreateCompanionBuilder,
    $UserSenseUpdateCompanionBuilder,
    (UserSenseData, $UserSenseReferences),
    UserSenseData,
    PrefetchHooks Function({bool userExampleRefs})>;
typedef $UserTranslationCreateCompanionBuilder = UserTranslationCompanion
    Function({
  required String id,
  required String wordSenseId,
  required String targetText,
  required String foldedTargetText,
  required String targetLanguageCode,
  required DateTime createdAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $UserTranslationUpdateCompanionBuilder = UserTranslationCompanion
    Function({
  Value<String> id,
  Value<String> wordSenseId,
  Value<String> targetText,
  Value<String> foldedTargetText,
  Value<String> targetLanguageCode,
  Value<DateTime> createdAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

class $UserTranslationFilterComposer
    extends Composer<_$UserDatabase, UserTranslation> {
  $UserTranslationFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wordSenseId => $composableBuilder(
      column: $table.wordSenseId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get foldedTargetText => $composableBuilder(
      column: $table.foldedTargetText,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetLanguageCode => $composableBuilder(
      column: $table.targetLanguageCode,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));
}

class $UserTranslationOrderingComposer
    extends Composer<_$UserDatabase, UserTranslation> {
  $UserTranslationOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wordSenseId => $composableBuilder(
      column: $table.wordSenseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foldedTargetText => $composableBuilder(
      column: $table.foldedTargetText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetLanguageCode => $composableBuilder(
      column: $table.targetLanguageCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $UserTranslationAnnotationComposer
    extends Composer<_$UserDatabase, UserTranslation> {
  $UserTranslationAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wordSenseId => $composableBuilder(
      column: $table.wordSenseId, builder: (column) => column);

  GeneratedColumn<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => column);

  GeneratedColumn<String> get foldedTargetText => $composableBuilder(
      column: $table.foldedTargetText, builder: (column) => column);

  GeneratedColumn<String> get targetLanguageCode => $composableBuilder(
      column: $table.targetLanguageCode, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);
}

class $UserTranslationTableManager extends RootTableManager<
    _$UserDatabase,
    UserTranslation,
    UserTranslationData,
    $UserTranslationFilterComposer,
    $UserTranslationOrderingComposer,
    $UserTranslationAnnotationComposer,
    $UserTranslationCreateCompanionBuilder,
    $UserTranslationUpdateCompanionBuilder,
    (
      UserTranslationData,
      BaseReferences<_$UserDatabase, UserTranslation, UserTranslationData>
    ),
    UserTranslationData,
    PrefetchHooks Function()> {
  $UserTranslationTableManager(_$UserDatabase db, UserTranslation table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UserTranslationFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UserTranslationOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UserTranslationAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> wordSenseId = const Value.absent(),
            Value<String> targetText = const Value.absent(),
            Value<String> foldedTargetText = const Value.absent(),
            Value<String> targetLanguageCode = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UserTranslationCompanion(
            id: id,
            wordSenseId: wordSenseId,
            targetText: targetText,
            foldedTargetText: foldedTargetText,
            targetLanguageCode: targetLanguageCode,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String wordSenseId,
            required String targetText,
            required String foldedTargetText,
            required String targetLanguageCode,
            required DateTime createdAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              UserTranslationCompanion.insert(
            id: id,
            wordSenseId: wordSenseId,
            targetText: targetText,
            foldedTargetText: foldedTargetText,
            targetLanguageCode: targetLanguageCode,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<UserTranslation, UserTranslationData>(table),
                    BaseReferences<_$UserDatabase, UserTranslation,
                        UserTranslationData>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $UserTranslationProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    UserTranslation,
    UserTranslationData,
    $UserTranslationFilterComposer,
    $UserTranslationOrderingComposer,
    $UserTranslationAnnotationComposer,
    $UserTranslationCreateCompanionBuilder,
    $UserTranslationUpdateCompanionBuilder,
    (
      UserTranslationData,
      BaseReferences<_$UserDatabase, UserTranslation, UserTranslationData>
    ),
    UserTranslationData,
    PrefetchHooks Function()>;
typedef $UserExampleCreateCompanionBuilder = UserExampleCompanion Function({
  required String id,
  required String wordSenseId,
  required String sentenceText,
  required String languageCode,
  required DateTime createdAt,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $UserExampleUpdateCompanionBuilder = UserExampleCompanion Function({
  Value<String> id,
  Value<String> wordSenseId,
  Value<String> sentenceText,
  Value<String> languageCode,
  Value<DateTime> createdAt,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

final class $UserExampleReferences
    extends BaseReferences<_$UserDatabase, UserExample, UserExampleData> {
  $UserExampleReferences(super.$_db, super.$_table, super.$_typedResult);

  static UserSense _wordSenseIdTable(_$UserDatabase db) =>
      db.userSense.createAlias('user_example__word_sense_id__user_sense__id');

  $UserSenseProcessedTableManager get wordSenseId {
    final $_column = $_itemColumn<String>('word_sense_id')!;

    final manager = $UserSenseTableManager($_db, $_db.userSense)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_wordSenseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $UserExampleFilterComposer extends Composer<_$UserDatabase, UserExample> {
  $UserExampleFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sentenceText => $composableBuilder(
      column: $table.sentenceText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));

  $UserSenseFilterComposer get wordSenseId {
    final $UserSenseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.userSense,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $UserSenseFilterComposer(
              $db: $db,
              $table: $db.userSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $UserExampleOrderingComposer
    extends Composer<_$UserDatabase, UserExample> {
  $UserExampleOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sentenceText => $composableBuilder(
      column: $table.sentenceText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get languageCode => $composableBuilder(
      column: $table.languageCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));

  $UserSenseOrderingComposer get wordSenseId {
    final $UserSenseOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.userSense,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $UserSenseOrderingComposer(
              $db: $db,
              $table: $db.userSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $UserExampleAnnotationComposer
    extends Composer<_$UserDatabase, UserExample> {
  $UserExampleAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sentenceText => $composableBuilder(
      column: $table.sentenceText, builder: (column) => column);

  GeneratedColumn<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);

  $UserSenseAnnotationComposer get wordSenseId {
    final $UserSenseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.userSense,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $UserSenseAnnotationComposer(
              $db: $db,
              $table: $db.userSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $UserExampleTableManager extends RootTableManager<
    _$UserDatabase,
    UserExample,
    UserExampleData,
    $UserExampleFilterComposer,
    $UserExampleOrderingComposer,
    $UserExampleAnnotationComposer,
    $UserExampleCreateCompanionBuilder,
    $UserExampleUpdateCompanionBuilder,
    (UserExampleData, $UserExampleReferences),
    UserExampleData,
    PrefetchHooks Function({bool wordSenseId})> {
  $UserExampleTableManager(_$UserDatabase db, UserExample table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UserExampleFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UserExampleOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UserExampleAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> wordSenseId = const Value.absent(),
            Value<String> sentenceText = const Value.absent(),
            Value<String> languageCode = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UserExampleCompanion(
            id: id,
            wordSenseId: wordSenseId,
            sentenceText: sentenceText,
            languageCode: languageCode,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String wordSenseId,
            required String sentenceText,
            required String languageCode,
            required DateTime createdAt,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              UserExampleCompanion.insert(
            id: id,
            wordSenseId: wordSenseId,
            sentenceText: sentenceText,
            languageCode: languageCode,
            createdAt: createdAt,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<UserExample, UserExampleData>(table),
                    $UserExampleReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({wordSenseId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (wordSenseId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.wordSenseId,
                    referencedTable:
                        $UserExampleReferences._wordSenseIdTable(db),
                    referencedColumn:
                        $UserExampleReferences._wordSenseIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $UserExampleProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    UserExample,
    UserExampleData,
    $UserExampleFilterComposer,
    $UserExampleOrderingComposer,
    $UserExampleAnnotationComposer,
    $UserExampleCreateCompanionBuilder,
    $UserExampleUpdateCompanionBuilder,
    (UserExampleData, $UserExampleReferences),
    UserExampleData,
    PrefetchHooks Function({bool wordSenseId})>;
typedef $SkillProgressCreateCompanionBuilder = SkillProgressCompanion Function({
  required String id,
  required String skill,
  Value<String?> cefrLevel,
  required String progressJson,
  required DateTime lastModified,
  Value<int> rowid,
});
typedef $SkillProgressUpdateCompanionBuilder = SkillProgressCompanion Function({
  Value<String> id,
  Value<String> skill,
  Value<String?> cefrLevel,
  Value<String> progressJson,
  Value<DateTime> lastModified,
  Value<int> rowid,
});

class $SkillProgressFilterComposer
    extends Composer<_$UserDatabase, SkillProgress> {
  $SkillProgressFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get skill => $composableBuilder(
      column: $table.skill, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cefrLevel => $composableBuilder(
      column: $table.cefrLevel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get progressJson => $composableBuilder(
      column: $table.progressJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => ColumnFilters(column));
}

class $SkillProgressOrderingComposer
    extends Composer<_$UserDatabase, SkillProgress> {
  $SkillProgressOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get skill => $composableBuilder(
      column: $table.skill, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cefrLevel => $composableBuilder(
      column: $table.cefrLevel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get progressJson => $composableBuilder(
      column: $table.progressJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified,
      builder: (column) => ColumnOrderings(column));
}

class $SkillProgressAnnotationComposer
    extends Composer<_$UserDatabase, SkillProgress> {
  $SkillProgressAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get skill =>
      $composableBuilder(column: $table.skill, builder: (column) => column);

  GeneratedColumn<String> get cefrLevel =>
      $composableBuilder(column: $table.cefrLevel, builder: (column) => column);

  GeneratedColumn<String> get progressJson => $composableBuilder(
      column: $table.progressJson, builder: (column) => column);

  GeneratedColumn<DateTime> get lastModified => $composableBuilder(
      column: $table.lastModified, builder: (column) => column);
}

class $SkillProgressTableManager extends RootTableManager<
    _$UserDatabase,
    SkillProgress,
    SkillProgressData,
    $SkillProgressFilterComposer,
    $SkillProgressOrderingComposer,
    $SkillProgressAnnotationComposer,
    $SkillProgressCreateCompanionBuilder,
    $SkillProgressUpdateCompanionBuilder,
    (
      SkillProgressData,
      BaseReferences<_$UserDatabase, SkillProgress, SkillProgressData>
    ),
    SkillProgressData,
    PrefetchHooks Function()> {
  $SkillProgressTableManager(_$UserDatabase db, SkillProgress table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SkillProgressFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SkillProgressOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SkillProgressAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> skill = const Value.absent(),
            Value<String?> cefrLevel = const Value.absent(),
            Value<String> progressJson = const Value.absent(),
            Value<DateTime> lastModified = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SkillProgressCompanion(
            id: id,
            skill: skill,
            cefrLevel: cefrLevel,
            progressJson: progressJson,
            lastModified: lastModified,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String skill,
            Value<String?> cefrLevel = const Value.absent(),
            required String progressJson,
            required DateTime lastModified,
            Value<int> rowid = const Value.absent(),
          }) =>
              SkillProgressCompanion.insert(
            id: id,
            skill: skill,
            cefrLevel: cefrLevel,
            progressJson: progressJson,
            lastModified: lastModified,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<SkillProgress, SkillProgressData>(table),
                    BaseReferences<_$UserDatabase, SkillProgress,
                        SkillProgressData>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $SkillProgressProcessedTableManager = ProcessedTableManager<
    _$UserDatabase,
    SkillProgress,
    SkillProgressData,
    $SkillProgressFilterComposer,
    $SkillProgressOrderingComposer,
    $SkillProgressAnnotationComposer,
    $SkillProgressCreateCompanionBuilder,
    $SkillProgressUpdateCompanionBuilder,
    (
      SkillProgressData,
      BaseReferences<_$UserDatabase, SkillProgress, SkillProgressData>
    ),
    SkillProgressData,
    PrefetchHooks Function()>;

class $UserDatabaseManager {
  final _$UserDatabase _db;
  $UserDatabaseManager(this._db);
  $SavedVocabularyItemsTableManager get savedVocabularyItems =>
      $SavedVocabularyItemsTableManager(_db, _db.savedVocabularyItems);
  $CollectionsTableManager get collections =>
      $CollectionsTableManager(_db, _db.collections);
  $CollectionMembershipsTableManager get collectionMemberships =>
      $CollectionMembershipsTableManager(_db, _db.collectionMemberships);
  $TagsTableManager get tags => $TagsTableManager(_db, _db.tags);
  $NotesTableManager get notes => $NotesTableManager(_db, _db.notes);
  $FlashcardsTableManager get flashcards =>
      $FlashcardsTableManager(_db, _db.flashcards);
  $ReviewHistoryTableManager get reviewHistory =>
      $ReviewHistoryTableManager(_db, _db.reviewHistory);
  $ReviewSessionsTableManager get reviewSessions =>
      $ReviewSessionsTableManager(_db, _db.reviewSessions);
  $LookupHistoryEntriesTableManager get lookupHistoryEntries =>
      $LookupHistoryEntriesTableManager(_db, _db.lookupHistoryEntries);
  $ConsentGrantsTableManager get consentGrants =>
      $ConsentGrantsTableManager(_db, _db.consentGrants);
  $UserPreferencesTableManager get userPreferences =>
      $UserPreferencesTableManager(_db, _db.userPreferences);
  $UserEntryTableManager get userEntry =>
      $UserEntryTableManager(_db, _db.userEntry);
  $UserSenseTableManager get userSense =>
      $UserSenseTableManager(_db, _db.userSense);
  $UserTranslationTableManager get userTranslation =>
      $UserTranslationTableManager(_db, _db.userTranslation);
  $UserExampleTableManager get userExample =>
      $UserExampleTableManager(_db, _db.userExample);
  $SkillProgressTableManager get skillProgress =>
      $SkillProgressTableManager(_db, _db.skillProgress);
}
