// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'knowledge_database.dart';

// ignore_for_file: type=lint
class Language extends Table with TableInfo<Language, LanguageData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Language(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
      'code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [code, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'language';
  @override
  VerificationContext validateIntegrity(Insertable<LanguageData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(
          _codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  LanguageData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LanguageData(
      code: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
    );
  }

  @override
  Language createAlias(String alias) {
    return Language(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LanguageData extends DataClass implements Insertable<LanguageData> {
  final String code;
  final String name;
  const LanguageData({required this.code, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    return map;
  }

  LanguageCompanion toCompanion(bool nullToAbsent) {
    return LanguageCompanion(
      code: Value(code),
      name: Value(name),
    );
  }

  factory LanguageData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LanguageData(
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
    };
  }

  LanguageData copyWith({String? code, String? name}) => LanguageData(
        code: code ?? this.code,
        name: name ?? this.name,
      );
  LanguageData copyWithCompanion(LanguageCompanion data) {
    return LanguageData(
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LanguageData(')
          ..write('code: $code, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(code, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LanguageData &&
          other.code == this.code &&
          other.name == this.name);
}

class LanguageCompanion extends UpdateCompanion<LanguageData> {
  final Value<String> code;
  final Value<String> name;
  final Value<int> rowid;
  const LanguageCompanion({
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LanguageCompanion.insert({
    required String code,
    required String name,
    this.rowid = const Value.absent(),
  })  : code = Value(code),
        name = Value(name);
  static Insertable<LanguageData> custom({
    Expression<String>? code,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LanguageCompanion copyWith(
      {Value<String>? code, Value<String>? name, Value<int>? rowid}) {
    return LanguageCompanion(
      code: code ?? this.code,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LanguageCompanion(')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SourceRecord extends Table
    with TableInfo<SourceRecord, SourceRecordData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SourceRecord(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _sourceNameMeta =
      const VerificationMeta('sourceName');
  late final GeneratedColumn<String> sourceName = GeneratedColumn<String>(
      'source_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _licenseIdMeta =
      const VerificationMeta('licenseId');
  late final GeneratedColumn<String> licenseId = GeneratedColumn<String>(
      'license_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _attributionTextMeta =
      const VerificationMeta('attributionText');
  late final GeneratedColumn<String> attributionText = GeneratedColumn<String>(
      'attribution_text', aliasedName, false,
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
  static const VerificationMeta _importTimestampMeta =
      const VerificationMeta('importTimestamp');
  late final GeneratedColumn<int> importTimestamp = GeneratedColumn<int>(
      'import_timestamp', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _datasetVersionMeta =
      const VerificationMeta('datasetVersion');
  late final GeneratedColumn<String> datasetVersion = GeneratedColumn<String>(
      'dataset_version', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _verificationStatusMeta =
      const VerificationMeta('verificationStatus');
  late final GeneratedColumn<String> verificationStatus =
      GeneratedColumn<String>('verification_status', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL');
  static const VerificationMeta _contentOriginMeta =
      const VerificationMeta('contentOrigin');
  late final GeneratedColumn<String> contentOrigin = GeneratedColumn<String>(
      'content_origin', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _updateHistoryMeta =
      const VerificationMeta('updateHistory');
  late final GeneratedColumn<String> updateHistory = GeneratedColumn<String>(
      'update_history', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NOT NULL DEFAULT \'[]\'',
      defaultValue: const CustomExpression('\'[]\''));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        sourceName,
        licenseId,
        attributionText,
        languageCode,
        importTimestamp,
        datasetVersion,
        verificationStatus,
        contentOrigin,
        updateHistory
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'source_record';
  @override
  VerificationContext validateIntegrity(Insertable<SourceRecordData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_name')) {
      context.handle(
          _sourceNameMeta,
          sourceName.isAcceptableOrUnknown(
              data['source_name']!, _sourceNameMeta));
    } else if (isInserting) {
      context.missing(_sourceNameMeta);
    }
    if (data.containsKey('license_id')) {
      context.handle(_licenseIdMeta,
          licenseId.isAcceptableOrUnknown(data['license_id']!, _licenseIdMeta));
    } else if (isInserting) {
      context.missing(_licenseIdMeta);
    }
    if (data.containsKey('attribution_text')) {
      context.handle(
          _attributionTextMeta,
          attributionText.isAcceptableOrUnknown(
              data['attribution_text']!, _attributionTextMeta));
    } else if (isInserting) {
      context.missing(_attributionTextMeta);
    }
    if (data.containsKey('language_code')) {
      context.handle(
          _languageCodeMeta,
          languageCode.isAcceptableOrUnknown(
              data['language_code']!, _languageCodeMeta));
    } else if (isInserting) {
      context.missing(_languageCodeMeta);
    }
    if (data.containsKey('import_timestamp')) {
      context.handle(
          _importTimestampMeta,
          importTimestamp.isAcceptableOrUnknown(
              data['import_timestamp']!, _importTimestampMeta));
    } else if (isInserting) {
      context.missing(_importTimestampMeta);
    }
    if (data.containsKey('dataset_version')) {
      context.handle(
          _datasetVersionMeta,
          datasetVersion.isAcceptableOrUnknown(
              data['dataset_version']!, _datasetVersionMeta));
    } else if (isInserting) {
      context.missing(_datasetVersionMeta);
    }
    if (data.containsKey('verification_status')) {
      context.handle(
          _verificationStatusMeta,
          verificationStatus.isAcceptableOrUnknown(
              data['verification_status']!, _verificationStatusMeta));
    } else if (isInserting) {
      context.missing(_verificationStatusMeta);
    }
    if (data.containsKey('content_origin')) {
      context.handle(
          _contentOriginMeta,
          contentOrigin.isAcceptableOrUnknown(
              data['content_origin']!, _contentOriginMeta));
    } else if (isInserting) {
      context.missing(_contentOriginMeta);
    }
    if (data.containsKey('update_history')) {
      context.handle(
          _updateHistoryMeta,
          updateHistory.isAcceptableOrUnknown(
              data['update_history']!, _updateHistoryMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SourceRecordData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SourceRecordData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      sourceName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source_name'])!,
      licenseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}license_id'])!,
      attributionText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}attribution_text'])!,
      languageCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language_code'])!,
      importTimestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}import_timestamp'])!,
      datasetVersion: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}dataset_version'])!,
      verificationStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}verification_status'])!,
      contentOrigin: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}content_origin'])!,
      updateHistory: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}update_history'])!,
    );
  }

  @override
  SourceRecord createAlias(String alias) {
    return SourceRecord(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class SourceRecordData extends DataClass
    implements Insertable<SourceRecordData> {
  final String id;
  final String sourceName;
  final String licenseId;
  final String attributionText;
  final String languageCode;
  final int importTimestamp;
  final String datasetVersion;
  final String verificationStatus;
  final String contentOrigin;

  /// JSON list of {datasetVersion, changeSummary, timestamp}
  final String updateHistory;
  const SourceRecordData(
      {required this.id,
      required this.sourceName,
      required this.licenseId,
      required this.attributionText,
      required this.languageCode,
      required this.importTimestamp,
      required this.datasetVersion,
      required this.verificationStatus,
      required this.contentOrigin,
      required this.updateHistory});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source_name'] = Variable<String>(sourceName);
    map['license_id'] = Variable<String>(licenseId);
    map['attribution_text'] = Variable<String>(attributionText);
    map['language_code'] = Variable<String>(languageCode);
    map['import_timestamp'] = Variable<int>(importTimestamp);
    map['dataset_version'] = Variable<String>(datasetVersion);
    map['verification_status'] = Variable<String>(verificationStatus);
    map['content_origin'] = Variable<String>(contentOrigin);
    map['update_history'] = Variable<String>(updateHistory);
    return map;
  }

  SourceRecordCompanion toCompanion(bool nullToAbsent) {
    return SourceRecordCompanion(
      id: Value(id),
      sourceName: Value(sourceName),
      licenseId: Value(licenseId),
      attributionText: Value(attributionText),
      languageCode: Value(languageCode),
      importTimestamp: Value(importTimestamp),
      datasetVersion: Value(datasetVersion),
      verificationStatus: Value(verificationStatus),
      contentOrigin: Value(contentOrigin),
      updateHistory: Value(updateHistory),
    );
  }

  factory SourceRecordData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SourceRecordData(
      id: serializer.fromJson<String>(json['id']),
      sourceName: serializer.fromJson<String>(json['source_name']),
      licenseId: serializer.fromJson<String>(json['license_id']),
      attributionText: serializer.fromJson<String>(json['attribution_text']),
      languageCode: serializer.fromJson<String>(json['language_code']),
      importTimestamp: serializer.fromJson<int>(json['import_timestamp']),
      datasetVersion: serializer.fromJson<String>(json['dataset_version']),
      verificationStatus:
          serializer.fromJson<String>(json['verification_status']),
      contentOrigin: serializer.fromJson<String>(json['content_origin']),
      updateHistory: serializer.fromJson<String>(json['update_history']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'source_name': serializer.toJson<String>(sourceName),
      'license_id': serializer.toJson<String>(licenseId),
      'attribution_text': serializer.toJson<String>(attributionText),
      'language_code': serializer.toJson<String>(languageCode),
      'import_timestamp': serializer.toJson<int>(importTimestamp),
      'dataset_version': serializer.toJson<String>(datasetVersion),
      'verification_status': serializer.toJson<String>(verificationStatus),
      'content_origin': serializer.toJson<String>(contentOrigin),
      'update_history': serializer.toJson<String>(updateHistory),
    };
  }

  SourceRecordData copyWith(
          {String? id,
          String? sourceName,
          String? licenseId,
          String? attributionText,
          String? languageCode,
          int? importTimestamp,
          String? datasetVersion,
          String? verificationStatus,
          String? contentOrigin,
          String? updateHistory}) =>
      SourceRecordData(
        id: id ?? this.id,
        sourceName: sourceName ?? this.sourceName,
        licenseId: licenseId ?? this.licenseId,
        attributionText: attributionText ?? this.attributionText,
        languageCode: languageCode ?? this.languageCode,
        importTimestamp: importTimestamp ?? this.importTimestamp,
        datasetVersion: datasetVersion ?? this.datasetVersion,
        verificationStatus: verificationStatus ?? this.verificationStatus,
        contentOrigin: contentOrigin ?? this.contentOrigin,
        updateHistory: updateHistory ?? this.updateHistory,
      );
  SourceRecordData copyWithCompanion(SourceRecordCompanion data) {
    return SourceRecordData(
      id: data.id.present ? data.id.value : this.id,
      sourceName:
          data.sourceName.present ? data.sourceName.value : this.sourceName,
      licenseId: data.licenseId.present ? data.licenseId.value : this.licenseId,
      attributionText: data.attributionText.present
          ? data.attributionText.value
          : this.attributionText,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      importTimestamp: data.importTimestamp.present
          ? data.importTimestamp.value
          : this.importTimestamp,
      datasetVersion: data.datasetVersion.present
          ? data.datasetVersion.value
          : this.datasetVersion,
      verificationStatus: data.verificationStatus.present
          ? data.verificationStatus.value
          : this.verificationStatus,
      contentOrigin: data.contentOrigin.present
          ? data.contentOrigin.value
          : this.contentOrigin,
      updateHistory: data.updateHistory.present
          ? data.updateHistory.value
          : this.updateHistory,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SourceRecordData(')
          ..write('id: $id, ')
          ..write('sourceName: $sourceName, ')
          ..write('licenseId: $licenseId, ')
          ..write('attributionText: $attributionText, ')
          ..write('languageCode: $languageCode, ')
          ..write('importTimestamp: $importTimestamp, ')
          ..write('datasetVersion: $datasetVersion, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('contentOrigin: $contentOrigin, ')
          ..write('updateHistory: $updateHistory')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      sourceName,
      licenseId,
      attributionText,
      languageCode,
      importTimestamp,
      datasetVersion,
      verificationStatus,
      contentOrigin,
      updateHistory);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SourceRecordData &&
          other.id == this.id &&
          other.sourceName == this.sourceName &&
          other.licenseId == this.licenseId &&
          other.attributionText == this.attributionText &&
          other.languageCode == this.languageCode &&
          other.importTimestamp == this.importTimestamp &&
          other.datasetVersion == this.datasetVersion &&
          other.verificationStatus == this.verificationStatus &&
          other.contentOrigin == this.contentOrigin &&
          other.updateHistory == this.updateHistory);
}

class SourceRecordCompanion extends UpdateCompanion<SourceRecordData> {
  final Value<String> id;
  final Value<String> sourceName;
  final Value<String> licenseId;
  final Value<String> attributionText;
  final Value<String> languageCode;
  final Value<int> importTimestamp;
  final Value<String> datasetVersion;
  final Value<String> verificationStatus;
  final Value<String> contentOrigin;
  final Value<String> updateHistory;
  final Value<int> rowid;
  const SourceRecordCompanion({
    this.id = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.licenseId = const Value.absent(),
    this.attributionText = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.importTimestamp = const Value.absent(),
    this.datasetVersion = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.contentOrigin = const Value.absent(),
    this.updateHistory = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SourceRecordCompanion.insert({
    required String id,
    required String sourceName,
    required String licenseId,
    required String attributionText,
    required String languageCode,
    required int importTimestamp,
    required String datasetVersion,
    required String verificationStatus,
    required String contentOrigin,
    this.updateHistory = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        sourceName = Value(sourceName),
        licenseId = Value(licenseId),
        attributionText = Value(attributionText),
        languageCode = Value(languageCode),
        importTimestamp = Value(importTimestamp),
        datasetVersion = Value(datasetVersion),
        verificationStatus = Value(verificationStatus),
        contentOrigin = Value(contentOrigin);
  static Insertable<SourceRecordData> custom({
    Expression<String>? id,
    Expression<String>? sourceName,
    Expression<String>? licenseId,
    Expression<String>? attributionText,
    Expression<String>? languageCode,
    Expression<int>? importTimestamp,
    Expression<String>? datasetVersion,
    Expression<String>? verificationStatus,
    Expression<String>? contentOrigin,
    Expression<String>? updateHistory,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceName != null) 'source_name': sourceName,
      if (licenseId != null) 'license_id': licenseId,
      if (attributionText != null) 'attribution_text': attributionText,
      if (languageCode != null) 'language_code': languageCode,
      if (importTimestamp != null) 'import_timestamp': importTimestamp,
      if (datasetVersion != null) 'dataset_version': datasetVersion,
      if (verificationStatus != null) 'verification_status': verificationStatus,
      if (contentOrigin != null) 'content_origin': contentOrigin,
      if (updateHistory != null) 'update_history': updateHistory,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SourceRecordCompanion copyWith(
      {Value<String>? id,
      Value<String>? sourceName,
      Value<String>? licenseId,
      Value<String>? attributionText,
      Value<String>? languageCode,
      Value<int>? importTimestamp,
      Value<String>? datasetVersion,
      Value<String>? verificationStatus,
      Value<String>? contentOrigin,
      Value<String>? updateHistory,
      Value<int>? rowid}) {
    return SourceRecordCompanion(
      id: id ?? this.id,
      sourceName: sourceName ?? this.sourceName,
      licenseId: licenseId ?? this.licenseId,
      attributionText: attributionText ?? this.attributionText,
      languageCode: languageCode ?? this.languageCode,
      importTimestamp: importTimestamp ?? this.importTimestamp,
      datasetVersion: datasetVersion ?? this.datasetVersion,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      contentOrigin: contentOrigin ?? this.contentOrigin,
      updateHistory: updateHistory ?? this.updateHistory,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceName.present) {
      map['source_name'] = Variable<String>(sourceName.value);
    }
    if (licenseId.present) {
      map['license_id'] = Variable<String>(licenseId.value);
    }
    if (attributionText.present) {
      map['attribution_text'] = Variable<String>(attributionText.value);
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (importTimestamp.present) {
      map['import_timestamp'] = Variable<int>(importTimestamp.value);
    }
    if (datasetVersion.present) {
      map['dataset_version'] = Variable<String>(datasetVersion.value);
    }
    if (verificationStatus.present) {
      map['verification_status'] = Variable<String>(verificationStatus.value);
    }
    if (contentOrigin.present) {
      map['content_origin'] = Variable<String>(contentOrigin.value);
    }
    if (updateHistory.present) {
      map['update_history'] = Variable<String>(updateHistory.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SourceRecordCompanion(')
          ..write('id: $id, ')
          ..write('sourceName: $sourceName, ')
          ..write('licenseId: $licenseId, ')
          ..write('attributionText: $attributionText, ')
          ..write('languageCode: $languageCode, ')
          ..write('importTimestamp: $importTimestamp, ')
          ..write('datasetVersion: $datasetVersion, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('contentOrigin: $contentOrigin, ')
          ..write('updateHistory: $updateHistory, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Lexeme extends Table with TableInfo<Lexeme, LexemeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Lexeme(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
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
      $customConstraints: 'NOT NULL REFERENCES language(code)');
  static const VerificationMeta _partOfSpeechMeta =
      const VerificationMeta('partOfSpeech');
  late final GeneratedColumn<String> partOfSpeech = GeneratedColumn<String>(
      'part_of_speech', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: '');
  static const VerificationMeta _sourceRecordIdMeta =
      const VerificationMeta('sourceRecordId');
  late final GeneratedColumn<String> sourceRecordId = GeneratedColumn<String>(
      'source_record_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES source_record(id)');
  @override
  List<GeneratedColumn> get $columns => [
        stableId,
        lemma,
        foldedLemma,
        languageCode,
        partOfSpeech,
        sourceRecordId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lexeme';
  @override
  VerificationContext validateIntegrity(Insertable<LexemeData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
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
    }
    if (data.containsKey('source_record_id')) {
      context.handle(
          _sourceRecordIdMeta,
          sourceRecordId.isAcceptableOrUnknown(
              data['source_record_id']!, _sourceRecordIdMeta));
    } else if (isInserting) {
      context.missing(_sourceRecordIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stableId};
  @override
  LexemeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LexemeData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      lemma: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lemma'])!,
      foldedLemma: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}folded_lemma'])!,
      languageCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language_code'])!,
      partOfSpeech: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}part_of_speech']),
      sourceRecordId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_record_id'])!,
    );
  }

  @override
  Lexeme createAlias(String alias) {
    return Lexeme(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LexemeData extends DataClass implements Insertable<LexemeData> {
  final String stableId;
  final String lemma;
  final String foldedLemma;
  final String languageCode;
  final String? partOfSpeech;
  final String sourceRecordId;
  const LexemeData(
      {required this.stableId,
      required this.lemma,
      required this.foldedLemma,
      required this.languageCode,
      this.partOfSpeech,
      required this.sourceRecordId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['lemma'] = Variable<String>(lemma);
    map['folded_lemma'] = Variable<String>(foldedLemma);
    map['language_code'] = Variable<String>(languageCode);
    if (!nullToAbsent || partOfSpeech != null) {
      map['part_of_speech'] = Variable<String>(partOfSpeech);
    }
    map['source_record_id'] = Variable<String>(sourceRecordId);
    return map;
  }

  LexemeCompanion toCompanion(bool nullToAbsent) {
    return LexemeCompanion(
      stableId: Value(stableId),
      lemma: Value(lemma),
      foldedLemma: Value(foldedLemma),
      languageCode: Value(languageCode),
      partOfSpeech: partOfSpeech == null && nullToAbsent
          ? const Value.absent()
          : Value(partOfSpeech),
      sourceRecordId: Value(sourceRecordId),
    );
  }

  factory LexemeData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LexemeData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      lemma: serializer.fromJson<String>(json['lemma']),
      foldedLemma: serializer.fromJson<String>(json['folded_lemma']),
      languageCode: serializer.fromJson<String>(json['language_code']),
      partOfSpeech: serializer.fromJson<String?>(json['part_of_speech']),
      sourceRecordId: serializer.fromJson<String>(json['source_record_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'lemma': serializer.toJson<String>(lemma),
      'folded_lemma': serializer.toJson<String>(foldedLemma),
      'language_code': serializer.toJson<String>(languageCode),
      'part_of_speech': serializer.toJson<String?>(partOfSpeech),
      'source_record_id': serializer.toJson<String>(sourceRecordId),
    };
  }

  LexemeData copyWith(
          {String? stableId,
          String? lemma,
          String? foldedLemma,
          String? languageCode,
          Value<String?> partOfSpeech = const Value.absent(),
          String? sourceRecordId}) =>
      LexemeData(
        stableId: stableId ?? this.stableId,
        lemma: lemma ?? this.lemma,
        foldedLemma: foldedLemma ?? this.foldedLemma,
        languageCode: languageCode ?? this.languageCode,
        partOfSpeech:
            partOfSpeech.present ? partOfSpeech.value : this.partOfSpeech,
        sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      );
  LexemeData copyWithCompanion(LexemeCompanion data) {
    return LexemeData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      lemma: data.lemma.present ? data.lemma.value : this.lemma,
      foldedLemma:
          data.foldedLemma.present ? data.foldedLemma.value : this.foldedLemma,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      partOfSpeech: data.partOfSpeech.present
          ? data.partOfSpeech.value
          : this.partOfSpeech,
      sourceRecordId: data.sourceRecordId.present
          ? data.sourceRecordId.value
          : this.sourceRecordId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LexemeData(')
          ..write('stableId: $stableId, ')
          ..write('lemma: $lemma, ')
          ..write('foldedLemma: $foldedLemma, ')
          ..write('languageCode: $languageCode, ')
          ..write('partOfSpeech: $partOfSpeech, ')
          ..write('sourceRecordId: $sourceRecordId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      stableId, lemma, foldedLemma, languageCode, partOfSpeech, sourceRecordId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LexemeData &&
          other.stableId == this.stableId &&
          other.lemma == this.lemma &&
          other.foldedLemma == this.foldedLemma &&
          other.languageCode == this.languageCode &&
          other.partOfSpeech == this.partOfSpeech &&
          other.sourceRecordId == this.sourceRecordId);
}

class LexemeCompanion extends UpdateCompanion<LexemeData> {
  final Value<String> stableId;
  final Value<String> lemma;
  final Value<String> foldedLemma;
  final Value<String> languageCode;
  final Value<String?> partOfSpeech;
  final Value<String> sourceRecordId;
  final Value<int> rowid;
  const LexemeCompanion({
    this.stableId = const Value.absent(),
    this.lemma = const Value.absent(),
    this.foldedLemma = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.partOfSpeech = const Value.absent(),
    this.sourceRecordId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LexemeCompanion.insert({
    required String stableId,
    required String lemma,
    required String foldedLemma,
    required String languageCode,
    this.partOfSpeech = const Value.absent(),
    required String sourceRecordId,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        lemma = Value(lemma),
        foldedLemma = Value(foldedLemma),
        languageCode = Value(languageCode),
        sourceRecordId = Value(sourceRecordId);
  static Insertable<LexemeData> custom({
    Expression<String>? stableId,
    Expression<String>? lemma,
    Expression<String>? foldedLemma,
    Expression<String>? languageCode,
    Expression<String>? partOfSpeech,
    Expression<String>? sourceRecordId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (lemma != null) 'lemma': lemma,
      if (foldedLemma != null) 'folded_lemma': foldedLemma,
      if (languageCode != null) 'language_code': languageCode,
      if (partOfSpeech != null) 'part_of_speech': partOfSpeech,
      if (sourceRecordId != null) 'source_record_id': sourceRecordId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LexemeCompanion copyWith(
      {Value<String>? stableId,
      Value<String>? lemma,
      Value<String>? foldedLemma,
      Value<String>? languageCode,
      Value<String?>? partOfSpeech,
      Value<String>? sourceRecordId,
      Value<int>? rowid}) {
    return LexemeCompanion(
      stableId: stableId ?? this.stableId,
      lemma: lemma ?? this.lemma,
      foldedLemma: foldedLemma ?? this.foldedLemma,
      languageCode: languageCode ?? this.languageCode,
      partOfSpeech: partOfSpeech ?? this.partOfSpeech,
      sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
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
    if (sourceRecordId.present) {
      map['source_record_id'] = Variable<String>(sourceRecordId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LexemeCompanion(')
          ..write('stableId: $stableId, ')
          ..write('lemma: $lemma, ')
          ..write('foldedLemma: $foldedLemma, ')
          ..write('languageCode: $languageCode, ')
          ..write('partOfSpeech: $partOfSpeech, ')
          ..write('sourceRecordId: $sourceRecordId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LexemeForm extends Table with TableInfo<LexemeForm, LexemeFormData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LexemeForm(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _lexemeIdMeta =
      const VerificationMeta('lexemeId');
  late final GeneratedColumn<String> lexemeId = GeneratedColumn<String>(
      'lexeme_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES lexeme(stable_id)');
  static const VerificationMeta _formTextMeta =
      const VerificationMeta('formText');
  late final GeneratedColumn<String> formText = GeneratedColumn<String>(
      'form_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [stableId, lexemeId, formText, kind];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lexeme_form';
  @override
  VerificationContext validateIntegrity(Insertable<LexemeFormData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('lexeme_id')) {
      context.handle(_lexemeIdMeta,
          lexemeId.isAcceptableOrUnknown(data['lexeme_id']!, _lexemeIdMeta));
    } else if (isInserting) {
      context.missing(_lexemeIdMeta);
    }
    if (data.containsKey('form_text')) {
      context.handle(_formTextMeta,
          formText.isAcceptableOrUnknown(data['form_text']!, _formTextMeta));
    } else if (isInserting) {
      context.missing(_formTextMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stableId};
  @override
  LexemeFormData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LexemeFormData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      lexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_id'])!,
      formText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}form_text'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
    );
  }

  @override
  LexemeForm createAlias(String alias) {
    return LexemeForm(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LexemeFormData extends DataClass implements Insertable<LexemeFormData> {
  final String stableId;
  final String lexemeId;
  final String formText;
  final String kind;
  const LexemeFormData(
      {required this.stableId,
      required this.lexemeId,
      required this.formText,
      required this.kind});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['lexeme_id'] = Variable<String>(lexemeId);
    map['form_text'] = Variable<String>(formText);
    map['kind'] = Variable<String>(kind);
    return map;
  }

  LexemeFormCompanion toCompanion(bool nullToAbsent) {
    return LexemeFormCompanion(
      stableId: Value(stableId),
      lexemeId: Value(lexemeId),
      formText: Value(formText),
      kind: Value(kind),
    );
  }

  factory LexemeFormData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LexemeFormData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      lexemeId: serializer.fromJson<String>(json['lexeme_id']),
      formText: serializer.fromJson<String>(json['form_text']),
      kind: serializer.fromJson<String>(json['kind']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'lexeme_id': serializer.toJson<String>(lexemeId),
      'form_text': serializer.toJson<String>(formText),
      'kind': serializer.toJson<String>(kind),
    };
  }

  LexemeFormData copyWith(
          {String? stableId,
          String? lexemeId,
          String? formText,
          String? kind}) =>
      LexemeFormData(
        stableId: stableId ?? this.stableId,
        lexemeId: lexemeId ?? this.lexemeId,
        formText: formText ?? this.formText,
        kind: kind ?? this.kind,
      );
  LexemeFormData copyWithCompanion(LexemeFormCompanion data) {
    return LexemeFormData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      lexemeId: data.lexemeId.present ? data.lexemeId.value : this.lexemeId,
      formText: data.formText.present ? data.formText.value : this.formText,
      kind: data.kind.present ? data.kind.value : this.kind,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LexemeFormData(')
          ..write('stableId: $stableId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('formText: $formText, ')
          ..write('kind: $kind')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, lexemeId, formText, kind);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LexemeFormData &&
          other.stableId == this.stableId &&
          other.lexemeId == this.lexemeId &&
          other.formText == this.formText &&
          other.kind == this.kind);
}

class LexemeFormCompanion extends UpdateCompanion<LexemeFormData> {
  final Value<String> stableId;
  final Value<String> lexemeId;
  final Value<String> formText;
  final Value<String> kind;
  final Value<int> rowid;
  const LexemeFormCompanion({
    this.stableId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.formText = const Value.absent(),
    this.kind = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LexemeFormCompanion.insert({
    required String stableId,
    required String lexemeId,
    required String formText,
    required String kind,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        lexemeId = Value(lexemeId),
        formText = Value(formText),
        kind = Value(kind);
  static Insertable<LexemeFormData> custom({
    Expression<String>? stableId,
    Expression<String>? lexemeId,
    Expression<String>? formText,
    Expression<String>? kind,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (lexemeId != null) 'lexeme_id': lexemeId,
      if (formText != null) 'form_text': formText,
      if (kind != null) 'kind': kind,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LexemeFormCompanion copyWith(
      {Value<String>? stableId,
      Value<String>? lexemeId,
      Value<String>? formText,
      Value<String>? kind,
      Value<int>? rowid}) {
    return LexemeFormCompanion(
      stableId: stableId ?? this.stableId,
      lexemeId: lexemeId ?? this.lexemeId,
      formText: formText ?? this.formText,
      kind: kind ?? this.kind,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (lexemeId.present) {
      map['lexeme_id'] = Variable<String>(lexemeId.value);
    }
    if (formText.present) {
      map['form_text'] = Variable<String>(formText.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LexemeFormCompanion(')
          ..write('stableId: $stableId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('formText: $formText, ')
          ..write('kind: $kind, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WordSense extends Table with TableInfo<WordSense, WordSenseData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WordSense(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _lexemeIdMeta =
      const VerificationMeta('lexemeId');
  late final GeneratedColumn<String> lexemeId = GeneratedColumn<String>(
      'lexeme_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES lexeme(stable_id)');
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
          $customConstraints: 'NOT NULL REFERENCES language(code)');
  static const VerificationMeta _senseOrderMeta =
      const VerificationMeta('senseOrder');
  late final GeneratedColumn<int> senseOrder = GeneratedColumn<int>(
      'sense_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _sourceRecordIdMeta =
      const VerificationMeta('sourceRecordId');
  late final GeneratedColumn<String> sourceRecordId = GeneratedColumn<String>(
      'source_record_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES source_record(id)');
  @override
  List<GeneratedColumn> get $columns => [
        stableId,
        lexemeId,
        definitionText,
        definitionLanguageCode,
        senseOrder,
        sourceRecordId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'word_sense';
  @override
  VerificationContext validateIntegrity(Insertable<WordSenseData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('lexeme_id')) {
      context.handle(_lexemeIdMeta,
          lexemeId.isAcceptableOrUnknown(data['lexeme_id']!, _lexemeIdMeta));
    } else if (isInserting) {
      context.missing(_lexemeIdMeta);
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
    if (data.containsKey('source_record_id')) {
      context.handle(
          _sourceRecordIdMeta,
          sourceRecordId.isAcceptableOrUnknown(
              data['source_record_id']!, _sourceRecordIdMeta));
    } else if (isInserting) {
      context.missing(_sourceRecordIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stableId};
  @override
  WordSenseData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordSenseData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      lexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_id'])!,
      definitionText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}definition_text'])!,
      definitionLanguageCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}definition_language_code'])!,
      senseOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sense_order'])!,
      sourceRecordId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_record_id'])!,
    );
  }

  @override
  WordSense createAlias(String alias) {
    return WordSense(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WordSenseData extends DataClass implements Insertable<WordSenseData> {
  final String stableId;
  final String lexemeId;
  final String definitionText;
  final String definitionLanguageCode;
  final int senseOrder;
  final String sourceRecordId;
  const WordSenseData(
      {required this.stableId,
      required this.lexemeId,
      required this.definitionText,
      required this.definitionLanguageCode,
      required this.senseOrder,
      required this.sourceRecordId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['lexeme_id'] = Variable<String>(lexemeId);
    map['definition_text'] = Variable<String>(definitionText);
    map['definition_language_code'] = Variable<String>(definitionLanguageCode);
    map['sense_order'] = Variable<int>(senseOrder);
    map['source_record_id'] = Variable<String>(sourceRecordId);
    return map;
  }

  WordSenseCompanion toCompanion(bool nullToAbsent) {
    return WordSenseCompanion(
      stableId: Value(stableId),
      lexemeId: Value(lexemeId),
      definitionText: Value(definitionText),
      definitionLanguageCode: Value(definitionLanguageCode),
      senseOrder: Value(senseOrder),
      sourceRecordId: Value(sourceRecordId),
    );
  }

  factory WordSenseData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordSenseData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      lexemeId: serializer.fromJson<String>(json['lexeme_id']),
      definitionText: serializer.fromJson<String>(json['definition_text']),
      definitionLanguageCode:
          serializer.fromJson<String>(json['definition_language_code']),
      senseOrder: serializer.fromJson<int>(json['sense_order']),
      sourceRecordId: serializer.fromJson<String>(json['source_record_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'lexeme_id': serializer.toJson<String>(lexemeId),
      'definition_text': serializer.toJson<String>(definitionText),
      'definition_language_code':
          serializer.toJson<String>(definitionLanguageCode),
      'sense_order': serializer.toJson<int>(senseOrder),
      'source_record_id': serializer.toJson<String>(sourceRecordId),
    };
  }

  WordSenseData copyWith(
          {String? stableId,
          String? lexemeId,
          String? definitionText,
          String? definitionLanguageCode,
          int? senseOrder,
          String? sourceRecordId}) =>
      WordSenseData(
        stableId: stableId ?? this.stableId,
        lexemeId: lexemeId ?? this.lexemeId,
        definitionText: definitionText ?? this.definitionText,
        definitionLanguageCode:
            definitionLanguageCode ?? this.definitionLanguageCode,
        senseOrder: senseOrder ?? this.senseOrder,
        sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      );
  WordSenseData copyWithCompanion(WordSenseCompanion data) {
    return WordSenseData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      lexemeId: data.lexemeId.present ? data.lexemeId.value : this.lexemeId,
      definitionText: data.definitionText.present
          ? data.definitionText.value
          : this.definitionText,
      definitionLanguageCode: data.definitionLanguageCode.present
          ? data.definitionLanguageCode.value
          : this.definitionLanguageCode,
      senseOrder:
          data.senseOrder.present ? data.senseOrder.value : this.senseOrder,
      sourceRecordId: data.sourceRecordId.present
          ? data.sourceRecordId.value
          : this.sourceRecordId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordSenseData(')
          ..write('stableId: $stableId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('definitionText: $definitionText, ')
          ..write('definitionLanguageCode: $definitionLanguageCode, ')
          ..write('senseOrder: $senseOrder, ')
          ..write('sourceRecordId: $sourceRecordId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, lexemeId, definitionText,
      definitionLanguageCode, senseOrder, sourceRecordId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordSenseData &&
          other.stableId == this.stableId &&
          other.lexemeId == this.lexemeId &&
          other.definitionText == this.definitionText &&
          other.definitionLanguageCode == this.definitionLanguageCode &&
          other.senseOrder == this.senseOrder &&
          other.sourceRecordId == this.sourceRecordId);
}

class WordSenseCompanion extends UpdateCompanion<WordSenseData> {
  final Value<String> stableId;
  final Value<String> lexemeId;
  final Value<String> definitionText;
  final Value<String> definitionLanguageCode;
  final Value<int> senseOrder;
  final Value<String> sourceRecordId;
  final Value<int> rowid;
  const WordSenseCompanion({
    this.stableId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.definitionText = const Value.absent(),
    this.definitionLanguageCode = const Value.absent(),
    this.senseOrder = const Value.absent(),
    this.sourceRecordId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WordSenseCompanion.insert({
    required String stableId,
    required String lexemeId,
    required String definitionText,
    required String definitionLanguageCode,
    required int senseOrder,
    required String sourceRecordId,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        lexemeId = Value(lexemeId),
        definitionText = Value(definitionText),
        definitionLanguageCode = Value(definitionLanguageCode),
        senseOrder = Value(senseOrder),
        sourceRecordId = Value(sourceRecordId);
  static Insertable<WordSenseData> custom({
    Expression<String>? stableId,
    Expression<String>? lexemeId,
    Expression<String>? definitionText,
    Expression<String>? definitionLanguageCode,
    Expression<int>? senseOrder,
    Expression<String>? sourceRecordId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (lexemeId != null) 'lexeme_id': lexemeId,
      if (definitionText != null) 'definition_text': definitionText,
      if (definitionLanguageCode != null)
        'definition_language_code': definitionLanguageCode,
      if (senseOrder != null) 'sense_order': senseOrder,
      if (sourceRecordId != null) 'source_record_id': sourceRecordId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WordSenseCompanion copyWith(
      {Value<String>? stableId,
      Value<String>? lexemeId,
      Value<String>? definitionText,
      Value<String>? definitionLanguageCode,
      Value<int>? senseOrder,
      Value<String>? sourceRecordId,
      Value<int>? rowid}) {
    return WordSenseCompanion(
      stableId: stableId ?? this.stableId,
      lexemeId: lexemeId ?? this.lexemeId,
      definitionText: definitionText ?? this.definitionText,
      definitionLanguageCode:
          definitionLanguageCode ?? this.definitionLanguageCode,
      senseOrder: senseOrder ?? this.senseOrder,
      sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (lexemeId.present) {
      map['lexeme_id'] = Variable<String>(lexemeId.value);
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
    if (sourceRecordId.present) {
      map['source_record_id'] = Variable<String>(sourceRecordId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordSenseCompanion(')
          ..write('stableId: $stableId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('definitionText: $definitionText, ')
          ..write('definitionLanguageCode: $definitionLanguageCode, ')
          ..write('senseOrder: $senseOrder, ')
          ..write('sourceRecordId: $sourceRecordId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Translation extends Table with TableInfo<Translation, TranslationData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Translation(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _wordSenseIdMeta =
      const VerificationMeta('wordSenseId');
  late final GeneratedColumn<String> wordSenseId = GeneratedColumn<String>(
      'word_sense_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'REFERENCES word_sense(stable_id)');
  static const VerificationMeta _lexemeIdMeta =
      const VerificationMeta('lexemeId');
  late final GeneratedColumn<String> lexemeId = GeneratedColumn<String>(
      'lexeme_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'REFERENCES lexeme(stable_id)');
  static const VerificationMeta _senseUnknownMeta =
      const VerificationMeta('senseUnknown');
  late final GeneratedColumn<int> senseUnknown = GeneratedColumn<int>(
      'sense_unknown', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      $customConstraints: 'NOT NULL DEFAULT 0 CHECK (sense_unknown IN (0, 1))',
      defaultValue: const CustomExpression('0'));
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
          $customConstraints: 'NOT NULL REFERENCES language(code)');
  static const VerificationMeta _sourceRecordIdMeta =
      const VerificationMeta('sourceRecordId');
  late final GeneratedColumn<String> sourceRecordId = GeneratedColumn<String>(
      'source_record_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES source_record(id)');
  @override
  List<GeneratedColumn> get $columns => [
        stableId,
        wordSenseId,
        lexemeId,
        senseUnknown,
        targetText,
        foldedTargetText,
        targetLanguageCode,
        sourceRecordId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'translation';
  @override
  VerificationContext validateIntegrity(Insertable<TranslationData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('word_sense_id')) {
      context.handle(
          _wordSenseIdMeta,
          wordSenseId.isAcceptableOrUnknown(
              data['word_sense_id']!, _wordSenseIdMeta));
    }
    if (data.containsKey('lexeme_id')) {
      context.handle(_lexemeIdMeta,
          lexemeId.isAcceptableOrUnknown(data['lexeme_id']!, _lexemeIdMeta));
    }
    if (data.containsKey('sense_unknown')) {
      context.handle(
          _senseUnknownMeta,
          senseUnknown.isAcceptableOrUnknown(
              data['sense_unknown']!, _senseUnknownMeta));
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
    if (data.containsKey('source_record_id')) {
      context.handle(
          _sourceRecordIdMeta,
          sourceRecordId.isAcceptableOrUnknown(
              data['source_record_id']!, _sourceRecordIdMeta));
    } else if (isInserting) {
      context.missing(_sourceRecordIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stableId};
  @override
  TranslationData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TranslationData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      wordSenseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_sense_id']),
      lexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_id']),
      senseUnknown: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sense_unknown'])!,
      targetText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_text'])!,
      foldedTargetText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}folded_target_text'])!,
      targetLanguageCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}target_language_code'])!,
      sourceRecordId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_record_id'])!,
    );
  }

  @override
  Translation createAlias(String alias) {
    return Translation(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
        'CHECK((sense_unknown = 0 AND word_sense_id IS NOT NULL)OR(sense_unknown = 1 AND word_sense_id IS NULL AND lexeme_id IS NOT NULL))'
      ];
  @override
  bool get dontWriteConstraints => true;
}

class TranslationData extends DataClass implements Insertable<TranslationData> {
  final String stableId;
  final String? wordSenseId;
  final String? lexemeId;
  final int senseUnknown;
  final String targetText;
  final String foldedTargetText;
  final String targetLanguageCode;
  final String sourceRecordId;
  const TranslationData(
      {required this.stableId,
      this.wordSenseId,
      this.lexemeId,
      required this.senseUnknown,
      required this.targetText,
      required this.foldedTargetText,
      required this.targetLanguageCode,
      required this.sourceRecordId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    if (!nullToAbsent || wordSenseId != null) {
      map['word_sense_id'] = Variable<String>(wordSenseId);
    }
    if (!nullToAbsent || lexemeId != null) {
      map['lexeme_id'] = Variable<String>(lexemeId);
    }
    map['sense_unknown'] = Variable<int>(senseUnknown);
    map['target_text'] = Variable<String>(targetText);
    map['folded_target_text'] = Variable<String>(foldedTargetText);
    map['target_language_code'] = Variable<String>(targetLanguageCode);
    map['source_record_id'] = Variable<String>(sourceRecordId);
    return map;
  }

  TranslationCompanion toCompanion(bool nullToAbsent) {
    return TranslationCompanion(
      stableId: Value(stableId),
      wordSenseId: wordSenseId == null && nullToAbsent
          ? const Value.absent()
          : Value(wordSenseId),
      lexemeId: lexemeId == null && nullToAbsent
          ? const Value.absent()
          : Value(lexemeId),
      senseUnknown: Value(senseUnknown),
      targetText: Value(targetText),
      foldedTargetText: Value(foldedTargetText),
      targetLanguageCode: Value(targetLanguageCode),
      sourceRecordId: Value(sourceRecordId),
    );
  }

  factory TranslationData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TranslationData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      wordSenseId: serializer.fromJson<String?>(json['word_sense_id']),
      lexemeId: serializer.fromJson<String?>(json['lexeme_id']),
      senseUnknown: serializer.fromJson<int>(json['sense_unknown']),
      targetText: serializer.fromJson<String>(json['target_text']),
      foldedTargetText: serializer.fromJson<String>(json['folded_target_text']),
      targetLanguageCode:
          serializer.fromJson<String>(json['target_language_code']),
      sourceRecordId: serializer.fromJson<String>(json['source_record_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'word_sense_id': serializer.toJson<String?>(wordSenseId),
      'lexeme_id': serializer.toJson<String?>(lexemeId),
      'sense_unknown': serializer.toJson<int>(senseUnknown),
      'target_text': serializer.toJson<String>(targetText),
      'folded_target_text': serializer.toJson<String>(foldedTargetText),
      'target_language_code': serializer.toJson<String>(targetLanguageCode),
      'source_record_id': serializer.toJson<String>(sourceRecordId),
    };
  }

  TranslationData copyWith(
          {String? stableId,
          Value<String?> wordSenseId = const Value.absent(),
          Value<String?> lexemeId = const Value.absent(),
          int? senseUnknown,
          String? targetText,
          String? foldedTargetText,
          String? targetLanguageCode,
          String? sourceRecordId}) =>
      TranslationData(
        stableId: stableId ?? this.stableId,
        wordSenseId: wordSenseId.present ? wordSenseId.value : this.wordSenseId,
        lexemeId: lexemeId.present ? lexemeId.value : this.lexemeId,
        senseUnknown: senseUnknown ?? this.senseUnknown,
        targetText: targetText ?? this.targetText,
        foldedTargetText: foldedTargetText ?? this.foldedTargetText,
        targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
        sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      );
  TranslationData copyWithCompanion(TranslationCompanion data) {
    return TranslationData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      wordSenseId:
          data.wordSenseId.present ? data.wordSenseId.value : this.wordSenseId,
      lexemeId: data.lexemeId.present ? data.lexemeId.value : this.lexemeId,
      senseUnknown: data.senseUnknown.present
          ? data.senseUnknown.value
          : this.senseUnknown,
      targetText:
          data.targetText.present ? data.targetText.value : this.targetText,
      foldedTargetText: data.foldedTargetText.present
          ? data.foldedTargetText.value
          : this.foldedTargetText,
      targetLanguageCode: data.targetLanguageCode.present
          ? data.targetLanguageCode.value
          : this.targetLanguageCode,
      sourceRecordId: data.sourceRecordId.present
          ? data.sourceRecordId.value
          : this.sourceRecordId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TranslationData(')
          ..write('stableId: $stableId, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('senseUnknown: $senseUnknown, ')
          ..write('targetText: $targetText, ')
          ..write('foldedTargetText: $foldedTargetText, ')
          ..write('targetLanguageCode: $targetLanguageCode, ')
          ..write('sourceRecordId: $sourceRecordId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, wordSenseId, lexemeId, senseUnknown,
      targetText, foldedTargetText, targetLanguageCode, sourceRecordId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TranslationData &&
          other.stableId == this.stableId &&
          other.wordSenseId == this.wordSenseId &&
          other.lexemeId == this.lexemeId &&
          other.senseUnknown == this.senseUnknown &&
          other.targetText == this.targetText &&
          other.foldedTargetText == this.foldedTargetText &&
          other.targetLanguageCode == this.targetLanguageCode &&
          other.sourceRecordId == this.sourceRecordId);
}

class TranslationCompanion extends UpdateCompanion<TranslationData> {
  final Value<String> stableId;
  final Value<String?> wordSenseId;
  final Value<String?> lexemeId;
  final Value<int> senseUnknown;
  final Value<String> targetText;
  final Value<String> foldedTargetText;
  final Value<String> targetLanguageCode;
  final Value<String> sourceRecordId;
  final Value<int> rowid;
  const TranslationCompanion({
    this.stableId = const Value.absent(),
    this.wordSenseId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.senseUnknown = const Value.absent(),
    this.targetText = const Value.absent(),
    this.foldedTargetText = const Value.absent(),
    this.targetLanguageCode = const Value.absent(),
    this.sourceRecordId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TranslationCompanion.insert({
    required String stableId,
    this.wordSenseId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.senseUnknown = const Value.absent(),
    required String targetText,
    required String foldedTargetText,
    required String targetLanguageCode,
    required String sourceRecordId,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        targetText = Value(targetText),
        foldedTargetText = Value(foldedTargetText),
        targetLanguageCode = Value(targetLanguageCode),
        sourceRecordId = Value(sourceRecordId);
  static Insertable<TranslationData> custom({
    Expression<String>? stableId,
    Expression<String>? wordSenseId,
    Expression<String>? lexemeId,
    Expression<int>? senseUnknown,
    Expression<String>? targetText,
    Expression<String>? foldedTargetText,
    Expression<String>? targetLanguageCode,
    Expression<String>? sourceRecordId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (wordSenseId != null) 'word_sense_id': wordSenseId,
      if (lexemeId != null) 'lexeme_id': lexemeId,
      if (senseUnknown != null) 'sense_unknown': senseUnknown,
      if (targetText != null) 'target_text': targetText,
      if (foldedTargetText != null) 'folded_target_text': foldedTargetText,
      if (targetLanguageCode != null)
        'target_language_code': targetLanguageCode,
      if (sourceRecordId != null) 'source_record_id': sourceRecordId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TranslationCompanion copyWith(
      {Value<String>? stableId,
      Value<String?>? wordSenseId,
      Value<String?>? lexemeId,
      Value<int>? senseUnknown,
      Value<String>? targetText,
      Value<String>? foldedTargetText,
      Value<String>? targetLanguageCode,
      Value<String>? sourceRecordId,
      Value<int>? rowid}) {
    return TranslationCompanion(
      stableId: stableId ?? this.stableId,
      wordSenseId: wordSenseId ?? this.wordSenseId,
      lexemeId: lexemeId ?? this.lexemeId,
      senseUnknown: senseUnknown ?? this.senseUnknown,
      targetText: targetText ?? this.targetText,
      foldedTargetText: foldedTargetText ?? this.foldedTargetText,
      targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
      sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (wordSenseId.present) {
      map['word_sense_id'] = Variable<String>(wordSenseId.value);
    }
    if (lexemeId.present) {
      map['lexeme_id'] = Variable<String>(lexemeId.value);
    }
    if (senseUnknown.present) {
      map['sense_unknown'] = Variable<int>(senseUnknown.value);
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
    if (sourceRecordId.present) {
      map['source_record_id'] = Variable<String>(sourceRecordId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TranslationCompanion(')
          ..write('stableId: $stableId, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('senseUnknown: $senseUnknown, ')
          ..write('targetText: $targetText, ')
          ..write('foldedTargetText: $foldedTargetText, ')
          ..write('targetLanguageCode: $targetLanguageCode, ')
          ..write('sourceRecordId: $sourceRecordId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Pronunciation extends Table
    with TableInfo<Pronunciation, PronunciationData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Pronunciation(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _lexemeIdMeta =
      const VerificationMeta('lexemeId');
  late final GeneratedColumn<String> lexemeId = GeneratedColumn<String>(
      'lexeme_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'REFERENCES lexeme(stable_id)');
  static const VerificationMeta _lexemeFormIdMeta =
      const VerificationMeta('lexemeFormId');
  late final GeneratedColumn<String> lexemeFormId = GeneratedColumn<String>(
      'lexeme_form_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'REFERENCES lexeme_form(stable_id)');
  static const VerificationMeta _ipaMeta = const VerificationMeta('ipa');
  late final GeneratedColumn<String> ipa = GeneratedColumn<String>(
      'ipa', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: '');
  static const VerificationMeta _regionMeta = const VerificationMeta('region');
  late final GeneratedColumn<String> region = GeneratedColumn<String>(
      'region', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: '');
  static const VerificationMeta _audioAssetRefMeta =
      const VerificationMeta('audioAssetRef');
  late final GeneratedColumn<String> audioAssetRef = GeneratedColumn<String>(
      'audio_asset_ref', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: '');
  static const VerificationMeta _sourceRecordIdMeta =
      const VerificationMeta('sourceRecordId');
  late final GeneratedColumn<String> sourceRecordId = GeneratedColumn<String>(
      'source_record_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES source_record(id)');
  @override
  List<GeneratedColumn> get $columns => [
        stableId,
        lexemeId,
        lexemeFormId,
        ipa,
        region,
        audioAssetRef,
        sourceRecordId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pronunciation';
  @override
  VerificationContext validateIntegrity(Insertable<PronunciationData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('lexeme_id')) {
      context.handle(_lexemeIdMeta,
          lexemeId.isAcceptableOrUnknown(data['lexeme_id']!, _lexemeIdMeta));
    }
    if (data.containsKey('lexeme_form_id')) {
      context.handle(
          _lexemeFormIdMeta,
          lexemeFormId.isAcceptableOrUnknown(
              data['lexeme_form_id']!, _lexemeFormIdMeta));
    }
    if (data.containsKey('ipa')) {
      context.handle(
          _ipaMeta, ipa.isAcceptableOrUnknown(data['ipa']!, _ipaMeta));
    }
    if (data.containsKey('region')) {
      context.handle(_regionMeta,
          region.isAcceptableOrUnknown(data['region']!, _regionMeta));
    }
    if (data.containsKey('audio_asset_ref')) {
      context.handle(
          _audioAssetRefMeta,
          audioAssetRef.isAcceptableOrUnknown(
              data['audio_asset_ref']!, _audioAssetRefMeta));
    }
    if (data.containsKey('source_record_id')) {
      context.handle(
          _sourceRecordIdMeta,
          sourceRecordId.isAcceptableOrUnknown(
              data['source_record_id']!, _sourceRecordIdMeta));
    } else if (isInserting) {
      context.missing(_sourceRecordIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stableId};
  @override
  PronunciationData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PronunciationData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      lexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_id']),
      lexemeFormId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_form_id']),
      ipa: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ipa']),
      region: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}region']),
      audioAssetRef: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}audio_asset_ref']),
      sourceRecordId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_record_id'])!,
    );
  }

  @override
  Pronunciation createAlias(String alias) {
    return Pronunciation(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class PronunciationData extends DataClass
    implements Insertable<PronunciationData> {
  final String stableId;
  final String? lexemeId;
  final String? lexemeFormId;
  final String? ipa;
  final String? region;
  final String? audioAssetRef;
  final String sourceRecordId;
  const PronunciationData(
      {required this.stableId,
      this.lexemeId,
      this.lexemeFormId,
      this.ipa,
      this.region,
      this.audioAssetRef,
      required this.sourceRecordId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    if (!nullToAbsent || lexemeId != null) {
      map['lexeme_id'] = Variable<String>(lexemeId);
    }
    if (!nullToAbsent || lexemeFormId != null) {
      map['lexeme_form_id'] = Variable<String>(lexemeFormId);
    }
    if (!nullToAbsent || ipa != null) {
      map['ipa'] = Variable<String>(ipa);
    }
    if (!nullToAbsent || region != null) {
      map['region'] = Variable<String>(region);
    }
    if (!nullToAbsent || audioAssetRef != null) {
      map['audio_asset_ref'] = Variable<String>(audioAssetRef);
    }
    map['source_record_id'] = Variable<String>(sourceRecordId);
    return map;
  }

  PronunciationCompanion toCompanion(bool nullToAbsent) {
    return PronunciationCompanion(
      stableId: Value(stableId),
      lexemeId: lexemeId == null && nullToAbsent
          ? const Value.absent()
          : Value(lexemeId),
      lexemeFormId: lexemeFormId == null && nullToAbsent
          ? const Value.absent()
          : Value(lexemeFormId),
      ipa: ipa == null && nullToAbsent ? const Value.absent() : Value(ipa),
      region:
          region == null && nullToAbsent ? const Value.absent() : Value(region),
      audioAssetRef: audioAssetRef == null && nullToAbsent
          ? const Value.absent()
          : Value(audioAssetRef),
      sourceRecordId: Value(sourceRecordId),
    );
  }

  factory PronunciationData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PronunciationData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      lexemeId: serializer.fromJson<String?>(json['lexeme_id']),
      lexemeFormId: serializer.fromJson<String?>(json['lexeme_form_id']),
      ipa: serializer.fromJson<String?>(json['ipa']),
      region: serializer.fromJson<String?>(json['region']),
      audioAssetRef: serializer.fromJson<String?>(json['audio_asset_ref']),
      sourceRecordId: serializer.fromJson<String>(json['source_record_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'lexeme_id': serializer.toJson<String?>(lexemeId),
      'lexeme_form_id': serializer.toJson<String?>(lexemeFormId),
      'ipa': serializer.toJson<String?>(ipa),
      'region': serializer.toJson<String?>(region),
      'audio_asset_ref': serializer.toJson<String?>(audioAssetRef),
      'source_record_id': serializer.toJson<String>(sourceRecordId),
    };
  }

  PronunciationData copyWith(
          {String? stableId,
          Value<String?> lexemeId = const Value.absent(),
          Value<String?> lexemeFormId = const Value.absent(),
          Value<String?> ipa = const Value.absent(),
          Value<String?> region = const Value.absent(),
          Value<String?> audioAssetRef = const Value.absent(),
          String? sourceRecordId}) =>
      PronunciationData(
        stableId: stableId ?? this.stableId,
        lexemeId: lexemeId.present ? lexemeId.value : this.lexemeId,
        lexemeFormId:
            lexemeFormId.present ? lexemeFormId.value : this.lexemeFormId,
        ipa: ipa.present ? ipa.value : this.ipa,
        region: region.present ? region.value : this.region,
        audioAssetRef:
            audioAssetRef.present ? audioAssetRef.value : this.audioAssetRef,
        sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      );
  PronunciationData copyWithCompanion(PronunciationCompanion data) {
    return PronunciationData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      lexemeId: data.lexemeId.present ? data.lexemeId.value : this.lexemeId,
      lexemeFormId: data.lexemeFormId.present
          ? data.lexemeFormId.value
          : this.lexemeFormId,
      ipa: data.ipa.present ? data.ipa.value : this.ipa,
      region: data.region.present ? data.region.value : this.region,
      audioAssetRef: data.audioAssetRef.present
          ? data.audioAssetRef.value
          : this.audioAssetRef,
      sourceRecordId: data.sourceRecordId.present
          ? data.sourceRecordId.value
          : this.sourceRecordId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PronunciationData(')
          ..write('stableId: $stableId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('lexemeFormId: $lexemeFormId, ')
          ..write('ipa: $ipa, ')
          ..write('region: $region, ')
          ..write('audioAssetRef: $audioAssetRef, ')
          ..write('sourceRecordId: $sourceRecordId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, lexemeId, lexemeFormId, ipa, region,
      audioAssetRef, sourceRecordId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PronunciationData &&
          other.stableId == this.stableId &&
          other.lexemeId == this.lexemeId &&
          other.lexemeFormId == this.lexemeFormId &&
          other.ipa == this.ipa &&
          other.region == this.region &&
          other.audioAssetRef == this.audioAssetRef &&
          other.sourceRecordId == this.sourceRecordId);
}

class PronunciationCompanion extends UpdateCompanion<PronunciationData> {
  final Value<String> stableId;
  final Value<String?> lexemeId;
  final Value<String?> lexemeFormId;
  final Value<String?> ipa;
  final Value<String?> region;
  final Value<String?> audioAssetRef;
  final Value<String> sourceRecordId;
  final Value<int> rowid;
  const PronunciationCompanion({
    this.stableId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.lexemeFormId = const Value.absent(),
    this.ipa = const Value.absent(),
    this.region = const Value.absent(),
    this.audioAssetRef = const Value.absent(),
    this.sourceRecordId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PronunciationCompanion.insert({
    required String stableId,
    this.lexemeId = const Value.absent(),
    this.lexemeFormId = const Value.absent(),
    this.ipa = const Value.absent(),
    this.region = const Value.absent(),
    this.audioAssetRef = const Value.absent(),
    required String sourceRecordId,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        sourceRecordId = Value(sourceRecordId);
  static Insertable<PronunciationData> custom({
    Expression<String>? stableId,
    Expression<String>? lexemeId,
    Expression<String>? lexemeFormId,
    Expression<String>? ipa,
    Expression<String>? region,
    Expression<String>? audioAssetRef,
    Expression<String>? sourceRecordId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (lexemeId != null) 'lexeme_id': lexemeId,
      if (lexemeFormId != null) 'lexeme_form_id': lexemeFormId,
      if (ipa != null) 'ipa': ipa,
      if (region != null) 'region': region,
      if (audioAssetRef != null) 'audio_asset_ref': audioAssetRef,
      if (sourceRecordId != null) 'source_record_id': sourceRecordId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PronunciationCompanion copyWith(
      {Value<String>? stableId,
      Value<String?>? lexemeId,
      Value<String?>? lexemeFormId,
      Value<String?>? ipa,
      Value<String?>? region,
      Value<String?>? audioAssetRef,
      Value<String>? sourceRecordId,
      Value<int>? rowid}) {
    return PronunciationCompanion(
      stableId: stableId ?? this.stableId,
      lexemeId: lexemeId ?? this.lexemeId,
      lexemeFormId: lexemeFormId ?? this.lexemeFormId,
      ipa: ipa ?? this.ipa,
      region: region ?? this.region,
      audioAssetRef: audioAssetRef ?? this.audioAssetRef,
      sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (lexemeId.present) {
      map['lexeme_id'] = Variable<String>(lexemeId.value);
    }
    if (lexemeFormId.present) {
      map['lexeme_form_id'] = Variable<String>(lexemeFormId.value);
    }
    if (ipa.present) {
      map['ipa'] = Variable<String>(ipa.value);
    }
    if (region.present) {
      map['region'] = Variable<String>(region.value);
    }
    if (audioAssetRef.present) {
      map['audio_asset_ref'] = Variable<String>(audioAssetRef.value);
    }
    if (sourceRecordId.present) {
      map['source_record_id'] = Variable<String>(sourceRecordId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PronunciationCompanion(')
          ..write('stableId: $stableId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('lexemeFormId: $lexemeFormId, ')
          ..write('ipa: $ipa, ')
          ..write('region: $region, ')
          ..write('audioAssetRef: $audioAssetRef, ')
          ..write('sourceRecordId: $sourceRecordId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ExampleSentence extends Table
    with TableInfo<ExampleSentence, ExampleSentenceData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ExampleSentence(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _wordSenseIdMeta =
      const VerificationMeta('wordSenseId');
  late final GeneratedColumn<String> wordSenseId = GeneratedColumn<String>(
      'word_sense_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'REFERENCES word_sense(stable_id)');
  static const VerificationMeta _lexemeIdMeta =
      const VerificationMeta('lexemeId');
  late final GeneratedColumn<String> lexemeId = GeneratedColumn<String>(
      'lexeme_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'REFERENCES lexeme(stable_id)');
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
      $customConstraints: 'NOT NULL REFERENCES language(code)');
  static const VerificationMeta _sourceRecordIdMeta =
      const VerificationMeta('sourceRecordId');
  late final GeneratedColumn<String> sourceRecordId = GeneratedColumn<String>(
      'source_record_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES source_record(id)');
  @override
  List<GeneratedColumn> get $columns => [
        stableId,
        wordSenseId,
        lexemeId,
        sentenceText,
        languageCode,
        sourceRecordId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'example_sentence';
  @override
  VerificationContext validateIntegrity(
      Insertable<ExampleSentenceData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('word_sense_id')) {
      context.handle(
          _wordSenseIdMeta,
          wordSenseId.isAcceptableOrUnknown(
              data['word_sense_id']!, _wordSenseIdMeta));
    }
    if (data.containsKey('lexeme_id')) {
      context.handle(_lexemeIdMeta,
          lexemeId.isAcceptableOrUnknown(data['lexeme_id']!, _lexemeIdMeta));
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
    if (data.containsKey('source_record_id')) {
      context.handle(
          _sourceRecordIdMeta,
          sourceRecordId.isAcceptableOrUnknown(
              data['source_record_id']!, _sourceRecordIdMeta));
    } else if (isInserting) {
      context.missing(_sourceRecordIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stableId};
  @override
  ExampleSentenceData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExampleSentenceData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      wordSenseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_sense_id']),
      lexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_id']),
      sentenceText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sentence_text'])!,
      languageCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language_code'])!,
      sourceRecordId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_record_id'])!,
    );
  }

  @override
  ExampleSentence createAlias(String alias) {
    return ExampleSentence(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ExampleSentenceData extends DataClass
    implements Insertable<ExampleSentenceData> {
  final String stableId;
  final String? wordSenseId;
  final String? lexemeId;
  final String sentenceText;
  final String languageCode;
  final String sourceRecordId;
  const ExampleSentenceData(
      {required this.stableId,
      this.wordSenseId,
      this.lexemeId,
      required this.sentenceText,
      required this.languageCode,
      required this.sourceRecordId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    if (!nullToAbsent || wordSenseId != null) {
      map['word_sense_id'] = Variable<String>(wordSenseId);
    }
    if (!nullToAbsent || lexemeId != null) {
      map['lexeme_id'] = Variable<String>(lexemeId);
    }
    map['sentence_text'] = Variable<String>(sentenceText);
    map['language_code'] = Variable<String>(languageCode);
    map['source_record_id'] = Variable<String>(sourceRecordId);
    return map;
  }

  ExampleSentenceCompanion toCompanion(bool nullToAbsent) {
    return ExampleSentenceCompanion(
      stableId: Value(stableId),
      wordSenseId: wordSenseId == null && nullToAbsent
          ? const Value.absent()
          : Value(wordSenseId),
      lexemeId: lexemeId == null && nullToAbsent
          ? const Value.absent()
          : Value(lexemeId),
      sentenceText: Value(sentenceText),
      languageCode: Value(languageCode),
      sourceRecordId: Value(sourceRecordId),
    );
  }

  factory ExampleSentenceData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExampleSentenceData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      wordSenseId: serializer.fromJson<String?>(json['word_sense_id']),
      lexemeId: serializer.fromJson<String?>(json['lexeme_id']),
      sentenceText: serializer.fromJson<String>(json['sentence_text']),
      languageCode: serializer.fromJson<String>(json['language_code']),
      sourceRecordId: serializer.fromJson<String>(json['source_record_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'word_sense_id': serializer.toJson<String?>(wordSenseId),
      'lexeme_id': serializer.toJson<String?>(lexemeId),
      'sentence_text': serializer.toJson<String>(sentenceText),
      'language_code': serializer.toJson<String>(languageCode),
      'source_record_id': serializer.toJson<String>(sourceRecordId),
    };
  }

  ExampleSentenceData copyWith(
          {String? stableId,
          Value<String?> wordSenseId = const Value.absent(),
          Value<String?> lexemeId = const Value.absent(),
          String? sentenceText,
          String? languageCode,
          String? sourceRecordId}) =>
      ExampleSentenceData(
        stableId: stableId ?? this.stableId,
        wordSenseId: wordSenseId.present ? wordSenseId.value : this.wordSenseId,
        lexemeId: lexemeId.present ? lexemeId.value : this.lexemeId,
        sentenceText: sentenceText ?? this.sentenceText,
        languageCode: languageCode ?? this.languageCode,
        sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      );
  ExampleSentenceData copyWithCompanion(ExampleSentenceCompanion data) {
    return ExampleSentenceData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      wordSenseId:
          data.wordSenseId.present ? data.wordSenseId.value : this.wordSenseId,
      lexemeId: data.lexemeId.present ? data.lexemeId.value : this.lexemeId,
      sentenceText: data.sentenceText.present
          ? data.sentenceText.value
          : this.sentenceText,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      sourceRecordId: data.sourceRecordId.present
          ? data.sourceRecordId.value
          : this.sourceRecordId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExampleSentenceData(')
          ..write('stableId: $stableId, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('sentenceText: $sentenceText, ')
          ..write('languageCode: $languageCode, ')
          ..write('sourceRecordId: $sourceRecordId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, wordSenseId, lexemeId, sentenceText,
      languageCode, sourceRecordId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExampleSentenceData &&
          other.stableId == this.stableId &&
          other.wordSenseId == this.wordSenseId &&
          other.lexemeId == this.lexemeId &&
          other.sentenceText == this.sentenceText &&
          other.languageCode == this.languageCode &&
          other.sourceRecordId == this.sourceRecordId);
}

class ExampleSentenceCompanion extends UpdateCompanion<ExampleSentenceData> {
  final Value<String> stableId;
  final Value<String?> wordSenseId;
  final Value<String?> lexemeId;
  final Value<String> sentenceText;
  final Value<String> languageCode;
  final Value<String> sourceRecordId;
  final Value<int> rowid;
  const ExampleSentenceCompanion({
    this.stableId = const Value.absent(),
    this.wordSenseId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.sentenceText = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.sourceRecordId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExampleSentenceCompanion.insert({
    required String stableId,
    this.wordSenseId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    required String sentenceText,
    required String languageCode,
    required String sourceRecordId,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        sentenceText = Value(sentenceText),
        languageCode = Value(languageCode),
        sourceRecordId = Value(sourceRecordId);
  static Insertable<ExampleSentenceData> custom({
    Expression<String>? stableId,
    Expression<String>? wordSenseId,
    Expression<String>? lexemeId,
    Expression<String>? sentenceText,
    Expression<String>? languageCode,
    Expression<String>? sourceRecordId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (wordSenseId != null) 'word_sense_id': wordSenseId,
      if (lexemeId != null) 'lexeme_id': lexemeId,
      if (sentenceText != null) 'sentence_text': sentenceText,
      if (languageCode != null) 'language_code': languageCode,
      if (sourceRecordId != null) 'source_record_id': sourceRecordId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExampleSentenceCompanion copyWith(
      {Value<String>? stableId,
      Value<String?>? wordSenseId,
      Value<String?>? lexemeId,
      Value<String>? sentenceText,
      Value<String>? languageCode,
      Value<String>? sourceRecordId,
      Value<int>? rowid}) {
    return ExampleSentenceCompanion(
      stableId: stableId ?? this.stableId,
      wordSenseId: wordSenseId ?? this.wordSenseId,
      lexemeId: lexemeId ?? this.lexemeId,
      sentenceText: sentenceText ?? this.sentenceText,
      languageCode: languageCode ?? this.languageCode,
      sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (wordSenseId.present) {
      map['word_sense_id'] = Variable<String>(wordSenseId.value);
    }
    if (lexemeId.present) {
      map['lexeme_id'] = Variable<String>(lexemeId.value);
    }
    if (sentenceText.present) {
      map['sentence_text'] = Variable<String>(sentenceText.value);
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (sourceRecordId.present) {
      map['source_record_id'] = Variable<String>(sourceRecordId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExampleSentenceCompanion(')
          ..write('stableId: $stableId, ')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('sentenceText: $sentenceText, ')
          ..write('languageCode: $languageCode, ')
          ..write('sourceRecordId: $sourceRecordId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ExampleLink extends Table with TableInfo<ExampleLink, ExampleLinkData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ExampleLink(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _exampleIdMeta =
      const VerificationMeta('exampleId');
  late final GeneratedColumn<String> exampleId = GeneratedColumn<String>(
      'example_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES example_sentence(stable_id)');
  static const VerificationMeta _lexemeIdMeta =
      const VerificationMeta('lexemeId');
  late final GeneratedColumn<String> lexemeId = GeneratedColumn<String>(
      'lexeme_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES lexeme(stable_id)');
  static const VerificationMeta _rankMeta = const VerificationMeta('rank');
  late final GeneratedColumn<int> rank = GeneratedColumn<int>(
      'rank', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [exampleId, lexemeId, rank];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'example_link';
  @override
  VerificationContext validateIntegrity(Insertable<ExampleLinkData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('example_id')) {
      context.handle(_exampleIdMeta,
          exampleId.isAcceptableOrUnknown(data['example_id']!, _exampleIdMeta));
    } else if (isInserting) {
      context.missing(_exampleIdMeta);
    }
    if (data.containsKey('lexeme_id')) {
      context.handle(_lexemeIdMeta,
          lexemeId.isAcceptableOrUnknown(data['lexeme_id']!, _lexemeIdMeta));
    } else if (isInserting) {
      context.missing(_lexemeIdMeta);
    }
    if (data.containsKey('rank')) {
      context.handle(
          _rankMeta, rank.isAcceptableOrUnknown(data['rank']!, _rankMeta));
    } else if (isInserting) {
      context.missing(_rankMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {lexemeId, exampleId};
  @override
  ExampleLinkData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExampleLinkData(
      exampleId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}example_id'])!,
      lexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lexeme_id'])!,
      rank: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rank'])!,
    );
  }

  @override
  ExampleLink createAlias(String alias) {
    return ExampleLink(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints =>
      const ['PRIMARY KEY(lexeme_id, example_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class ExampleLinkData extends DataClass implements Insertable<ExampleLinkData> {
  final String exampleId;
  final String lexemeId;
  final int rank;
  const ExampleLinkData(
      {required this.exampleId, required this.lexemeId, required this.rank});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['example_id'] = Variable<String>(exampleId);
    map['lexeme_id'] = Variable<String>(lexemeId);
    map['rank'] = Variable<int>(rank);
    return map;
  }

  ExampleLinkCompanion toCompanion(bool nullToAbsent) {
    return ExampleLinkCompanion(
      exampleId: Value(exampleId),
      lexemeId: Value(lexemeId),
      rank: Value(rank),
    );
  }

  factory ExampleLinkData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExampleLinkData(
      exampleId: serializer.fromJson<String>(json['example_id']),
      lexemeId: serializer.fromJson<String>(json['lexeme_id']),
      rank: serializer.fromJson<int>(json['rank']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'example_id': serializer.toJson<String>(exampleId),
      'lexeme_id': serializer.toJson<String>(lexemeId),
      'rank': serializer.toJson<int>(rank),
    };
  }

  ExampleLinkData copyWith({String? exampleId, String? lexemeId, int? rank}) =>
      ExampleLinkData(
        exampleId: exampleId ?? this.exampleId,
        lexemeId: lexemeId ?? this.lexemeId,
        rank: rank ?? this.rank,
      );
  ExampleLinkData copyWithCompanion(ExampleLinkCompanion data) {
    return ExampleLinkData(
      exampleId: data.exampleId.present ? data.exampleId.value : this.exampleId,
      lexemeId: data.lexemeId.present ? data.lexemeId.value : this.lexemeId,
      rank: data.rank.present ? data.rank.value : this.rank,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExampleLinkData(')
          ..write('exampleId: $exampleId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('rank: $rank')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(exampleId, lexemeId, rank);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExampleLinkData &&
          other.exampleId == this.exampleId &&
          other.lexemeId == this.lexemeId &&
          other.rank == this.rank);
}

class ExampleLinkCompanion extends UpdateCompanion<ExampleLinkData> {
  final Value<String> exampleId;
  final Value<String> lexemeId;
  final Value<int> rank;
  const ExampleLinkCompanion({
    this.exampleId = const Value.absent(),
    this.lexemeId = const Value.absent(),
    this.rank = const Value.absent(),
  });
  ExampleLinkCompanion.insert({
    required String exampleId,
    required String lexemeId,
    required int rank,
  })  : exampleId = Value(exampleId),
        lexemeId = Value(lexemeId),
        rank = Value(rank);
  static Insertable<ExampleLinkData> custom({
    Expression<String>? exampleId,
    Expression<String>? lexemeId,
    Expression<int>? rank,
  }) {
    return RawValuesInsertable({
      if (exampleId != null) 'example_id': exampleId,
      if (lexemeId != null) 'lexeme_id': lexemeId,
      if (rank != null) 'rank': rank,
    });
  }

  ExampleLinkCompanion copyWith(
      {Value<String>? exampleId, Value<String>? lexemeId, Value<int>? rank}) {
    return ExampleLinkCompanion(
      exampleId: exampleId ?? this.exampleId,
      lexemeId: lexemeId ?? this.lexemeId,
      rank: rank ?? this.rank,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (exampleId.present) {
      map['example_id'] = Variable<String>(exampleId.value);
    }
    if (lexemeId.present) {
      map['lexeme_id'] = Variable<String>(lexemeId.value);
    }
    if (rank.present) {
      map['rank'] = Variable<int>(rank.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExampleLinkCompanion(')
          ..write('exampleId: $exampleId, ')
          ..write('lexemeId: $lexemeId, ')
          ..write('rank: $rank')
          ..write(')'))
        .toString();
  }
}

class ExampleTranslation extends Table
    with TableInfo<ExampleTranslation, ExampleTranslationData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ExampleTranslation(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _exampleIdMeta =
      const VerificationMeta('exampleId');
  late final GeneratedColumn<String> exampleId = GeneratedColumn<String>(
      'example_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES example_sentence(stable_id)');
  static const VerificationMeta _translationExampleIdMeta =
      const VerificationMeta('translationExampleId');
  late final GeneratedColumn<String> translationExampleId =
      GeneratedColumn<String>('translation_example_id', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints:
              'NOT NULL REFERENCES example_sentence(stable_id)');
  @override
  List<GeneratedColumn> get $columns => [exampleId, translationExampleId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'example_translation';
  @override
  VerificationContext validateIntegrity(
      Insertable<ExampleTranslationData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('example_id')) {
      context.handle(_exampleIdMeta,
          exampleId.isAcceptableOrUnknown(data['example_id']!, _exampleIdMeta));
    } else if (isInserting) {
      context.missing(_exampleIdMeta);
    }
    if (data.containsKey('translation_example_id')) {
      context.handle(
          _translationExampleIdMeta,
          translationExampleId.isAcceptableOrUnknown(
              data['translation_example_id']!, _translationExampleIdMeta));
    } else if (isInserting) {
      context.missing(_translationExampleIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {exampleId, translationExampleId};
  @override
  ExampleTranslationData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExampleTranslationData(
      exampleId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}example_id'])!,
      translationExampleId: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}translation_example_id'])!,
    );
  }

  @override
  ExampleTranslation createAlias(String alias) {
    return ExampleTranslation(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints =>
      const ['PRIMARY KEY(example_id, translation_example_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class ExampleTranslationData extends DataClass
    implements Insertable<ExampleTranslationData> {
  final String exampleId;
  final String translationExampleId;
  const ExampleTranslationData(
      {required this.exampleId, required this.translationExampleId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['example_id'] = Variable<String>(exampleId);
    map['translation_example_id'] = Variable<String>(translationExampleId);
    return map;
  }

  ExampleTranslationCompanion toCompanion(bool nullToAbsent) {
    return ExampleTranslationCompanion(
      exampleId: Value(exampleId),
      translationExampleId: Value(translationExampleId),
    );
  }

  factory ExampleTranslationData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExampleTranslationData(
      exampleId: serializer.fromJson<String>(json['example_id']),
      translationExampleId:
          serializer.fromJson<String>(json['translation_example_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'example_id': serializer.toJson<String>(exampleId),
      'translation_example_id': serializer.toJson<String>(translationExampleId),
    };
  }

  ExampleTranslationData copyWith(
          {String? exampleId, String? translationExampleId}) =>
      ExampleTranslationData(
        exampleId: exampleId ?? this.exampleId,
        translationExampleId: translationExampleId ?? this.translationExampleId,
      );
  ExampleTranslationData copyWithCompanion(ExampleTranslationCompanion data) {
    return ExampleTranslationData(
      exampleId: data.exampleId.present ? data.exampleId.value : this.exampleId,
      translationExampleId: data.translationExampleId.present
          ? data.translationExampleId.value
          : this.translationExampleId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExampleTranslationData(')
          ..write('exampleId: $exampleId, ')
          ..write('translationExampleId: $translationExampleId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(exampleId, translationExampleId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExampleTranslationData &&
          other.exampleId == this.exampleId &&
          other.translationExampleId == this.translationExampleId);
}

class ExampleTranslationCompanion
    extends UpdateCompanion<ExampleTranslationData> {
  final Value<String> exampleId;
  final Value<String> translationExampleId;
  const ExampleTranslationCompanion({
    this.exampleId = const Value.absent(),
    this.translationExampleId = const Value.absent(),
  });
  ExampleTranslationCompanion.insert({
    required String exampleId,
    required String translationExampleId,
  })  : exampleId = Value(exampleId),
        translationExampleId = Value(translationExampleId);
  static Insertable<ExampleTranslationData> custom({
    Expression<String>? exampleId,
    Expression<String>? translationExampleId,
  }) {
    return RawValuesInsertable({
      if (exampleId != null) 'example_id': exampleId,
      if (translationExampleId != null)
        'translation_example_id': translationExampleId,
    });
  }

  ExampleTranslationCompanion copyWith(
      {Value<String>? exampleId, Value<String>? translationExampleId}) {
    return ExampleTranslationCompanion(
      exampleId: exampleId ?? this.exampleId,
      translationExampleId: translationExampleId ?? this.translationExampleId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (exampleId.present) {
      map['example_id'] = Variable<String>(exampleId.value);
    }
    if (translationExampleId.present) {
      map['translation_example_id'] =
          Variable<String>(translationExampleId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExampleTranslationCompanion(')
          ..write('exampleId: $exampleId, ')
          ..write('translationExampleId: $translationExampleId')
          ..write(')'))
        .toString();
  }
}

class WordRelation extends Table
    with TableInfo<WordRelation, WordRelationData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WordRelation(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _fromLexemeIdMeta =
      const VerificationMeta('fromLexemeId');
  late final GeneratedColumn<String> fromLexemeId = GeneratedColumn<String>(
      'from_lexeme_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES lexeme(stable_id)');
  static const VerificationMeta _toLexemeIdMeta =
      const VerificationMeta('toLexemeId');
  late final GeneratedColumn<String> toLexemeId = GeneratedColumn<String>(
      'to_lexeme_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES lexeme(stable_id)');
  static const VerificationMeta _relationTypeMeta =
      const VerificationMeta('relationType');
  late final GeneratedColumn<String> relationType = GeneratedColumn<String>(
      'relation_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _sourceRecordIdMeta =
      const VerificationMeta('sourceRecordId');
  late final GeneratedColumn<String> sourceRecordId = GeneratedColumn<String>(
      'source_record_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES source_record(id)');
  @override
  List<GeneratedColumn> get $columns =>
      [stableId, fromLexemeId, toLexemeId, relationType, sourceRecordId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'word_relation';
  @override
  VerificationContext validateIntegrity(Insertable<WordRelationData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('from_lexeme_id')) {
      context.handle(
          _fromLexemeIdMeta,
          fromLexemeId.isAcceptableOrUnknown(
              data['from_lexeme_id']!, _fromLexemeIdMeta));
    } else if (isInserting) {
      context.missing(_fromLexemeIdMeta);
    }
    if (data.containsKey('to_lexeme_id')) {
      context.handle(
          _toLexemeIdMeta,
          toLexemeId.isAcceptableOrUnknown(
              data['to_lexeme_id']!, _toLexemeIdMeta));
    } else if (isInserting) {
      context.missing(_toLexemeIdMeta);
    }
    if (data.containsKey('relation_type')) {
      context.handle(
          _relationTypeMeta,
          relationType.isAcceptableOrUnknown(
              data['relation_type']!, _relationTypeMeta));
    } else if (isInserting) {
      context.missing(_relationTypeMeta);
    }
    if (data.containsKey('source_record_id')) {
      context.handle(
          _sourceRecordIdMeta,
          sourceRecordId.isAcceptableOrUnknown(
              data['source_record_id']!, _sourceRecordIdMeta));
    } else if (isInserting) {
      context.missing(_sourceRecordIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stableId};
  @override
  WordRelationData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordRelationData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      fromLexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}from_lexeme_id'])!,
      toLexemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}to_lexeme_id'])!,
      relationType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}relation_type'])!,
      sourceRecordId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_record_id'])!,
    );
  }

  @override
  WordRelation createAlias(String alias) {
    return WordRelation(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WordRelationData extends DataClass
    implements Insertable<WordRelationData> {
  final String stableId;
  final String fromLexemeId;
  final String toLexemeId;
  final String relationType;
  final String sourceRecordId;
  const WordRelationData(
      {required this.stableId,
      required this.fromLexemeId,
      required this.toLexemeId,
      required this.relationType,
      required this.sourceRecordId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['from_lexeme_id'] = Variable<String>(fromLexemeId);
    map['to_lexeme_id'] = Variable<String>(toLexemeId);
    map['relation_type'] = Variable<String>(relationType);
    map['source_record_id'] = Variable<String>(sourceRecordId);
    return map;
  }

  WordRelationCompanion toCompanion(bool nullToAbsent) {
    return WordRelationCompanion(
      stableId: Value(stableId),
      fromLexemeId: Value(fromLexemeId),
      toLexemeId: Value(toLexemeId),
      relationType: Value(relationType),
      sourceRecordId: Value(sourceRecordId),
    );
  }

  factory WordRelationData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordRelationData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      fromLexemeId: serializer.fromJson<String>(json['from_lexeme_id']),
      toLexemeId: serializer.fromJson<String>(json['to_lexeme_id']),
      relationType: serializer.fromJson<String>(json['relation_type']),
      sourceRecordId: serializer.fromJson<String>(json['source_record_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'from_lexeme_id': serializer.toJson<String>(fromLexemeId),
      'to_lexeme_id': serializer.toJson<String>(toLexemeId),
      'relation_type': serializer.toJson<String>(relationType),
      'source_record_id': serializer.toJson<String>(sourceRecordId),
    };
  }

  WordRelationData copyWith(
          {String? stableId,
          String? fromLexemeId,
          String? toLexemeId,
          String? relationType,
          String? sourceRecordId}) =>
      WordRelationData(
        stableId: stableId ?? this.stableId,
        fromLexemeId: fromLexemeId ?? this.fromLexemeId,
        toLexemeId: toLexemeId ?? this.toLexemeId,
        relationType: relationType ?? this.relationType,
        sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      );
  WordRelationData copyWithCompanion(WordRelationCompanion data) {
    return WordRelationData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      fromLexemeId: data.fromLexemeId.present
          ? data.fromLexemeId.value
          : this.fromLexemeId,
      toLexemeId:
          data.toLexemeId.present ? data.toLexemeId.value : this.toLexemeId,
      relationType: data.relationType.present
          ? data.relationType.value
          : this.relationType,
      sourceRecordId: data.sourceRecordId.present
          ? data.sourceRecordId.value
          : this.sourceRecordId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordRelationData(')
          ..write('stableId: $stableId, ')
          ..write('fromLexemeId: $fromLexemeId, ')
          ..write('toLexemeId: $toLexemeId, ')
          ..write('relationType: $relationType, ')
          ..write('sourceRecordId: $sourceRecordId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      stableId, fromLexemeId, toLexemeId, relationType, sourceRecordId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordRelationData &&
          other.stableId == this.stableId &&
          other.fromLexemeId == this.fromLexemeId &&
          other.toLexemeId == this.toLexemeId &&
          other.relationType == this.relationType &&
          other.sourceRecordId == this.sourceRecordId);
}

class WordRelationCompanion extends UpdateCompanion<WordRelationData> {
  final Value<String> stableId;
  final Value<String> fromLexemeId;
  final Value<String> toLexemeId;
  final Value<String> relationType;
  final Value<String> sourceRecordId;
  final Value<int> rowid;
  const WordRelationCompanion({
    this.stableId = const Value.absent(),
    this.fromLexemeId = const Value.absent(),
    this.toLexemeId = const Value.absent(),
    this.relationType = const Value.absent(),
    this.sourceRecordId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WordRelationCompanion.insert({
    required String stableId,
    required String fromLexemeId,
    required String toLexemeId,
    required String relationType,
    required String sourceRecordId,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        fromLexemeId = Value(fromLexemeId),
        toLexemeId = Value(toLexemeId),
        relationType = Value(relationType),
        sourceRecordId = Value(sourceRecordId);
  static Insertable<WordRelationData> custom({
    Expression<String>? stableId,
    Expression<String>? fromLexemeId,
    Expression<String>? toLexemeId,
    Expression<String>? relationType,
    Expression<String>? sourceRecordId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (fromLexemeId != null) 'from_lexeme_id': fromLexemeId,
      if (toLexemeId != null) 'to_lexeme_id': toLexemeId,
      if (relationType != null) 'relation_type': relationType,
      if (sourceRecordId != null) 'source_record_id': sourceRecordId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WordRelationCompanion copyWith(
      {Value<String>? stableId,
      Value<String>? fromLexemeId,
      Value<String>? toLexemeId,
      Value<String>? relationType,
      Value<String>? sourceRecordId,
      Value<int>? rowid}) {
    return WordRelationCompanion(
      stableId: stableId ?? this.stableId,
      fromLexemeId: fromLexemeId ?? this.fromLexemeId,
      toLexemeId: toLexemeId ?? this.toLexemeId,
      relationType: relationType ?? this.relationType,
      sourceRecordId: sourceRecordId ?? this.sourceRecordId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (fromLexemeId.present) {
      map['from_lexeme_id'] = Variable<String>(fromLexemeId.value);
    }
    if (toLexemeId.present) {
      map['to_lexeme_id'] = Variable<String>(toLexemeId.value);
    }
    if (relationType.present) {
      map['relation_type'] = Variable<String>(relationType.value);
    }
    if (sourceRecordId.present) {
      map['source_record_id'] = Variable<String>(sourceRecordId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordRelationCompanion(')
          ..write('stableId: $stableId, ')
          ..write('fromLexemeId: $fromLexemeId, ')
          ..write('toLexemeId: $toLexemeId, ')
          ..write('relationType: $relationType, ')
          ..write('sourceRecordId: $sourceRecordId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class GrammarLink extends Table with TableInfo<GrammarLink, GrammarLinkData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  GrammarLink(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _wordSenseIdMeta =
      const VerificationMeta('wordSenseId');
  late final GeneratedColumn<String> wordSenseId = GeneratedColumn<String>(
      'word_sense_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES word_sense(stable_id)');
  static const VerificationMeta _grammarRuleIdMeta =
      const VerificationMeta('grammarRuleId');
  late final GeneratedColumn<String> grammarRuleId = GeneratedColumn<String>(
      'grammar_rule_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [wordSenseId, grammarRuleId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grammar_link';
  @override
  VerificationContext validateIntegrity(Insertable<GrammarLinkData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('word_sense_id')) {
      context.handle(
          _wordSenseIdMeta,
          wordSenseId.isAcceptableOrUnknown(
              data['word_sense_id']!, _wordSenseIdMeta));
    } else if (isInserting) {
      context.missing(_wordSenseIdMeta);
    }
    if (data.containsKey('grammar_rule_id')) {
      context.handle(
          _grammarRuleIdMeta,
          grammarRuleId.isAcceptableOrUnknown(
              data['grammar_rule_id']!, _grammarRuleIdMeta));
    } else if (isInserting) {
      context.missing(_grammarRuleIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {wordSenseId, grammarRuleId};
  @override
  GrammarLinkData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GrammarLinkData(
      wordSenseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_sense_id'])!,
      grammarRuleId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}grammar_rule_id'])!,
    );
  }

  @override
  GrammarLink createAlias(String alias) {
    return GrammarLink(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints =>
      const ['PRIMARY KEY(word_sense_id, grammar_rule_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class GrammarLinkData extends DataClass implements Insertable<GrammarLinkData> {
  final String wordSenseId;
  final String grammarRuleId;
  const GrammarLinkData(
      {required this.wordSenseId, required this.grammarRuleId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['word_sense_id'] = Variable<String>(wordSenseId);
    map['grammar_rule_id'] = Variable<String>(grammarRuleId);
    return map;
  }

  GrammarLinkCompanion toCompanion(bool nullToAbsent) {
    return GrammarLinkCompanion(
      wordSenseId: Value(wordSenseId),
      grammarRuleId: Value(grammarRuleId),
    );
  }

  factory GrammarLinkData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GrammarLinkData(
      wordSenseId: serializer.fromJson<String>(json['word_sense_id']),
      grammarRuleId: serializer.fromJson<String>(json['grammar_rule_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'word_sense_id': serializer.toJson<String>(wordSenseId),
      'grammar_rule_id': serializer.toJson<String>(grammarRuleId),
    };
  }

  GrammarLinkData copyWith({String? wordSenseId, String? grammarRuleId}) =>
      GrammarLinkData(
        wordSenseId: wordSenseId ?? this.wordSenseId,
        grammarRuleId: grammarRuleId ?? this.grammarRuleId,
      );
  GrammarLinkData copyWithCompanion(GrammarLinkCompanion data) {
    return GrammarLinkData(
      wordSenseId:
          data.wordSenseId.present ? data.wordSenseId.value : this.wordSenseId,
      grammarRuleId: data.grammarRuleId.present
          ? data.grammarRuleId.value
          : this.grammarRuleId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GrammarLinkData(')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('grammarRuleId: $grammarRuleId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(wordSenseId, grammarRuleId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GrammarLinkData &&
          other.wordSenseId == this.wordSenseId &&
          other.grammarRuleId == this.grammarRuleId);
}

class GrammarLinkCompanion extends UpdateCompanion<GrammarLinkData> {
  final Value<String> wordSenseId;
  final Value<String> grammarRuleId;
  final Value<int> rowid;
  const GrammarLinkCompanion({
    this.wordSenseId = const Value.absent(),
    this.grammarRuleId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GrammarLinkCompanion.insert({
    required String wordSenseId,
    required String grammarRuleId,
    this.rowid = const Value.absent(),
  })  : wordSenseId = Value(wordSenseId),
        grammarRuleId = Value(grammarRuleId);
  static Insertable<GrammarLinkData> custom({
    Expression<String>? wordSenseId,
    Expression<String>? grammarRuleId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (wordSenseId != null) 'word_sense_id': wordSenseId,
      if (grammarRuleId != null) 'grammar_rule_id': grammarRuleId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GrammarLinkCompanion copyWith(
      {Value<String>? wordSenseId,
      Value<String>? grammarRuleId,
      Value<int>? rowid}) {
    return GrammarLinkCompanion(
      wordSenseId: wordSenseId ?? this.wordSenseId,
      grammarRuleId: grammarRuleId ?? this.grammarRuleId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (wordSenseId.present) {
      map['word_sense_id'] = Variable<String>(wordSenseId.value);
    }
    if (grammarRuleId.present) {
      map['grammar_rule_id'] = Variable<String>(grammarRuleId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GrammarLinkCompanion(')
          ..write('wordSenseId: $wordSenseId, ')
          ..write('grammarRuleId: $grammarRuleId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class MediaAsset extends Table with TableInfo<MediaAsset, MediaAssetData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  MediaAsset(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _mediaTypeMeta =
      const VerificationMeta('mediaType');
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
      'media_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _licenseIdMeta =
      const VerificationMeta('licenseId');
  late final GeneratedColumn<String> licenseId = GeneratedColumn<String>(
      'license_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _attributionTextMeta =
      const VerificationMeta('attributionText');
  late final GeneratedColumn<String> attributionText = GeneratedColumn<String>(
      'attribution_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _sourceReferenceMeta =
      const VerificationMeta('sourceReference');
  late final GeneratedColumn<String> sourceReference = GeneratedColumn<String>(
      'source_reference', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns =>
      [id, mediaType, licenseId, attributionText, sourceReference];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_asset';
  @override
  VerificationContext validateIntegrity(Insertable<MediaAssetData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('media_type')) {
      context.handle(_mediaTypeMeta,
          mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta));
    } else if (isInserting) {
      context.missing(_mediaTypeMeta);
    }
    if (data.containsKey('license_id')) {
      context.handle(_licenseIdMeta,
          licenseId.isAcceptableOrUnknown(data['license_id']!, _licenseIdMeta));
    } else if (isInserting) {
      context.missing(_licenseIdMeta);
    }
    if (data.containsKey('attribution_text')) {
      context.handle(
          _attributionTextMeta,
          attributionText.isAcceptableOrUnknown(
              data['attribution_text']!, _attributionTextMeta));
    } else if (isInserting) {
      context.missing(_attributionTextMeta);
    }
    if (data.containsKey('source_reference')) {
      context.handle(
          _sourceReferenceMeta,
          sourceReference.isAcceptableOrUnknown(
              data['source_reference']!, _sourceReferenceMeta));
    } else if (isInserting) {
      context.missing(_sourceReferenceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaAssetData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaAssetData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      mediaType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}media_type'])!,
      licenseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}license_id'])!,
      attributionText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}attribution_text'])!,
      sourceReference: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_reference'])!,
    );
  }

  @override
  MediaAsset createAlias(String alias) {
    return MediaAsset(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class MediaAssetData extends DataClass implements Insertable<MediaAssetData> {
  final String id;
  final String mediaType;
  final String licenseId;
  final String attributionText;
  final String sourceReference;
  const MediaAssetData(
      {required this.id,
      required this.mediaType,
      required this.licenseId,
      required this.attributionText,
      required this.sourceReference});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['media_type'] = Variable<String>(mediaType);
    map['license_id'] = Variable<String>(licenseId);
    map['attribution_text'] = Variable<String>(attributionText);
    map['source_reference'] = Variable<String>(sourceReference);
    return map;
  }

  MediaAssetCompanion toCompanion(bool nullToAbsent) {
    return MediaAssetCompanion(
      id: Value(id),
      mediaType: Value(mediaType),
      licenseId: Value(licenseId),
      attributionText: Value(attributionText),
      sourceReference: Value(sourceReference),
    );
  }

  factory MediaAssetData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaAssetData(
      id: serializer.fromJson<String>(json['id']),
      mediaType: serializer.fromJson<String>(json['media_type']),
      licenseId: serializer.fromJson<String>(json['license_id']),
      attributionText: serializer.fromJson<String>(json['attribution_text']),
      sourceReference: serializer.fromJson<String>(json['source_reference']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'media_type': serializer.toJson<String>(mediaType),
      'license_id': serializer.toJson<String>(licenseId),
      'attribution_text': serializer.toJson<String>(attributionText),
      'source_reference': serializer.toJson<String>(sourceReference),
    };
  }

  MediaAssetData copyWith(
          {String? id,
          String? mediaType,
          String? licenseId,
          String? attributionText,
          String? sourceReference}) =>
      MediaAssetData(
        id: id ?? this.id,
        mediaType: mediaType ?? this.mediaType,
        licenseId: licenseId ?? this.licenseId,
        attributionText: attributionText ?? this.attributionText,
        sourceReference: sourceReference ?? this.sourceReference,
      );
  MediaAssetData copyWithCompanion(MediaAssetCompanion data) {
    return MediaAssetData(
      id: data.id.present ? data.id.value : this.id,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      licenseId: data.licenseId.present ? data.licenseId.value : this.licenseId,
      attributionText: data.attributionText.present
          ? data.attributionText.value
          : this.attributionText,
      sourceReference: data.sourceReference.present
          ? data.sourceReference.value
          : this.sourceReference,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaAssetData(')
          ..write('id: $id, ')
          ..write('mediaType: $mediaType, ')
          ..write('licenseId: $licenseId, ')
          ..write('attributionText: $attributionText, ')
          ..write('sourceReference: $sourceReference')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, mediaType, licenseId, attributionText, sourceReference);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaAssetData &&
          other.id == this.id &&
          other.mediaType == this.mediaType &&
          other.licenseId == this.licenseId &&
          other.attributionText == this.attributionText &&
          other.sourceReference == this.sourceReference);
}

class MediaAssetCompanion extends UpdateCompanion<MediaAssetData> {
  final Value<String> id;
  final Value<String> mediaType;
  final Value<String> licenseId;
  final Value<String> attributionText;
  final Value<String> sourceReference;
  final Value<int> rowid;
  const MediaAssetCompanion({
    this.id = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.licenseId = const Value.absent(),
    this.attributionText = const Value.absent(),
    this.sourceReference = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaAssetCompanion.insert({
    required String id,
    required String mediaType,
    required String licenseId,
    required String attributionText,
    required String sourceReference,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        mediaType = Value(mediaType),
        licenseId = Value(licenseId),
        attributionText = Value(attributionText),
        sourceReference = Value(sourceReference);
  static Insertable<MediaAssetData> custom({
    Expression<String>? id,
    Expression<String>? mediaType,
    Expression<String>? licenseId,
    Expression<String>? attributionText,
    Expression<String>? sourceReference,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaType != null) 'media_type': mediaType,
      if (licenseId != null) 'license_id': licenseId,
      if (attributionText != null) 'attribution_text': attributionText,
      if (sourceReference != null) 'source_reference': sourceReference,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaAssetCompanion copyWith(
      {Value<String>? id,
      Value<String>? mediaType,
      Value<String>? licenseId,
      Value<String>? attributionText,
      Value<String>? sourceReference,
      Value<int>? rowid}) {
    return MediaAssetCompanion(
      id: id ?? this.id,
      mediaType: mediaType ?? this.mediaType,
      licenseId: licenseId ?? this.licenseId,
      attributionText: attributionText ?? this.attributionText,
      sourceReference: sourceReference ?? this.sourceReference,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (licenseId.present) {
      map['license_id'] = Variable<String>(licenseId.value);
    }
    if (attributionText.present) {
      map['attribution_text'] = Variable<String>(attributionText.value);
    }
    if (sourceReference.present) {
      map['source_reference'] = Variable<String>(sourceReference.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaAssetCompanion(')
          ..write('id: $id, ')
          ..write('mediaType: $mediaType, ')
          ..write('licenseId: $licenseId, ')
          ..write('attributionText: $attributionText, ')
          ..write('sourceReference: $sourceReference, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class MediaLink extends Table with TableInfo<MediaLink, MediaLinkData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  MediaLink(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityStableIdMeta =
      const VerificationMeta('entityStableId');
  late final GeneratedColumn<String> entityStableId = GeneratedColumn<String>(
      'entity_stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _mediaAssetIdMeta =
      const VerificationMeta('mediaAssetId');
  late final GeneratedColumn<String> mediaAssetId = GeneratedColumn<String>(
      'media_asset_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL REFERENCES media_asset(id)');
  @override
  List<GeneratedColumn> get $columns => [entityStableId, mediaAssetId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_link';
  @override
  VerificationContext validateIntegrity(Insertable<MediaLinkData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity_stable_id')) {
      context.handle(
          _entityStableIdMeta,
          entityStableId.isAcceptableOrUnknown(
              data['entity_stable_id']!, _entityStableIdMeta));
    } else if (isInserting) {
      context.missing(_entityStableIdMeta);
    }
    if (data.containsKey('media_asset_id')) {
      context.handle(
          _mediaAssetIdMeta,
          mediaAssetId.isAcceptableOrUnknown(
              data['media_asset_id']!, _mediaAssetIdMeta));
    } else if (isInserting) {
      context.missing(_mediaAssetIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entityStableId, mediaAssetId};
  @override
  MediaLinkData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaLinkData(
      entityStableId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}entity_stable_id'])!,
      mediaAssetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}media_asset_id'])!,
    );
  }

  @override
  MediaLink createAlias(String alias) {
    return MediaLink(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints =>
      const ['PRIMARY KEY(entity_stable_id, media_asset_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class MediaLinkData extends DataClass implements Insertable<MediaLinkData> {
  final String entityStableId;
  final String mediaAssetId;
  const MediaLinkData(
      {required this.entityStableId, required this.mediaAssetId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity_stable_id'] = Variable<String>(entityStableId);
    map['media_asset_id'] = Variable<String>(mediaAssetId);
    return map;
  }

  MediaLinkCompanion toCompanion(bool nullToAbsent) {
    return MediaLinkCompanion(
      entityStableId: Value(entityStableId),
      mediaAssetId: Value(mediaAssetId),
    );
  }

  factory MediaLinkData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaLinkData(
      entityStableId: serializer.fromJson<String>(json['entity_stable_id']),
      mediaAssetId: serializer.fromJson<String>(json['media_asset_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entity_stable_id': serializer.toJson<String>(entityStableId),
      'media_asset_id': serializer.toJson<String>(mediaAssetId),
    };
  }

  MediaLinkData copyWith({String? entityStableId, String? mediaAssetId}) =>
      MediaLinkData(
        entityStableId: entityStableId ?? this.entityStableId,
        mediaAssetId: mediaAssetId ?? this.mediaAssetId,
      );
  MediaLinkData copyWithCompanion(MediaLinkCompanion data) {
    return MediaLinkData(
      entityStableId: data.entityStableId.present
          ? data.entityStableId.value
          : this.entityStableId,
      mediaAssetId: data.mediaAssetId.present
          ? data.mediaAssetId.value
          : this.mediaAssetId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaLinkData(')
          ..write('entityStableId: $entityStableId, ')
          ..write('mediaAssetId: $mediaAssetId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entityStableId, mediaAssetId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaLinkData &&
          other.entityStableId == this.entityStableId &&
          other.mediaAssetId == this.mediaAssetId);
}

class MediaLinkCompanion extends UpdateCompanion<MediaLinkData> {
  final Value<String> entityStableId;
  final Value<String> mediaAssetId;
  final Value<int> rowid;
  const MediaLinkCompanion({
    this.entityStableId = const Value.absent(),
    this.mediaAssetId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaLinkCompanion.insert({
    required String entityStableId,
    required String mediaAssetId,
    this.rowid = const Value.absent(),
  })  : entityStableId = Value(entityStableId),
        mediaAssetId = Value(mediaAssetId);
  static Insertable<MediaLinkData> custom({
    Expression<String>? entityStableId,
    Expression<String>? mediaAssetId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entityStableId != null) 'entity_stable_id': entityStableId,
      if (mediaAssetId != null) 'media_asset_id': mediaAssetId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaLinkCompanion copyWith(
      {Value<String>? entityStableId,
      Value<String>? mediaAssetId,
      Value<int>? rowid}) {
    return MediaLinkCompanion(
      entityStableId: entityStableId ?? this.entityStableId,
      mediaAssetId: mediaAssetId ?? this.mediaAssetId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entityStableId.present) {
      map['entity_stable_id'] = Variable<String>(entityStableId.value);
    }
    if (mediaAssetId.present) {
      map['media_asset_id'] = Variable<String>(mediaAssetId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaLinkCompanion(')
          ..write('entityStableId: $entityStableId, ')
          ..write('mediaAssetId: $mediaAssetId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DatasetRelease extends Table
    with TableInfo<DatasetRelease, DatasetReleaseData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DatasetRelease(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
      'version', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _checksumMeta =
      const VerificationMeta('checksum');
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
      'checksum', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _publishedAtMeta =
      const VerificationMeta('publishedAt');
  late final GeneratedColumn<int> publishedAt = GeneratedColumn<int>(
      'published_at', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [version, checksum, publishedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dataset_release';
  @override
  VerificationContext validateIntegrity(Insertable<DatasetReleaseData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('checksum')) {
      context.handle(_checksumMeta,
          checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta));
    } else if (isInserting) {
      context.missing(_checksumMeta);
    }
    if (data.containsKey('published_at')) {
      context.handle(
          _publishedAtMeta,
          publishedAt.isAcceptableOrUnknown(
              data['published_at']!, _publishedAtMeta));
    } else if (isInserting) {
      context.missing(_publishedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {version};
  @override
  DatasetReleaseData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DatasetReleaseData(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}version'])!,
      checksum: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}checksum'])!,
      publishedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}published_at'])!,
    );
  }

  @override
  DatasetRelease createAlias(String alias) {
    return DatasetRelease(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class DatasetReleaseData extends DataClass
    implements Insertable<DatasetReleaseData> {
  final String version;
  final String checksum;
  final int publishedAt;
  const DatasetReleaseData(
      {required this.version,
      required this.checksum,
      required this.publishedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<String>(version);
    map['checksum'] = Variable<String>(checksum);
    map['published_at'] = Variable<int>(publishedAt);
    return map;
  }

  DatasetReleaseCompanion toCompanion(bool nullToAbsent) {
    return DatasetReleaseCompanion(
      version: Value(version),
      checksum: Value(checksum),
      publishedAt: Value(publishedAt),
    );
  }

  factory DatasetReleaseData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DatasetReleaseData(
      version: serializer.fromJson<String>(json['version']),
      checksum: serializer.fromJson<String>(json['checksum']),
      publishedAt: serializer.fromJson<int>(json['published_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<String>(version),
      'checksum': serializer.toJson<String>(checksum),
      'published_at': serializer.toJson<int>(publishedAt),
    };
  }

  DatasetReleaseData copyWith(
          {String? version, String? checksum, int? publishedAt}) =>
      DatasetReleaseData(
        version: version ?? this.version,
        checksum: checksum ?? this.checksum,
        publishedAt: publishedAt ?? this.publishedAt,
      );
  DatasetReleaseData copyWithCompanion(DatasetReleaseCompanion data) {
    return DatasetReleaseData(
      version: data.version.present ? data.version.value : this.version,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      publishedAt:
          data.publishedAt.present ? data.publishedAt.value : this.publishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DatasetReleaseData(')
          ..write('version: $version, ')
          ..write('checksum: $checksum, ')
          ..write('publishedAt: $publishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, checksum, publishedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DatasetReleaseData &&
          other.version == this.version &&
          other.checksum == this.checksum &&
          other.publishedAt == this.publishedAt);
}

class DatasetReleaseCompanion extends UpdateCompanion<DatasetReleaseData> {
  final Value<String> version;
  final Value<String> checksum;
  final Value<int> publishedAt;
  final Value<int> rowid;
  const DatasetReleaseCompanion({
    this.version = const Value.absent(),
    this.checksum = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DatasetReleaseCompanion.insert({
    required String version,
    required String checksum,
    required int publishedAt,
    this.rowid = const Value.absent(),
  })  : version = Value(version),
        checksum = Value(checksum),
        publishedAt = Value(publishedAt);
  static Insertable<DatasetReleaseData> custom({
    Expression<String>? version,
    Expression<String>? checksum,
    Expression<int>? publishedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (checksum != null) 'checksum': checksum,
      if (publishedAt != null) 'published_at': publishedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DatasetReleaseCompanion copyWith(
      {Value<String>? version,
      Value<String>? checksum,
      Value<int>? publishedAt,
      Value<int>? rowid}) {
    return DatasetReleaseCompanion(
      version: version ?? this.version,
      checksum: checksum ?? this.checksum,
      publishedAt: publishedAt ?? this.publishedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<int>(publishedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DatasetReleaseCompanion(')
          ..write('version: $version, ')
          ..write('checksum: $checksum, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class IdRemap extends Table with TableInfo<IdRemap, IdRemapData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  IdRemap(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _oldStableIdMeta =
      const VerificationMeta('oldStableId');
  late final GeneratedColumn<String> oldStableId = GeneratedColumn<String>(
      'old_stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _newStableIdMeta =
      const VerificationMeta('newStableId');
  late final GeneratedColumn<String> newStableId = GeneratedColumn<String>(
      'new_stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _datasetReleaseVersionMeta =
      const VerificationMeta('datasetReleaseVersion');
  late final GeneratedColumn<String> datasetReleaseVersion =
      GeneratedColumn<String>('dataset_release_version', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: true,
          $customConstraints: 'NOT NULL REFERENCES dataset_release(version)');
  @override
  List<GeneratedColumn> get $columns =>
      [oldStableId, newStableId, datasetReleaseVersion];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'id_remap';
  @override
  VerificationContext validateIntegrity(Insertable<IdRemapData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('old_stable_id')) {
      context.handle(
          _oldStableIdMeta,
          oldStableId.isAcceptableOrUnknown(
              data['old_stable_id']!, _oldStableIdMeta));
    } else if (isInserting) {
      context.missing(_oldStableIdMeta);
    }
    if (data.containsKey('new_stable_id')) {
      context.handle(
          _newStableIdMeta,
          newStableId.isAcceptableOrUnknown(
              data['new_stable_id']!, _newStableIdMeta));
    } else if (isInserting) {
      context.missing(_newStableIdMeta);
    }
    if (data.containsKey('dataset_release_version')) {
      context.handle(
          _datasetReleaseVersionMeta,
          datasetReleaseVersion.isAcceptableOrUnknown(
              data['dataset_release_version']!, _datasetReleaseVersionMeta));
    } else if (isInserting) {
      context.missing(_datasetReleaseVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {oldStableId};
  @override
  IdRemapData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IdRemapData(
      oldStableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}old_stable_id'])!,
      newStableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}new_stable_id'])!,
      datasetReleaseVersion: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}dataset_release_version'])!,
    );
  }

  @override
  IdRemap createAlias(String alias) {
    return IdRemap(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class IdRemapData extends DataClass implements Insertable<IdRemapData> {
  final String oldStableId;
  final String newStableId;
  final String datasetReleaseVersion;
  const IdRemapData(
      {required this.oldStableId,
      required this.newStableId,
      required this.datasetReleaseVersion});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['old_stable_id'] = Variable<String>(oldStableId);
    map['new_stable_id'] = Variable<String>(newStableId);
    map['dataset_release_version'] = Variable<String>(datasetReleaseVersion);
    return map;
  }

  IdRemapCompanion toCompanion(bool nullToAbsent) {
    return IdRemapCompanion(
      oldStableId: Value(oldStableId),
      newStableId: Value(newStableId),
      datasetReleaseVersion: Value(datasetReleaseVersion),
    );
  }

  factory IdRemapData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IdRemapData(
      oldStableId: serializer.fromJson<String>(json['old_stable_id']),
      newStableId: serializer.fromJson<String>(json['new_stable_id']),
      datasetReleaseVersion:
          serializer.fromJson<String>(json['dataset_release_version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'old_stable_id': serializer.toJson<String>(oldStableId),
      'new_stable_id': serializer.toJson<String>(newStableId),
      'dataset_release_version':
          serializer.toJson<String>(datasetReleaseVersion),
    };
  }

  IdRemapData copyWith(
          {String? oldStableId,
          String? newStableId,
          String? datasetReleaseVersion}) =>
      IdRemapData(
        oldStableId: oldStableId ?? this.oldStableId,
        newStableId: newStableId ?? this.newStableId,
        datasetReleaseVersion:
            datasetReleaseVersion ?? this.datasetReleaseVersion,
      );
  IdRemapData copyWithCompanion(IdRemapCompanion data) {
    return IdRemapData(
      oldStableId:
          data.oldStableId.present ? data.oldStableId.value : this.oldStableId,
      newStableId:
          data.newStableId.present ? data.newStableId.value : this.newStableId,
      datasetReleaseVersion: data.datasetReleaseVersion.present
          ? data.datasetReleaseVersion.value
          : this.datasetReleaseVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IdRemapData(')
          ..write('oldStableId: $oldStableId, ')
          ..write('newStableId: $newStableId, ')
          ..write('datasetReleaseVersion: $datasetReleaseVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(oldStableId, newStableId, datasetReleaseVersion);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IdRemapData &&
          other.oldStableId == this.oldStableId &&
          other.newStableId == this.newStableId &&
          other.datasetReleaseVersion == this.datasetReleaseVersion);
}

class IdRemapCompanion extends UpdateCompanion<IdRemapData> {
  final Value<String> oldStableId;
  final Value<String> newStableId;
  final Value<String> datasetReleaseVersion;
  final Value<int> rowid;
  const IdRemapCompanion({
    this.oldStableId = const Value.absent(),
    this.newStableId = const Value.absent(),
    this.datasetReleaseVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IdRemapCompanion.insert({
    required String oldStableId,
    required String newStableId,
    required String datasetReleaseVersion,
    this.rowid = const Value.absent(),
  })  : oldStableId = Value(oldStableId),
        newStableId = Value(newStableId),
        datasetReleaseVersion = Value(datasetReleaseVersion);
  static Insertable<IdRemapData> custom({
    Expression<String>? oldStableId,
    Expression<String>? newStableId,
    Expression<String>? datasetReleaseVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (oldStableId != null) 'old_stable_id': oldStableId,
      if (newStableId != null) 'new_stable_id': newStableId,
      if (datasetReleaseVersion != null)
        'dataset_release_version': datasetReleaseVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IdRemapCompanion copyWith(
      {Value<String>? oldStableId,
      Value<String>? newStableId,
      Value<String>? datasetReleaseVersion,
      Value<int>? rowid}) {
    return IdRemapCompanion(
      oldStableId: oldStableId ?? this.oldStableId,
      newStableId: newStableId ?? this.newStableId,
      datasetReleaseVersion:
          datasetReleaseVersion ?? this.datasetReleaseVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (oldStableId.present) {
      map['old_stable_id'] = Variable<String>(oldStableId.value);
    }
    if (newStableId.present) {
      map['new_stable_id'] = Variable<String>(newStableId.value);
    }
    if (datasetReleaseVersion.present) {
      map['dataset_release_version'] =
          Variable<String>(datasetReleaseVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IdRemapCompanion(')
          ..write('oldStableId: $oldStableId, ')
          ..write('newStableId: $newStableId, ')
          ..write('datasetReleaseVersion: $datasetReleaseVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PackInfo extends Table with TableInfo<PackInfo, PackInfoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PackInfo(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packIdMeta = const VerificationMeta('packId');
  late final GeneratedColumn<String> packId = GeneratedColumn<String>(
      'pack_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL PRIMARY KEY');
  static const VerificationMeta _packVersionMeta =
      const VerificationMeta('packVersion');
  late final GeneratedColumn<String> packVersion = GeneratedColumn<String>(
      'pack_version', aliasedName, false,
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
  static const VerificationMeta _tierMeta = const VerificationMeta('tier');
  late final GeneratedColumn<String> tier = GeneratedColumn<String>(
      'tier', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _dependsOnMeta =
      const VerificationMeta('dependsOn');
  late final GeneratedColumn<String> dependsOn = GeneratedColumn<String>(
      'depends_on', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NOT NULL DEFAULT \'[]\'',
      defaultValue: const CustomExpression('\'[]\''));
  static const VerificationMeta _sourceReleaseMeta =
      const VerificationMeta('sourceRelease');
  late final GeneratedColumn<String> sourceRelease = GeneratedColumn<String>(
      'source_release', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  static const VerificationMeta _formatVersionMeta =
      const VerificationMeta('formatVersion');
  late final GeneratedColumn<int> formatVersion = GeneratedColumn<int>(
      'format_version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL');
  @override
  List<GeneratedColumn> get $columns => [
        packId,
        packVersion,
        languageCode,
        tier,
        dependsOn,
        sourceRelease,
        formatVersion
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pack_info';
  @override
  VerificationContext validateIntegrity(Insertable<PackInfoData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pack_id')) {
      context.handle(_packIdMeta,
          packId.isAcceptableOrUnknown(data['pack_id']!, _packIdMeta));
    } else if (isInserting) {
      context.missing(_packIdMeta);
    }
    if (data.containsKey('pack_version')) {
      context.handle(
          _packVersionMeta,
          packVersion.isAcceptableOrUnknown(
              data['pack_version']!, _packVersionMeta));
    } else if (isInserting) {
      context.missing(_packVersionMeta);
    }
    if (data.containsKey('language_code')) {
      context.handle(
          _languageCodeMeta,
          languageCode.isAcceptableOrUnknown(
              data['language_code']!, _languageCodeMeta));
    } else if (isInserting) {
      context.missing(_languageCodeMeta);
    }
    if (data.containsKey('tier')) {
      context.handle(
          _tierMeta, tier.isAcceptableOrUnknown(data['tier']!, _tierMeta));
    } else if (isInserting) {
      context.missing(_tierMeta);
    }
    if (data.containsKey('depends_on')) {
      context.handle(_dependsOnMeta,
          dependsOn.isAcceptableOrUnknown(data['depends_on']!, _dependsOnMeta));
    }
    if (data.containsKey('source_release')) {
      context.handle(
          _sourceReleaseMeta,
          sourceRelease.isAcceptableOrUnknown(
              data['source_release']!, _sourceReleaseMeta));
    } else if (isInserting) {
      context.missing(_sourceReleaseMeta);
    }
    if (data.containsKey('format_version')) {
      context.handle(
          _formatVersionMeta,
          formatVersion.isAcceptableOrUnknown(
              data['format_version']!, _formatVersionMeta));
    } else if (isInserting) {
      context.missing(_formatVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packId};
  @override
  PackInfoData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PackInfoData(
      packId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pack_id'])!,
      packVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pack_version'])!,
      languageCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language_code'])!,
      tier: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tier'])!,
      dependsOn: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}depends_on'])!,
      sourceRelease: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source_release'])!,
      formatVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}format_version'])!,
    );
  }

  @override
  PackInfo createAlias(String alias) {
    return PackInfo(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class PackInfoData extends DataClass implements Insertable<PackInfoData> {
  final String packId;
  final String packVersion;
  final String languageCode;
  final String tier;

  /// JSON array of Pack_Ids
  final String dependsOn;
  final String sourceRelease;
  final int formatVersion;
  const PackInfoData(
      {required this.packId,
      required this.packVersion,
      required this.languageCode,
      required this.tier,
      required this.dependsOn,
      required this.sourceRelease,
      required this.formatVersion});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pack_id'] = Variable<String>(packId);
    map['pack_version'] = Variable<String>(packVersion);
    map['language_code'] = Variable<String>(languageCode);
    map['tier'] = Variable<String>(tier);
    map['depends_on'] = Variable<String>(dependsOn);
    map['source_release'] = Variable<String>(sourceRelease);
    map['format_version'] = Variable<int>(formatVersion);
    return map;
  }

  PackInfoCompanion toCompanion(bool nullToAbsent) {
    return PackInfoCompanion(
      packId: Value(packId),
      packVersion: Value(packVersion),
      languageCode: Value(languageCode),
      tier: Value(tier),
      dependsOn: Value(dependsOn),
      sourceRelease: Value(sourceRelease),
      formatVersion: Value(formatVersion),
    );
  }

  factory PackInfoData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PackInfoData(
      packId: serializer.fromJson<String>(json['pack_id']),
      packVersion: serializer.fromJson<String>(json['pack_version']),
      languageCode: serializer.fromJson<String>(json['language_code']),
      tier: serializer.fromJson<String>(json['tier']),
      dependsOn: serializer.fromJson<String>(json['depends_on']),
      sourceRelease: serializer.fromJson<String>(json['source_release']),
      formatVersion: serializer.fromJson<int>(json['format_version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pack_id': serializer.toJson<String>(packId),
      'pack_version': serializer.toJson<String>(packVersion),
      'language_code': serializer.toJson<String>(languageCode),
      'tier': serializer.toJson<String>(tier),
      'depends_on': serializer.toJson<String>(dependsOn),
      'source_release': serializer.toJson<String>(sourceRelease),
      'format_version': serializer.toJson<int>(formatVersion),
    };
  }

  PackInfoData copyWith(
          {String? packId,
          String? packVersion,
          String? languageCode,
          String? tier,
          String? dependsOn,
          String? sourceRelease,
          int? formatVersion}) =>
      PackInfoData(
        packId: packId ?? this.packId,
        packVersion: packVersion ?? this.packVersion,
        languageCode: languageCode ?? this.languageCode,
        tier: tier ?? this.tier,
        dependsOn: dependsOn ?? this.dependsOn,
        sourceRelease: sourceRelease ?? this.sourceRelease,
        formatVersion: formatVersion ?? this.formatVersion,
      );
  PackInfoData copyWithCompanion(PackInfoCompanion data) {
    return PackInfoData(
      packId: data.packId.present ? data.packId.value : this.packId,
      packVersion:
          data.packVersion.present ? data.packVersion.value : this.packVersion,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      tier: data.tier.present ? data.tier.value : this.tier,
      dependsOn: data.dependsOn.present ? data.dependsOn.value : this.dependsOn,
      sourceRelease: data.sourceRelease.present
          ? data.sourceRelease.value
          : this.sourceRelease,
      formatVersion: data.formatVersion.present
          ? data.formatVersion.value
          : this.formatVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PackInfoData(')
          ..write('packId: $packId, ')
          ..write('packVersion: $packVersion, ')
          ..write('languageCode: $languageCode, ')
          ..write('tier: $tier, ')
          ..write('dependsOn: $dependsOn, ')
          ..write('sourceRelease: $sourceRelease, ')
          ..write('formatVersion: $formatVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(packId, packVersion, languageCode, tier,
      dependsOn, sourceRelease, formatVersion);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PackInfoData &&
          other.packId == this.packId &&
          other.packVersion == this.packVersion &&
          other.languageCode == this.languageCode &&
          other.tier == this.tier &&
          other.dependsOn == this.dependsOn &&
          other.sourceRelease == this.sourceRelease &&
          other.formatVersion == this.formatVersion);
}

class PackInfoCompanion extends UpdateCompanion<PackInfoData> {
  final Value<String> packId;
  final Value<String> packVersion;
  final Value<String> languageCode;
  final Value<String> tier;
  final Value<String> dependsOn;
  final Value<String> sourceRelease;
  final Value<int> formatVersion;
  final Value<int> rowid;
  const PackInfoCompanion({
    this.packId = const Value.absent(),
    this.packVersion = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.tier = const Value.absent(),
    this.dependsOn = const Value.absent(),
    this.sourceRelease = const Value.absent(),
    this.formatVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PackInfoCompanion.insert({
    required String packId,
    required String packVersion,
    required String languageCode,
    required String tier,
    this.dependsOn = const Value.absent(),
    required String sourceRelease,
    required int formatVersion,
    this.rowid = const Value.absent(),
  })  : packId = Value(packId),
        packVersion = Value(packVersion),
        languageCode = Value(languageCode),
        tier = Value(tier),
        sourceRelease = Value(sourceRelease),
        formatVersion = Value(formatVersion);
  static Insertable<PackInfoData> custom({
    Expression<String>? packId,
    Expression<String>? packVersion,
    Expression<String>? languageCode,
    Expression<String>? tier,
    Expression<String>? dependsOn,
    Expression<String>? sourceRelease,
    Expression<int>? formatVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packId != null) 'pack_id': packId,
      if (packVersion != null) 'pack_version': packVersion,
      if (languageCode != null) 'language_code': languageCode,
      if (tier != null) 'tier': tier,
      if (dependsOn != null) 'depends_on': dependsOn,
      if (sourceRelease != null) 'source_release': sourceRelease,
      if (formatVersion != null) 'format_version': formatVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PackInfoCompanion copyWith(
      {Value<String>? packId,
      Value<String>? packVersion,
      Value<String>? languageCode,
      Value<String>? tier,
      Value<String>? dependsOn,
      Value<String>? sourceRelease,
      Value<int>? formatVersion,
      Value<int>? rowid}) {
    return PackInfoCompanion(
      packId: packId ?? this.packId,
      packVersion: packVersion ?? this.packVersion,
      languageCode: languageCode ?? this.languageCode,
      tier: tier ?? this.tier,
      dependsOn: dependsOn ?? this.dependsOn,
      sourceRelease: sourceRelease ?? this.sourceRelease,
      formatVersion: formatVersion ?? this.formatVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packId.present) {
      map['pack_id'] = Variable<String>(packId.value);
    }
    if (packVersion.present) {
      map['pack_version'] = Variable<String>(packVersion.value);
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (tier.present) {
      map['tier'] = Variable<String>(tier.value);
    }
    if (dependsOn.present) {
      map['depends_on'] = Variable<String>(dependsOn.value);
    }
    if (sourceRelease.present) {
      map['source_release'] = Variable<String>(sourceRelease.value);
    }
    if (formatVersion.present) {
      map['format_version'] = Variable<int>(formatVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PackInfoCompanion(')
          ..write('packId: $packId, ')
          ..write('packVersion: $packVersion, ')
          ..write('languageCode: $languageCode, ')
          ..write('tier: $tier, ')
          ..write('dependsOn: $dependsOn, ')
          ..write('sourceRelease: $sourceRelease, ')
          ..write('formatVersion: $formatVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LexemeFts extends Table
    with TableInfo<LexemeFts, LexemeFt>, VirtualTableInfo<LexemeFts, LexemeFt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LexemeFts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  static const VerificationMeta _lemmaMeta = const VerificationMeta('lemma');
  late final GeneratedColumn<String> lemma = GeneratedColumn<String>(
      'lemma', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  static const VerificationMeta _foldedLemmaMeta =
      const VerificationMeta('foldedLemma');
  late final GeneratedColumn<String> foldedLemma = GeneratedColumn<String>(
      'folded_lemma', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  @override
  List<GeneratedColumn> get $columns => [stableId, lemma, foldedLemma];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lexeme_fts';
  @override
  VerificationContext validateIntegrity(Insertable<LexemeFt> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  LexemeFt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LexemeFt(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      lemma: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lemma'])!,
      foldedLemma: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}folded_lemma'])!,
    );
  }

  @override
  LexemeFts createAlias(String alias) {
    return LexemeFts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(stable_id UNINDEXED, lemma, folded_lemma, tokenize = \'unicode61 remove_diacritics 0\')';
}

class LexemeFt extends DataClass implements Insertable<LexemeFt> {
  final String stableId;
  final String lemma;
  final String foldedLemma;
  const LexemeFt(
      {required this.stableId, required this.lemma, required this.foldedLemma});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['lemma'] = Variable<String>(lemma);
    map['folded_lemma'] = Variable<String>(foldedLemma);
    return map;
  }

  LexemeFtsCompanion toCompanion(bool nullToAbsent) {
    return LexemeFtsCompanion(
      stableId: Value(stableId),
      lemma: Value(lemma),
      foldedLemma: Value(foldedLemma),
    );
  }

  factory LexemeFt.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LexemeFt(
      stableId: serializer.fromJson<String>(json['stable_id']),
      lemma: serializer.fromJson<String>(json['lemma']),
      foldedLemma: serializer.fromJson<String>(json['folded_lemma']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'lemma': serializer.toJson<String>(lemma),
      'folded_lemma': serializer.toJson<String>(foldedLemma),
    };
  }

  LexemeFt copyWith({String? stableId, String? lemma, String? foldedLemma}) =>
      LexemeFt(
        stableId: stableId ?? this.stableId,
        lemma: lemma ?? this.lemma,
        foldedLemma: foldedLemma ?? this.foldedLemma,
      );
  LexemeFt copyWithCompanion(LexemeFtsCompanion data) {
    return LexemeFt(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      lemma: data.lemma.present ? data.lemma.value : this.lemma,
      foldedLemma:
          data.foldedLemma.present ? data.foldedLemma.value : this.foldedLemma,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LexemeFt(')
          ..write('stableId: $stableId, ')
          ..write('lemma: $lemma, ')
          ..write('foldedLemma: $foldedLemma')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, lemma, foldedLemma);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LexemeFt &&
          other.stableId == this.stableId &&
          other.lemma == this.lemma &&
          other.foldedLemma == this.foldedLemma);
}

class LexemeFtsCompanion extends UpdateCompanion<LexemeFt> {
  final Value<String> stableId;
  final Value<String> lemma;
  final Value<String> foldedLemma;
  final Value<int> rowid;
  const LexemeFtsCompanion({
    this.stableId = const Value.absent(),
    this.lemma = const Value.absent(),
    this.foldedLemma = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LexemeFtsCompanion.insert({
    required String stableId,
    required String lemma,
    required String foldedLemma,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        lemma = Value(lemma),
        foldedLemma = Value(foldedLemma);
  static Insertable<LexemeFt> custom({
    Expression<String>? stableId,
    Expression<String>? lemma,
    Expression<String>? foldedLemma,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (lemma != null) 'lemma': lemma,
      if (foldedLemma != null) 'folded_lemma': foldedLemma,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LexemeFtsCompanion copyWith(
      {Value<String>? stableId,
      Value<String>? lemma,
      Value<String>? foldedLemma,
      Value<int>? rowid}) {
    return LexemeFtsCompanion(
      stableId: stableId ?? this.stableId,
      lemma: lemma ?? this.lemma,
      foldedLemma: foldedLemma ?? this.foldedLemma,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (lemma.present) {
      map['lemma'] = Variable<String>(lemma.value);
    }
    if (foldedLemma.present) {
      map['folded_lemma'] = Variable<String>(foldedLemma.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LexemeFtsCompanion(')
          ..write('stableId: $stableId, ')
          ..write('lemma: $lemma, ')
          ..write('foldedLemma: $foldedLemma, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TranslationFts extends Table
    with
        TableInfo<TranslationFts, TranslationFt>,
        VirtualTableInfo<TranslationFts, TranslationFt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TranslationFts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  static const VerificationMeta _targetTextMeta =
      const VerificationMeta('targetText');
  late final GeneratedColumn<String> targetText = GeneratedColumn<String>(
      'target_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  static const VerificationMeta _foldedTextMeta =
      const VerificationMeta('foldedText');
  late final GeneratedColumn<String> foldedText = GeneratedColumn<String>(
      'folded_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  @override
  List<GeneratedColumn> get $columns => [stableId, targetText, foldedText];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'translation_fts';
  @override
  VerificationContext validateIntegrity(Insertable<TranslationFt> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('target_text')) {
      context.handle(
          _targetTextMeta,
          targetText.isAcceptableOrUnknown(
              data['target_text']!, _targetTextMeta));
    } else if (isInserting) {
      context.missing(_targetTextMeta);
    }
    if (data.containsKey('folded_text')) {
      context.handle(
          _foldedTextMeta,
          foldedText.isAcceptableOrUnknown(
              data['folded_text']!, _foldedTextMeta));
    } else if (isInserting) {
      context.missing(_foldedTextMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  TranslationFt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TranslationFt(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      targetText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_text'])!,
      foldedText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}folded_text'])!,
    );
  }

  @override
  TranslationFts createAlias(String alias) {
    return TranslationFts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(stable_id UNINDEXED, target_text, folded_text, tokenize = \'unicode61 remove_diacritics 0\')';
}

class TranslationFt extends DataClass implements Insertable<TranslationFt> {
  final String stableId;
  final String targetText;
  final String foldedText;
  const TranslationFt(
      {required this.stableId,
      required this.targetText,
      required this.foldedText});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['target_text'] = Variable<String>(targetText);
    map['folded_text'] = Variable<String>(foldedText);
    return map;
  }

  TranslationFtsCompanion toCompanion(bool nullToAbsent) {
    return TranslationFtsCompanion(
      stableId: Value(stableId),
      targetText: Value(targetText),
      foldedText: Value(foldedText),
    );
  }

  factory TranslationFt.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TranslationFt(
      stableId: serializer.fromJson<String>(json['stable_id']),
      targetText: serializer.fromJson<String>(json['target_text']),
      foldedText: serializer.fromJson<String>(json['folded_text']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'target_text': serializer.toJson<String>(targetText),
      'folded_text': serializer.toJson<String>(foldedText),
    };
  }

  TranslationFt copyWith(
          {String? stableId, String? targetText, String? foldedText}) =>
      TranslationFt(
        stableId: stableId ?? this.stableId,
        targetText: targetText ?? this.targetText,
        foldedText: foldedText ?? this.foldedText,
      );
  TranslationFt copyWithCompanion(TranslationFtsCompanion data) {
    return TranslationFt(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      targetText:
          data.targetText.present ? data.targetText.value : this.targetText,
      foldedText:
          data.foldedText.present ? data.foldedText.value : this.foldedText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TranslationFt(')
          ..write('stableId: $stableId, ')
          ..write('targetText: $targetText, ')
          ..write('foldedText: $foldedText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, targetText, foldedText);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TranslationFt &&
          other.stableId == this.stableId &&
          other.targetText == this.targetText &&
          other.foldedText == this.foldedText);
}

class TranslationFtsCompanion extends UpdateCompanion<TranslationFt> {
  final Value<String> stableId;
  final Value<String> targetText;
  final Value<String> foldedText;
  final Value<int> rowid;
  const TranslationFtsCompanion({
    this.stableId = const Value.absent(),
    this.targetText = const Value.absent(),
    this.foldedText = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TranslationFtsCompanion.insert({
    required String stableId,
    required String targetText,
    required String foldedText,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        targetText = Value(targetText),
        foldedText = Value(foldedText);
  static Insertable<TranslationFt> custom({
    Expression<String>? stableId,
    Expression<String>? targetText,
    Expression<String>? foldedText,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (targetText != null) 'target_text': targetText,
      if (foldedText != null) 'folded_text': foldedText,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TranslationFtsCompanion copyWith(
      {Value<String>? stableId,
      Value<String>? targetText,
      Value<String>? foldedText,
      Value<int>? rowid}) {
    return TranslationFtsCompanion(
      stableId: stableId ?? this.stableId,
      targetText: targetText ?? this.targetText,
      foldedText: foldedText ?? this.foldedText,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (targetText.present) {
      map['target_text'] = Variable<String>(targetText.value);
    }
    if (foldedText.present) {
      map['folded_text'] = Variable<String>(foldedText.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TranslationFtsCompanion(')
          ..write('stableId: $stableId, ')
          ..write('targetText: $targetText, ')
          ..write('foldedText: $foldedText, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DefinitionFts extends Table
    with
        TableInfo<DefinitionFts, DefinitionFt>,
        VirtualTableInfo<DefinitionFts, DefinitionFt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DefinitionFts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  static const VerificationMeta _definitionTextMeta =
      const VerificationMeta('definitionText');
  late final GeneratedColumn<String> definitionText = GeneratedColumn<String>(
      'definition_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  @override
  List<GeneratedColumn> get $columns => [stableId, definitionText];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'definition_fts';
  @override
  VerificationContext validateIntegrity(Insertable<DefinitionFt> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('definition_text')) {
      context.handle(
          _definitionTextMeta,
          definitionText.isAcceptableOrUnknown(
              data['definition_text']!, _definitionTextMeta));
    } else if (isInserting) {
      context.missing(_definitionTextMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  DefinitionFt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DefinitionFt(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      definitionText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}definition_text'])!,
    );
  }

  @override
  DefinitionFts createAlias(String alias) {
    return DefinitionFts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(stable_id UNINDEXED, definition_text, tokenize = \'unicode61 remove_diacritics 0\')';
}

class DefinitionFt extends DataClass implements Insertable<DefinitionFt> {
  final String stableId;
  final String definitionText;
  const DefinitionFt({required this.stableId, required this.definitionText});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['definition_text'] = Variable<String>(definitionText);
    return map;
  }

  DefinitionFtsCompanion toCompanion(bool nullToAbsent) {
    return DefinitionFtsCompanion(
      stableId: Value(stableId),
      definitionText: Value(definitionText),
    );
  }

  factory DefinitionFt.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DefinitionFt(
      stableId: serializer.fromJson<String>(json['stable_id']),
      definitionText: serializer.fromJson<String>(json['definition_text']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'definition_text': serializer.toJson<String>(definitionText),
    };
  }

  DefinitionFt copyWith({String? stableId, String? definitionText}) =>
      DefinitionFt(
        stableId: stableId ?? this.stableId,
        definitionText: definitionText ?? this.definitionText,
      );
  DefinitionFt copyWithCompanion(DefinitionFtsCompanion data) {
    return DefinitionFt(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      definitionText: data.definitionText.present
          ? data.definitionText.value
          : this.definitionText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DefinitionFt(')
          ..write('stableId: $stableId, ')
          ..write('definitionText: $definitionText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, definitionText);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DefinitionFt &&
          other.stableId == this.stableId &&
          other.definitionText == this.definitionText);
}

class DefinitionFtsCompanion extends UpdateCompanion<DefinitionFt> {
  final Value<String> stableId;
  final Value<String> definitionText;
  final Value<int> rowid;
  const DefinitionFtsCompanion({
    this.stableId = const Value.absent(),
    this.definitionText = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DefinitionFtsCompanion.insert({
    required String stableId,
    required String definitionText,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        definitionText = Value(definitionText);
  static Insertable<DefinitionFt> custom({
    Expression<String>? stableId,
    Expression<String>? definitionText,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (definitionText != null) 'definition_text': definitionText,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DefinitionFtsCompanion copyWith(
      {Value<String>? stableId,
      Value<String>? definitionText,
      Value<int>? rowid}) {
    return DefinitionFtsCompanion(
      stableId: stableId ?? this.stableId,
      definitionText: definitionText ?? this.definitionText,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (definitionText.present) {
      map['definition_text'] = Variable<String>(definitionText.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DefinitionFtsCompanion(')
          ..write('stableId: $stableId, ')
          ..write('definitionText: $definitionText, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LemmaTrigram extends Table
    with
        TableInfo<LemmaTrigram, LemmaTrigramData>,
        VirtualTableInfo<LemmaTrigram, LemmaTrigramData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LemmaTrigram(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stableIdMeta =
      const VerificationMeta('stableId');
  late final GeneratedColumn<String> stableId = GeneratedColumn<String>(
      'stable_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  static const VerificationMeta _lemmaMeta = const VerificationMeta('lemma');
  late final GeneratedColumn<String> lemma = GeneratedColumn<String>(
      'lemma', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: '');
  @override
  List<GeneratedColumn> get $columns => [stableId, lemma];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lemma_trigram';
  @override
  VerificationContext validateIntegrity(Insertable<LemmaTrigramData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stable_id')) {
      context.handle(_stableIdMeta,
          stableId.isAcceptableOrUnknown(data['stable_id']!, _stableIdMeta));
    } else if (isInserting) {
      context.missing(_stableIdMeta);
    }
    if (data.containsKey('lemma')) {
      context.handle(
          _lemmaMeta, lemma.isAcceptableOrUnknown(data['lemma']!, _lemmaMeta));
    } else if (isInserting) {
      context.missing(_lemmaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  LemmaTrigramData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LemmaTrigramData(
      stableId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stable_id'])!,
      lemma: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lemma'])!,
    );
  }

  @override
  LemmaTrigram createAlias(String alias) {
    return LemmaTrigram(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(stable_id UNINDEXED, lemma, tokenize = \'trigram\')';
}

class LemmaTrigramData extends DataClass
    implements Insertable<LemmaTrigramData> {
  final String stableId;
  final String lemma;
  const LemmaTrigramData({required this.stableId, required this.lemma});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stable_id'] = Variable<String>(stableId);
    map['lemma'] = Variable<String>(lemma);
    return map;
  }

  LemmaTrigramCompanion toCompanion(bool nullToAbsent) {
    return LemmaTrigramCompanion(
      stableId: Value(stableId),
      lemma: Value(lemma),
    );
  }

  factory LemmaTrigramData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LemmaTrigramData(
      stableId: serializer.fromJson<String>(json['stable_id']),
      lemma: serializer.fromJson<String>(json['lemma']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stable_id': serializer.toJson<String>(stableId),
      'lemma': serializer.toJson<String>(lemma),
    };
  }

  LemmaTrigramData copyWith({String? stableId, String? lemma}) =>
      LemmaTrigramData(
        stableId: stableId ?? this.stableId,
        lemma: lemma ?? this.lemma,
      );
  LemmaTrigramData copyWithCompanion(LemmaTrigramCompanion data) {
    return LemmaTrigramData(
      stableId: data.stableId.present ? data.stableId.value : this.stableId,
      lemma: data.lemma.present ? data.lemma.value : this.lemma,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LemmaTrigramData(')
          ..write('stableId: $stableId, ')
          ..write('lemma: $lemma')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stableId, lemma);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LemmaTrigramData &&
          other.stableId == this.stableId &&
          other.lemma == this.lemma);
}

class LemmaTrigramCompanion extends UpdateCompanion<LemmaTrigramData> {
  final Value<String> stableId;
  final Value<String> lemma;
  final Value<int> rowid;
  const LemmaTrigramCompanion({
    this.stableId = const Value.absent(),
    this.lemma = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LemmaTrigramCompanion.insert({
    required String stableId,
    required String lemma,
    this.rowid = const Value.absent(),
  })  : stableId = Value(stableId),
        lemma = Value(lemma);
  static Insertable<LemmaTrigramData> custom({
    Expression<String>? stableId,
    Expression<String>? lemma,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stableId != null) 'stable_id': stableId,
      if (lemma != null) 'lemma': lemma,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LemmaTrigramCompanion copyWith(
      {Value<String>? stableId, Value<String>? lemma, Value<int>? rowid}) {
    return LemmaTrigramCompanion(
      stableId: stableId ?? this.stableId,
      lemma: lemma ?? this.lemma,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stableId.present) {
      map['stable_id'] = Variable<String>(stableId.value);
    }
    if (lemma.present) {
      map['lemma'] = Variable<String>(lemma.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LemmaTrigramCompanion(')
          ..write('stableId: $stableId, ')
          ..write('lemma: $lemma, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$KnowledgeDatabase extends GeneratedDatabase {
  _$KnowledgeDatabase(QueryExecutor e) : super(e);
  $KnowledgeDatabaseManager get managers => $KnowledgeDatabaseManager(this);
  late final Language language = Language(this);
  late final SourceRecord sourceRecord = SourceRecord(this);
  late final Lexeme lexeme = Lexeme(this);
  late final LexemeForm lexemeForm = LexemeForm(this);
  late final WordSense wordSense = WordSense(this);
  late final Translation translation = Translation(this);
  late final Pronunciation pronunciation = Pronunciation(this);
  late final ExampleSentence exampleSentence = ExampleSentence(this);
  late final ExampleLink exampleLink = ExampleLink(this);
  late final ExampleTranslation exampleTranslation = ExampleTranslation(this);
  late final WordRelation wordRelation = WordRelation(this);
  late final GrammarLink grammarLink = GrammarLink(this);
  late final MediaAsset mediaAsset = MediaAsset(this);
  late final MediaLink mediaLink = MediaLink(this);
  late final DatasetRelease datasetRelease = DatasetRelease(this);
  late final IdRemap idRemap = IdRemap(this);
  late final PackInfo packInfo = PackInfo(this);
  late final Index idxLexemeLemma = Index('idx_lexeme_lemma',
      'CREATE INDEX idx_lexeme_lemma ON lexeme (language_code, lemma)');
  late final Index idxLexemeFoldedLemma = Index('idx_lexeme_folded_lemma',
      'CREATE INDEX idx_lexeme_folded_lemma ON lexeme (language_code, folded_lemma)');
  late final Index idxLexemeSource = Index('idx_lexeme_source',
      'CREATE INDEX idx_lexeme_source ON lexeme (source_record_id)');
  late final Index idxLexemeFormText = Index('idx_lexeme_form_text',
      'CREATE INDEX idx_lexeme_form_text ON lexeme_form (form_text)');
  late final Index idxLexemeFormLexeme = Index('idx_lexeme_form_lexeme',
      'CREATE INDEX idx_lexeme_form_lexeme ON lexeme_form (lexeme_id)');
  late final Index idxWordSenseLexeme = Index('idx_word_sense_lexeme',
      'CREATE INDEX idx_word_sense_lexeme ON word_sense (lexeme_id, sense_order)');
  late final Index idxTranslationSense = Index('idx_translation_sense',
      'CREATE INDEX idx_translation_sense ON translation (word_sense_id)');
  late final Index idxTranslationLexeme = Index('idx_translation_lexeme',
      'CREATE INDEX idx_translation_lexeme ON translation (lexeme_id)');
  late final Index idxTranslationTarget = Index('idx_translation_target',
      'CREATE INDEX idx_translation_target ON translation (target_language_code, target_text)');
  late final Index idxTranslationFolded = Index('idx_translation_folded',
      'CREATE INDEX idx_translation_folded ON translation (target_language_code, folded_target_text)');
  late final Index idxPronunciationLexeme = Index('idx_pronunciation_lexeme',
      'CREATE INDEX idx_pronunciation_lexeme ON pronunciation (lexeme_id)');
  late final Index idxPronunciationForm = Index('idx_pronunciation_form',
      'CREATE INDEX idx_pronunciation_form ON pronunciation (lexeme_form_id)');
  late final Index idxExampleSense = Index('idx_example_sense',
      'CREATE INDEX idx_example_sense ON example_sentence (word_sense_id)');
  late final Index idxExampleLexeme = Index('idx_example_lexeme',
      'CREATE INDEX idx_example_lexeme ON example_sentence (lexeme_id)');
  late final Index idxExampleLinkExample = Index('idx_example_link_example',
      'CREATE INDEX idx_example_link_example ON example_link (example_id)');
  late final Index idxRelationFrom = Index('idx_relation_from',
      'CREATE INDEX idx_relation_from ON word_relation (from_lexeme_id, relation_type)');
  late final Index idxRelationTo = Index('idx_relation_to',
      'CREATE INDEX idx_relation_to ON word_relation (to_lexeme_id)');
  late final Index idxGrammarLinkRule = Index('idx_grammar_link_rule',
      'CREATE INDEX idx_grammar_link_rule ON grammar_link (grammar_rule_id)');
  late final Index idxMediaLinkAsset = Index('idx_media_link_asset',
      'CREATE INDEX idx_media_link_asset ON media_link (media_asset_id)');
  late final Index idxIdRemapRelease = Index('idx_id_remap_release',
      'CREATE INDEX idx_id_remap_release ON id_remap (dataset_release_version)');
  late final LexemeFts lexemeFts = LexemeFts(this);
  late final TranslationFts translationFts = TranslationFts(this);
  late final DefinitionFts definitionFts = DefinitionFts(this);
  late final LemmaTrigram lemmaTrigram = LemmaTrigram(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        language,
        sourceRecord,
        lexeme,
        lexemeForm,
        wordSense,
        translation,
        pronunciation,
        exampleSentence,
        exampleLink,
        exampleTranslation,
        wordRelation,
        grammarLink,
        mediaAsset,
        mediaLink,
        datasetRelease,
        idRemap,
        packInfo,
        idxLexemeLemma,
        idxLexemeFoldedLemma,
        idxLexemeSource,
        idxLexemeFormText,
        idxLexemeFormLexeme,
        idxWordSenseLexeme,
        idxTranslationSense,
        idxTranslationLexeme,
        idxTranslationTarget,
        idxTranslationFolded,
        idxPronunciationLexeme,
        idxPronunciationForm,
        idxExampleSense,
        idxExampleLexeme,
        idxExampleLinkExample,
        idxRelationFrom,
        idxRelationTo,
        idxGrammarLinkRule,
        idxMediaLinkAsset,
        idxIdRemapRelease,
        lexemeFts,
        translationFts,
        definitionFts,
        lemmaTrigram
      ];
}

typedef $LanguageCreateCompanionBuilder = LanguageCompanion Function({
  required String code,
  required String name,
  Value<int> rowid,
});
typedef $LanguageUpdateCompanionBuilder = LanguageCompanion Function({
  Value<String> code,
  Value<String> name,
  Value<int> rowid,
});

final class $LanguageReferences
    extends BaseReferences<_$KnowledgeDatabase, Language, LanguageData> {
  $LanguageReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<Lexeme, List<LexemeData>> _lexemeRefsTable(
          _$KnowledgeDatabase db) =>
      MultiTypedResultKey.fromTable(db.lexeme,
          aliasName:
              $_aliasNameGenerator(db.language.code, db.lexeme.languageCode));

  $LexemeProcessedTableManager get lexemeRefs {
    final manager = $LexemeTableManager($_db, $_db.lexeme).filter(
        (f) => f.languageCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_lexemeRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<WordSense, List<WordSenseData>>
      _wordSenseRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.wordSense,
              aliasName: $_aliasNameGenerator(
                  db.language.code, db.wordSense.definitionLanguageCode));

  $WordSenseProcessedTableManager get wordSenseRefs {
    final manager = $WordSenseTableManager($_db, $_db.wordSense).filter((f) =>
        f.definitionLanguageCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_wordSenseRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Translation, List<TranslationData>>
      _translationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.translation,
              aliasName: $_aliasNameGenerator(
                  db.language.code, db.translation.targetLanguageCode));

  $TranslationProcessedTableManager get translationRefs {
    final manager = $TranslationTableManager($_db, $_db.translation).filter(
        (f) =>
            f.targetLanguageCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_translationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<ExampleSentence, List<ExampleSentenceData>>
      _exampleSentenceRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.exampleSentence,
              aliasName: $_aliasNameGenerator(
                  db.language.code, db.exampleSentence.languageCode));

  $ExampleSentenceProcessedTableManager get exampleSentenceRefs {
    final manager = $ExampleSentenceTableManager($_db, $_db.exampleSentence)
        .filter((f) =>
            f.languageCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache =
        $_typedResult.readTableOrNull(_exampleSentenceRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $LanguageFilterComposer extends Composer<_$KnowledgeDatabase, Language> {
  $LanguageFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  Expression<bool> lexemeRefs(
      Expression<bool> Function($LexemeFilterComposer f) f) {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.languageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> wordSenseRefs(
      Expression<bool> Function($WordSenseFilterComposer f) f) {
    final $WordSenseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.definitionLanguageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseFilterComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> translationRefs(
      Expression<bool> Function($TranslationFilterComposer f) f) {
    final $TranslationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.targetLanguageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationFilterComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> exampleSentenceRefs(
      Expression<bool> Function($ExampleSentenceFilterComposer f) f) {
    final $ExampleSentenceFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.languageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceFilterComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $LanguageOrderingComposer
    extends Composer<_$KnowledgeDatabase, Language> {
  $LanguageOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));
}

class $LanguageAnnotationComposer
    extends Composer<_$KnowledgeDatabase, Language> {
  $LanguageAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  Expression<T> lexemeRefs<T extends Object>(
      Expression<T> Function($LexemeAnnotationComposer a) f) {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.languageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> wordSenseRefs<T extends Object>(
      Expression<T> Function($WordSenseAnnotationComposer a) f) {
    final $WordSenseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.definitionLanguageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseAnnotationComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> translationRefs<T extends Object>(
      Expression<T> Function($TranslationAnnotationComposer a) f) {
    final $TranslationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.targetLanguageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationAnnotationComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> exampleSentenceRefs<T extends Object>(
      Expression<T> Function($ExampleSentenceAnnotationComposer a) f) {
    final $ExampleSentenceAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.code,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.languageCode,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceAnnotationComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $LanguageTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    Language,
    LanguageData,
    $LanguageFilterComposer,
    $LanguageOrderingComposer,
    $LanguageAnnotationComposer,
    $LanguageCreateCompanionBuilder,
    $LanguageUpdateCompanionBuilder,
    (LanguageData, $LanguageReferences),
    LanguageData,
    PrefetchHooks Function(
        {bool lexemeRefs,
        bool wordSenseRefs,
        bool translationRefs,
        bool exampleSentenceRefs})> {
  $LanguageTableManager(_$KnowledgeDatabase db, Language table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LanguageFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LanguageOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LanguageAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> code = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LanguageCompanion(
            code: code,
            name: name,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String code,
            required String name,
            Value<int> rowid = const Value.absent(),
          }) =>
              LanguageCompanion.insert(
            code: code,
            name: name,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $LanguageReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {lexemeRefs = false,
              wordSenseRefs = false,
              translationRefs = false,
              exampleSentenceRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (lexemeRefs) db.lexeme,
                if (wordSenseRefs) db.wordSense,
                if (translationRefs) db.translation,
                if (exampleSentenceRefs) db.exampleSentence
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (lexemeRefs)
                    await $_getPrefetchedData<LanguageData, Language,
                            LexemeData>(
                        currentTable: table,
                        referencedTable:
                            $LanguageReferences._lexemeRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LanguageReferences(db, table, p0).lexemeRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.languageCode == item.code),
                        typedResults: items),
                  if (wordSenseRefs)
                    await $_getPrefetchedData<LanguageData, Language,
                            WordSenseData>(
                        currentTable: table,
                        referencedTable:
                            $LanguageReferences._wordSenseRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LanguageReferences(db, table, p0).wordSenseRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems.where(
                                (e) => e.definitionLanguageCode == item.code),
                        typedResults: items),
                  if (translationRefs)
                    await $_getPrefetchedData<LanguageData, Language,
                            TranslationData>(
                        currentTable: table,
                        referencedTable:
                            $LanguageReferences._translationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LanguageReferences(db, table, p0).translationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems.where(
                                (e) => e.targetLanguageCode == item.code),
                        typedResults: items),
                  if (exampleSentenceRefs)
                    await $_getPrefetchedData<LanguageData, Language,
                            ExampleSentenceData>(
                        currentTable: table,
                        referencedTable:
                            $LanguageReferences._exampleSentenceRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LanguageReferences(db, table, p0)
                                .exampleSentenceRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.languageCode == item.code),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $LanguageProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    Language,
    LanguageData,
    $LanguageFilterComposer,
    $LanguageOrderingComposer,
    $LanguageAnnotationComposer,
    $LanguageCreateCompanionBuilder,
    $LanguageUpdateCompanionBuilder,
    (LanguageData, $LanguageReferences),
    LanguageData,
    PrefetchHooks Function(
        {bool lexemeRefs,
        bool wordSenseRefs,
        bool translationRefs,
        bool exampleSentenceRefs})>;
typedef $SourceRecordCreateCompanionBuilder = SourceRecordCompanion Function({
  required String id,
  required String sourceName,
  required String licenseId,
  required String attributionText,
  required String languageCode,
  required int importTimestamp,
  required String datasetVersion,
  required String verificationStatus,
  required String contentOrigin,
  Value<String> updateHistory,
  Value<int> rowid,
});
typedef $SourceRecordUpdateCompanionBuilder = SourceRecordCompanion Function({
  Value<String> id,
  Value<String> sourceName,
  Value<String> licenseId,
  Value<String> attributionText,
  Value<String> languageCode,
  Value<int> importTimestamp,
  Value<String> datasetVersion,
  Value<String> verificationStatus,
  Value<String> contentOrigin,
  Value<String> updateHistory,
  Value<int> rowid,
});

final class $SourceRecordReferences extends BaseReferences<_$KnowledgeDatabase,
    SourceRecord, SourceRecordData> {
  $SourceRecordReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<Lexeme, List<LexemeData>> _lexemeRefsTable(
          _$KnowledgeDatabase db) =>
      MultiTypedResultKey.fromTable(db.lexeme,
          aliasName: $_aliasNameGenerator(
              db.sourceRecord.id, db.lexeme.sourceRecordId));

  $LexemeProcessedTableManager get lexemeRefs {
    final manager = $LexemeTableManager($_db, $_db.lexeme).filter(
        (f) => f.sourceRecordId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_lexemeRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<WordSense, List<WordSenseData>>
      _wordSenseRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.wordSense,
              aliasName: $_aliasNameGenerator(
                  db.sourceRecord.id, db.wordSense.sourceRecordId));

  $WordSenseProcessedTableManager get wordSenseRefs {
    final manager = $WordSenseTableManager($_db, $_db.wordSense).filter(
        (f) => f.sourceRecordId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_wordSenseRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Translation, List<TranslationData>>
      _translationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.translation,
              aliasName: $_aliasNameGenerator(
                  db.sourceRecord.id, db.translation.sourceRecordId));

  $TranslationProcessedTableManager get translationRefs {
    final manager = $TranslationTableManager($_db, $_db.translation).filter(
        (f) => f.sourceRecordId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_translationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Pronunciation, List<PronunciationData>>
      _pronunciationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.pronunciation,
              aliasName: $_aliasNameGenerator(
                  db.sourceRecord.id, db.pronunciation.sourceRecordId));

  $PronunciationProcessedTableManager get pronunciationRefs {
    final manager = $PronunciationTableManager($_db, $_db.pronunciation).filter(
        (f) => f.sourceRecordId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_pronunciationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<ExampleSentence, List<ExampleSentenceData>>
      _exampleSentenceRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.exampleSentence,
              aliasName: $_aliasNameGenerator(
                  db.sourceRecord.id, db.exampleSentence.sourceRecordId));

  $ExampleSentenceProcessedTableManager get exampleSentenceRefs {
    final manager = $ExampleSentenceTableManager($_db, $_db.exampleSentence)
        .filter(
            (f) => f.sourceRecordId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_exampleSentenceRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<WordRelation, List<WordRelationData>>
      _wordRelationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.wordRelation,
              aliasName: $_aliasNameGenerator(
                  db.sourceRecord.id, db.wordRelation.sourceRecordId));

  $WordRelationProcessedTableManager get wordRelationRefs {
    final manager = $WordRelationTableManager($_db, $_db.wordRelation).filter(
        (f) => f.sourceRecordId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_wordRelationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $SourceRecordFilterComposer
    extends Composer<_$KnowledgeDatabase, SourceRecord> {
  $SourceRecordFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceName => $composableBuilder(
      column: $table.sourceName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get licenseId => $composableBuilder(
      column: $table.licenseId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get attributionText => $composableBuilder(
      column: $table.attributionText,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get importTimestamp => $composableBuilder(
      column: $table.importTimestamp,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get datasetVersion => $composableBuilder(
      column: $table.datasetVersion,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get verificationStatus => $composableBuilder(
      column: $table.verificationStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contentOrigin => $composableBuilder(
      column: $table.contentOrigin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get updateHistory => $composableBuilder(
      column: $table.updateHistory, builder: (column) => ColumnFilters(column));

  Expression<bool> lexemeRefs(
      Expression<bool> Function($LexemeFilterComposer f) f) {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> wordSenseRefs(
      Expression<bool> Function($WordSenseFilterComposer f) f) {
    final $WordSenseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseFilterComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> translationRefs(
      Expression<bool> Function($TranslationFilterComposer f) f) {
    final $TranslationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationFilterComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> pronunciationRefs(
      Expression<bool> Function($PronunciationFilterComposer f) f) {
    final $PronunciationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.pronunciation,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $PronunciationFilterComposer(
              $db: $db,
              $table: $db.pronunciation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> exampleSentenceRefs(
      Expression<bool> Function($ExampleSentenceFilterComposer f) f) {
    final $ExampleSentenceFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceFilterComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> wordRelationRefs(
      Expression<bool> Function($WordRelationFilterComposer f) f) {
    final $WordRelationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordRelation,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordRelationFilterComposer(
              $db: $db,
              $table: $db.wordRelation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $SourceRecordOrderingComposer
    extends Composer<_$KnowledgeDatabase, SourceRecord> {
  $SourceRecordOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceName => $composableBuilder(
      column: $table.sourceName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get licenseId => $composableBuilder(
      column: $table.licenseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get attributionText => $composableBuilder(
      column: $table.attributionText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get languageCode => $composableBuilder(
      column: $table.languageCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get importTimestamp => $composableBuilder(
      column: $table.importTimestamp,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get datasetVersion => $composableBuilder(
      column: $table.datasetVersion,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get verificationStatus => $composableBuilder(
      column: $table.verificationStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentOrigin => $composableBuilder(
      column: $table.contentOrigin,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get updateHistory => $composableBuilder(
      column: $table.updateHistory,
      builder: (column) => ColumnOrderings(column));
}

class $SourceRecordAnnotationComposer
    extends Composer<_$KnowledgeDatabase, SourceRecord> {
  $SourceRecordAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceName => $composableBuilder(
      column: $table.sourceName, builder: (column) => column);

  GeneratedColumn<String> get licenseId =>
      $composableBuilder(column: $table.licenseId, builder: (column) => column);

  GeneratedColumn<String> get attributionText => $composableBuilder(
      column: $table.attributionText, builder: (column) => column);

  GeneratedColumn<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => column);

  GeneratedColumn<int> get importTimestamp => $composableBuilder(
      column: $table.importTimestamp, builder: (column) => column);

  GeneratedColumn<String> get datasetVersion => $composableBuilder(
      column: $table.datasetVersion, builder: (column) => column);

  GeneratedColumn<String> get verificationStatus => $composableBuilder(
      column: $table.verificationStatus, builder: (column) => column);

  GeneratedColumn<String> get contentOrigin => $composableBuilder(
      column: $table.contentOrigin, builder: (column) => column);

  GeneratedColumn<String> get updateHistory => $composableBuilder(
      column: $table.updateHistory, builder: (column) => column);

  Expression<T> lexemeRefs<T extends Object>(
      Expression<T> Function($LexemeAnnotationComposer a) f) {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> wordSenseRefs<T extends Object>(
      Expression<T> Function($WordSenseAnnotationComposer a) f) {
    final $WordSenseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseAnnotationComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> translationRefs<T extends Object>(
      Expression<T> Function($TranslationAnnotationComposer a) f) {
    final $TranslationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationAnnotationComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> pronunciationRefs<T extends Object>(
      Expression<T> Function($PronunciationAnnotationComposer a) f) {
    final $PronunciationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.pronunciation,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $PronunciationAnnotationComposer(
              $db: $db,
              $table: $db.pronunciation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> exampleSentenceRefs<T extends Object>(
      Expression<T> Function($ExampleSentenceAnnotationComposer a) f) {
    final $ExampleSentenceAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceAnnotationComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> wordRelationRefs<T extends Object>(
      Expression<T> Function($WordRelationAnnotationComposer a) f) {
    final $WordRelationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordRelation,
        getReferencedColumn: (t) => t.sourceRecordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordRelationAnnotationComposer(
              $db: $db,
              $table: $db.wordRelation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $SourceRecordTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    SourceRecord,
    SourceRecordData,
    $SourceRecordFilterComposer,
    $SourceRecordOrderingComposer,
    $SourceRecordAnnotationComposer,
    $SourceRecordCreateCompanionBuilder,
    $SourceRecordUpdateCompanionBuilder,
    (SourceRecordData, $SourceRecordReferences),
    SourceRecordData,
    PrefetchHooks Function(
        {bool lexemeRefs,
        bool wordSenseRefs,
        bool translationRefs,
        bool pronunciationRefs,
        bool exampleSentenceRefs,
        bool wordRelationRefs})> {
  $SourceRecordTableManager(_$KnowledgeDatabase db, SourceRecord table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SourceRecordFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SourceRecordOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SourceRecordAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> sourceName = const Value.absent(),
            Value<String> licenseId = const Value.absent(),
            Value<String> attributionText = const Value.absent(),
            Value<String> languageCode = const Value.absent(),
            Value<int> importTimestamp = const Value.absent(),
            Value<String> datasetVersion = const Value.absent(),
            Value<String> verificationStatus = const Value.absent(),
            Value<String> contentOrigin = const Value.absent(),
            Value<String> updateHistory = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SourceRecordCompanion(
            id: id,
            sourceName: sourceName,
            licenseId: licenseId,
            attributionText: attributionText,
            languageCode: languageCode,
            importTimestamp: importTimestamp,
            datasetVersion: datasetVersion,
            verificationStatus: verificationStatus,
            contentOrigin: contentOrigin,
            updateHistory: updateHistory,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String sourceName,
            required String licenseId,
            required String attributionText,
            required String languageCode,
            required int importTimestamp,
            required String datasetVersion,
            required String verificationStatus,
            required String contentOrigin,
            Value<String> updateHistory = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SourceRecordCompanion.insert(
            id: id,
            sourceName: sourceName,
            licenseId: licenseId,
            attributionText: attributionText,
            languageCode: languageCode,
            importTimestamp: importTimestamp,
            datasetVersion: datasetVersion,
            verificationStatus: verificationStatus,
            contentOrigin: contentOrigin,
            updateHistory: updateHistory,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $SourceRecordReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {lexemeRefs = false,
              wordSenseRefs = false,
              translationRefs = false,
              pronunciationRefs = false,
              exampleSentenceRefs = false,
              wordRelationRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (lexemeRefs) db.lexeme,
                if (wordSenseRefs) db.wordSense,
                if (translationRefs) db.translation,
                if (pronunciationRefs) db.pronunciation,
                if (exampleSentenceRefs) db.exampleSentence,
                if (wordRelationRefs) db.wordRelation
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (lexemeRefs)
                    await $_getPrefetchedData<SourceRecordData, SourceRecord,
                            LexemeData>(
                        currentTable: table,
                        referencedTable:
                            $SourceRecordReferences._lexemeRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SourceRecordReferences(db, table, p0).lexemeRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.sourceRecordId == item.id),
                        typedResults: items),
                  if (wordSenseRefs)
                    await $_getPrefetchedData<SourceRecordData, SourceRecord,
                            WordSenseData>(
                        currentTable: table,
                        referencedTable:
                            $SourceRecordReferences._wordSenseRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SourceRecordReferences(db, table, p0)
                                .wordSenseRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.sourceRecordId == item.id),
                        typedResults: items),
                  if (translationRefs)
                    await $_getPrefetchedData<SourceRecordData, SourceRecord,
                            TranslationData>(
                        currentTable: table,
                        referencedTable:
                            $SourceRecordReferences._translationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SourceRecordReferences(db, table, p0)
                                .translationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.sourceRecordId == item.id),
                        typedResults: items),
                  if (pronunciationRefs)
                    await $_getPrefetchedData<SourceRecordData, SourceRecord,
                            PronunciationData>(
                        currentTable: table,
                        referencedTable:
                            $SourceRecordReferences._pronunciationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SourceRecordReferences(db, table, p0)
                                .pronunciationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.sourceRecordId == item.id),
                        typedResults: items),
                  if (exampleSentenceRefs)
                    await $_getPrefetchedData<SourceRecordData, SourceRecord,
                            ExampleSentenceData>(
                        currentTable: table,
                        referencedTable: $SourceRecordReferences
                            ._exampleSentenceRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SourceRecordReferences(db, table, p0)
                                .exampleSentenceRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.sourceRecordId == item.id),
                        typedResults: items),
                  if (wordRelationRefs)
                    await $_getPrefetchedData<SourceRecordData, SourceRecord,
                            WordRelationData>(
                        currentTable: table,
                        referencedTable:
                            $SourceRecordReferences._wordRelationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $SourceRecordReferences(db, table, p0)
                                .wordRelationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.sourceRecordId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $SourceRecordProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    SourceRecord,
    SourceRecordData,
    $SourceRecordFilterComposer,
    $SourceRecordOrderingComposer,
    $SourceRecordAnnotationComposer,
    $SourceRecordCreateCompanionBuilder,
    $SourceRecordUpdateCompanionBuilder,
    (SourceRecordData, $SourceRecordReferences),
    SourceRecordData,
    PrefetchHooks Function(
        {bool lexemeRefs,
        bool wordSenseRefs,
        bool translationRefs,
        bool pronunciationRefs,
        bool exampleSentenceRefs,
        bool wordRelationRefs})>;
typedef $LexemeCreateCompanionBuilder = LexemeCompanion Function({
  required String stableId,
  required String lemma,
  required String foldedLemma,
  required String languageCode,
  Value<String?> partOfSpeech,
  required String sourceRecordId,
  Value<int> rowid,
});
typedef $LexemeUpdateCompanionBuilder = LexemeCompanion Function({
  Value<String> stableId,
  Value<String> lemma,
  Value<String> foldedLemma,
  Value<String> languageCode,
  Value<String?> partOfSpeech,
  Value<String> sourceRecordId,
  Value<int> rowid,
});

final class $LexemeReferences
    extends BaseReferences<_$KnowledgeDatabase, Lexeme, LexemeData> {
  $LexemeReferences(super.$_db, super.$_table, super.$_typedResult);

  static Language _languageCodeTable(_$KnowledgeDatabase db) =>
      db.language.createAlias(
          $_aliasNameGenerator(db.lexeme.languageCode, db.language.code));

  $LanguageProcessedTableManager get languageCode {
    final $_column = $_itemColumn<String>('language_code')!;

    final manager = $LanguageTableManager($_db, $_db.language)
        .filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_languageCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static SourceRecord _sourceRecordIdTable(_$KnowledgeDatabase db) =>
      db.sourceRecord.createAlias(
          $_aliasNameGenerator(db.lexeme.sourceRecordId, db.sourceRecord.id));

  $SourceRecordProcessedTableManager get sourceRecordId {
    final $_column = $_itemColumn<String>('source_record_id')!;

    final manager = $SourceRecordTableManager($_db, $_db.sourceRecord)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceRecordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<LexemeForm, List<LexemeFormData>>
      _lexemeFormRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.lexemeForm,
              aliasName: $_aliasNameGenerator(
                  db.lexeme.stableId, db.lexemeForm.lexemeId));

  $LexemeFormProcessedTableManager get lexemeFormRefs {
    final manager = $LexemeFormTableManager($_db, $_db.lexemeForm).filter((f) =>
        f.lexemeId.stableId.sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_lexemeFormRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<WordSense, List<WordSenseData>>
      _wordSenseRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.wordSense,
              aliasName: $_aliasNameGenerator(
                  db.lexeme.stableId, db.wordSense.lexemeId));

  $WordSenseProcessedTableManager get wordSenseRefs {
    final manager = $WordSenseTableManager($_db, $_db.wordSense).filter((f) =>
        f.lexemeId.stableId.sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_wordSenseRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Translation, List<TranslationData>>
      _translationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.translation,
              aliasName: $_aliasNameGenerator(
                  db.lexeme.stableId, db.translation.lexemeId));

  $TranslationProcessedTableManager get translationRefs {
    final manager = $TranslationTableManager($_db, $_db.translation).filter(
        (f) =>
            f.lexemeId.stableId.sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_translationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<Pronunciation, List<PronunciationData>>
      _pronunciationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.pronunciation,
              aliasName: $_aliasNameGenerator(
                  db.lexeme.stableId, db.pronunciation.lexemeId));

  $PronunciationProcessedTableManager get pronunciationRefs {
    final manager = $PronunciationTableManager($_db, $_db.pronunciation).filter(
        (f) =>
            f.lexemeId.stableId.sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_pronunciationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<ExampleSentence, List<ExampleSentenceData>>
      _exampleSentenceRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.exampleSentence,
              aliasName: $_aliasNameGenerator(
                  db.lexeme.stableId, db.exampleSentence.lexemeId));

  $ExampleSentenceProcessedTableManager get exampleSentenceRefs {
    final manager = $ExampleSentenceTableManager($_db, $_db.exampleSentence)
        .filter((f) =>
            f.lexemeId.stableId.sqlEquals($_itemColumn<String>('stable_id')!));

    final cache =
        $_typedResult.readTableOrNull(_exampleSentenceRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<ExampleLink, List<ExampleLinkData>>
      _exampleLinkRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.exampleLink,
              aliasName: $_aliasNameGenerator(
                  db.lexeme.stableId, db.exampleLink.lexemeId));

  $ExampleLinkProcessedTableManager get exampleLinkRefs {
    final manager = $ExampleLinkTableManager($_db, $_db.exampleLink).filter(
        (f) =>
            f.lexemeId.stableId.sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_exampleLinkRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $LexemeFilterComposer extends Composer<_$KnowledgeDatabase, Lexeme> {
  $LexemeFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get partOfSpeech => $composableBuilder(
      column: $table.partOfSpeech, builder: (column) => ColumnFilters(column));

  $LanguageFilterComposer get languageCode {
    final $LanguageFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.languageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageFilterComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordFilterComposer get sourceRecordId {
    final $SourceRecordFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordFilterComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> lexemeFormRefs(
      Expression<bool> Function($LexemeFormFilterComposer f) f) {
    final $LexemeFormFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.lexemeForm,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFormFilterComposer(
              $db: $db,
              $table: $db.lexemeForm,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> wordSenseRefs(
      Expression<bool> Function($WordSenseFilterComposer f) f) {
    final $WordSenseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseFilterComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> translationRefs(
      Expression<bool> Function($TranslationFilterComposer f) f) {
    final $TranslationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationFilterComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> pronunciationRefs(
      Expression<bool> Function($PronunciationFilterComposer f) f) {
    final $PronunciationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.pronunciation,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $PronunciationFilterComposer(
              $db: $db,
              $table: $db.pronunciation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> exampleSentenceRefs(
      Expression<bool> Function($ExampleSentenceFilterComposer f) f) {
    final $ExampleSentenceFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceFilterComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> exampleLinkRefs(
      Expression<bool> Function($ExampleLinkFilterComposer f) f) {
    final $ExampleLinkFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleLink,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleLinkFilterComposer(
              $db: $db,
              $table: $db.exampleLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $LexemeOrderingComposer extends Composer<_$KnowledgeDatabase, Lexeme> {
  $LexemeOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get partOfSpeech => $composableBuilder(
      column: $table.partOfSpeech,
      builder: (column) => ColumnOrderings(column));

  $LanguageOrderingComposer get languageCode {
    final $LanguageOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.languageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageOrderingComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordOrderingComposer get sourceRecordId {
    final $SourceRecordOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordOrderingComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $LexemeAnnotationComposer extends Composer<_$KnowledgeDatabase, Lexeme> {
  $LexemeAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get lemma =>
      $composableBuilder(column: $table.lemma, builder: (column) => column);

  GeneratedColumn<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => column);

  GeneratedColumn<String> get partOfSpeech => $composableBuilder(
      column: $table.partOfSpeech, builder: (column) => column);

  $LanguageAnnotationComposer get languageCode {
    final $LanguageAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.languageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageAnnotationComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordAnnotationComposer get sourceRecordId {
    final $SourceRecordAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordAnnotationComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> lexemeFormRefs<T extends Object>(
      Expression<T> Function($LexemeFormAnnotationComposer a) f) {
    final $LexemeFormAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.lexemeForm,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFormAnnotationComposer(
              $db: $db,
              $table: $db.lexemeForm,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> wordSenseRefs<T extends Object>(
      Expression<T> Function($WordSenseAnnotationComposer a) f) {
    final $WordSenseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseAnnotationComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> translationRefs<T extends Object>(
      Expression<T> Function($TranslationAnnotationComposer a) f) {
    final $TranslationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationAnnotationComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> pronunciationRefs<T extends Object>(
      Expression<T> Function($PronunciationAnnotationComposer a) f) {
    final $PronunciationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.pronunciation,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $PronunciationAnnotationComposer(
              $db: $db,
              $table: $db.pronunciation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> exampleSentenceRefs<T extends Object>(
      Expression<T> Function($ExampleSentenceAnnotationComposer a) f) {
    final $ExampleSentenceAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceAnnotationComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> exampleLinkRefs<T extends Object>(
      Expression<T> Function($ExampleLinkAnnotationComposer a) f) {
    final $ExampleLinkAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleLink,
        getReferencedColumn: (t) => t.lexemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleLinkAnnotationComposer(
              $db: $db,
              $table: $db.exampleLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $LexemeTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    Lexeme,
    LexemeData,
    $LexemeFilterComposer,
    $LexemeOrderingComposer,
    $LexemeAnnotationComposer,
    $LexemeCreateCompanionBuilder,
    $LexemeUpdateCompanionBuilder,
    (LexemeData, $LexemeReferences),
    LexemeData,
    PrefetchHooks Function(
        {bool languageCode,
        bool sourceRecordId,
        bool lexemeFormRefs,
        bool wordSenseRefs,
        bool translationRefs,
        bool pronunciationRefs,
        bool exampleSentenceRefs,
        bool exampleLinkRefs})> {
  $LexemeTableManager(_$KnowledgeDatabase db, Lexeme table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LexemeFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LexemeOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LexemeAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> lemma = const Value.absent(),
            Value<String> foldedLemma = const Value.absent(),
            Value<String> languageCode = const Value.absent(),
            Value<String?> partOfSpeech = const Value.absent(),
            Value<String> sourceRecordId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LexemeCompanion(
            stableId: stableId,
            lemma: lemma,
            foldedLemma: foldedLemma,
            languageCode: languageCode,
            partOfSpeech: partOfSpeech,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String lemma,
            required String foldedLemma,
            required String languageCode,
            Value<String?> partOfSpeech = const Value.absent(),
            required String sourceRecordId,
            Value<int> rowid = const Value.absent(),
          }) =>
              LexemeCompanion.insert(
            stableId: stableId,
            lemma: lemma,
            foldedLemma: foldedLemma,
            languageCode: languageCode,
            partOfSpeech: partOfSpeech,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $LexemeReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {languageCode = false,
              sourceRecordId = false,
              lexemeFormRefs = false,
              wordSenseRefs = false,
              translationRefs = false,
              pronunciationRefs = false,
              exampleSentenceRefs = false,
              exampleLinkRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (lexemeFormRefs) db.lexemeForm,
                if (wordSenseRefs) db.wordSense,
                if (translationRefs) db.translation,
                if (pronunciationRefs) db.pronunciation,
                if (exampleSentenceRefs) db.exampleSentence,
                if (exampleLinkRefs) db.exampleLink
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
                if (languageCode) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.languageCode,
                    referencedTable: $LexemeReferences._languageCodeTable(db),
                    referencedColumn:
                        $LexemeReferences._languageCodeTable(db).code,
                  ) as T;
                }
                if (sourceRecordId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sourceRecordId,
                    referencedTable: $LexemeReferences._sourceRecordIdTable(db),
                    referencedColumn:
                        $LexemeReferences._sourceRecordIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (lexemeFormRefs)
                    await $_getPrefetchedData<LexemeData, Lexeme,
                            LexemeFormData>(
                        currentTable: table,
                        referencedTable:
                            $LexemeReferences._lexemeFormRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LexemeReferences(db, table, p0).lexemeFormRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.lexemeId == item.stableId),
                        typedResults: items),
                  if (wordSenseRefs)
                    await $_getPrefetchedData<LexemeData, Lexeme,
                            WordSenseData>(
                        currentTable: table,
                        referencedTable:
                            $LexemeReferences._wordSenseRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LexemeReferences(db, table, p0).wordSenseRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.lexemeId == item.stableId),
                        typedResults: items),
                  if (translationRefs)
                    await $_getPrefetchedData<LexemeData, Lexeme,
                            TranslationData>(
                        currentTable: table,
                        referencedTable:
                            $LexemeReferences._translationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LexemeReferences(db, table, p0).translationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.lexemeId == item.stableId),
                        typedResults: items),
                  if (pronunciationRefs)
                    await $_getPrefetchedData<LexemeData, Lexeme,
                            PronunciationData>(
                        currentTable: table,
                        referencedTable:
                            $LexemeReferences._pronunciationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LexemeReferences(db, table, p0).pronunciationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.lexemeId == item.stableId),
                        typedResults: items),
                  if (exampleSentenceRefs)
                    await $_getPrefetchedData<LexemeData, Lexeme,
                            ExampleSentenceData>(
                        currentTable: table,
                        referencedTable:
                            $LexemeReferences._exampleSentenceRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LexemeReferences(db, table, p0)
                                .exampleSentenceRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.lexemeId == item.stableId),
                        typedResults: items),
                  if (exampleLinkRefs)
                    await $_getPrefetchedData<LexemeData, Lexeme,
                            ExampleLinkData>(
                        currentTable: table,
                        referencedTable:
                            $LexemeReferences._exampleLinkRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LexemeReferences(db, table, p0).exampleLinkRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.lexemeId == item.stableId),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $LexemeProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    Lexeme,
    LexemeData,
    $LexemeFilterComposer,
    $LexemeOrderingComposer,
    $LexemeAnnotationComposer,
    $LexemeCreateCompanionBuilder,
    $LexemeUpdateCompanionBuilder,
    (LexemeData, $LexemeReferences),
    LexemeData,
    PrefetchHooks Function(
        {bool languageCode,
        bool sourceRecordId,
        bool lexemeFormRefs,
        bool wordSenseRefs,
        bool translationRefs,
        bool pronunciationRefs,
        bool exampleSentenceRefs,
        bool exampleLinkRefs})>;
typedef $LexemeFormCreateCompanionBuilder = LexemeFormCompanion Function({
  required String stableId,
  required String lexemeId,
  required String formText,
  required String kind,
  Value<int> rowid,
});
typedef $LexemeFormUpdateCompanionBuilder = LexemeFormCompanion Function({
  Value<String> stableId,
  Value<String> lexemeId,
  Value<String> formText,
  Value<String> kind,
  Value<int> rowid,
});

final class $LexemeFormReferences
    extends BaseReferences<_$KnowledgeDatabase, LexemeForm, LexemeFormData> {
  $LexemeFormReferences(super.$_db, super.$_table, super.$_typedResult);

  static Lexeme _lexemeIdTable(_$KnowledgeDatabase db) => db.lexeme.createAlias(
      $_aliasNameGenerator(db.lexemeForm.lexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager get lexemeId {
    final $_column = $_itemColumn<String>('lexeme_id')!;

    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<Pronunciation, List<PronunciationData>>
      _pronunciationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.pronunciation,
              aliasName: $_aliasNameGenerator(
                  db.lexemeForm.stableId, db.pronunciation.lexemeFormId));

  $PronunciationProcessedTableManager get pronunciationRefs {
    final manager = $PronunciationTableManager($_db, $_db.pronunciation).filter(
        (f) => f.lexemeFormId.stableId
            .sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_pronunciationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $LexemeFormFilterComposer
    extends Composer<_$KnowledgeDatabase, LexemeForm> {
  $LexemeFormFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get formText => $composableBuilder(
      column: $table.formText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  $LexemeFilterComposer get lexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> pronunciationRefs(
      Expression<bool> Function($PronunciationFilterComposer f) f) {
    final $PronunciationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.pronunciation,
        getReferencedColumn: (t) => t.lexemeFormId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $PronunciationFilterComposer(
              $db: $db,
              $table: $db.pronunciation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $LexemeFormOrderingComposer
    extends Composer<_$KnowledgeDatabase, LexemeForm> {
  $LexemeFormOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get formText => $composableBuilder(
      column: $table.formText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  $LexemeOrderingComposer get lexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $LexemeFormAnnotationComposer
    extends Composer<_$KnowledgeDatabase, LexemeForm> {
  $LexemeFormAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get formText =>
      $composableBuilder(column: $table.formText, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  $LexemeAnnotationComposer get lexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> pronunciationRefs<T extends Object>(
      Expression<T> Function($PronunciationAnnotationComposer a) f) {
    final $PronunciationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.pronunciation,
        getReferencedColumn: (t) => t.lexemeFormId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $PronunciationAnnotationComposer(
              $db: $db,
              $table: $db.pronunciation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $LexemeFormTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    LexemeForm,
    LexemeFormData,
    $LexemeFormFilterComposer,
    $LexemeFormOrderingComposer,
    $LexemeFormAnnotationComposer,
    $LexemeFormCreateCompanionBuilder,
    $LexemeFormUpdateCompanionBuilder,
    (LexemeFormData, $LexemeFormReferences),
    LexemeFormData,
    PrefetchHooks Function({bool lexemeId, bool pronunciationRefs})> {
  $LexemeFormTableManager(_$KnowledgeDatabase db, LexemeForm table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LexemeFormFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LexemeFormOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LexemeFormAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> lexemeId = const Value.absent(),
            Value<String> formText = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LexemeFormCompanion(
            stableId: stableId,
            lexemeId: lexemeId,
            formText: formText,
            kind: kind,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String lexemeId,
            required String formText,
            required String kind,
            Value<int> rowid = const Value.absent(),
          }) =>
              LexemeFormCompanion.insert(
            stableId: stableId,
            lexemeId: lexemeId,
            formText: formText,
            kind: kind,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $LexemeFormReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {lexemeId = false, pronunciationRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (pronunciationRefs) db.pronunciation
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
                if (lexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.lexemeId,
                    referencedTable: $LexemeFormReferences._lexemeIdTable(db),
                    referencedColumn:
                        $LexemeFormReferences._lexemeIdTable(db).stableId,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (pronunciationRefs)
                    await $_getPrefetchedData<LexemeFormData, LexemeForm,
                            PronunciationData>(
                        currentTable: table,
                        referencedTable:
                            $LexemeFormReferences._pronunciationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $LexemeFormReferences(db, table, p0)
                                .pronunciationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.lexemeFormId == item.stableId),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $LexemeFormProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    LexemeForm,
    LexemeFormData,
    $LexemeFormFilterComposer,
    $LexemeFormOrderingComposer,
    $LexemeFormAnnotationComposer,
    $LexemeFormCreateCompanionBuilder,
    $LexemeFormUpdateCompanionBuilder,
    (LexemeFormData, $LexemeFormReferences),
    LexemeFormData,
    PrefetchHooks Function({bool lexemeId, bool pronunciationRefs})>;
typedef $WordSenseCreateCompanionBuilder = WordSenseCompanion Function({
  required String stableId,
  required String lexemeId,
  required String definitionText,
  required String definitionLanguageCode,
  required int senseOrder,
  required String sourceRecordId,
  Value<int> rowid,
});
typedef $WordSenseUpdateCompanionBuilder = WordSenseCompanion Function({
  Value<String> stableId,
  Value<String> lexemeId,
  Value<String> definitionText,
  Value<String> definitionLanguageCode,
  Value<int> senseOrder,
  Value<String> sourceRecordId,
  Value<int> rowid,
});

final class $WordSenseReferences
    extends BaseReferences<_$KnowledgeDatabase, WordSense, WordSenseData> {
  $WordSenseReferences(super.$_db, super.$_table, super.$_typedResult);

  static Lexeme _lexemeIdTable(_$KnowledgeDatabase db) => db.lexeme.createAlias(
      $_aliasNameGenerator(db.wordSense.lexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager get lexemeId {
    final $_column = $_itemColumn<String>('lexeme_id')!;

    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Language _definitionLanguageCodeTable(_$KnowledgeDatabase db) =>
      db.language.createAlias($_aliasNameGenerator(
          db.wordSense.definitionLanguageCode, db.language.code));

  $LanguageProcessedTableManager get definitionLanguageCode {
    final $_column = $_itemColumn<String>('definition_language_code')!;

    final manager = $LanguageTableManager($_db, $_db.language)
        .filter((f) => f.code.sqlEquals($_column));
    final item =
        $_typedResult.readTableOrNull(_definitionLanguageCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static SourceRecord _sourceRecordIdTable(_$KnowledgeDatabase db) =>
      db.sourceRecord.createAlias($_aliasNameGenerator(
          db.wordSense.sourceRecordId, db.sourceRecord.id));

  $SourceRecordProcessedTableManager get sourceRecordId {
    final $_column = $_itemColumn<String>('source_record_id')!;

    final manager = $SourceRecordTableManager($_db, $_db.sourceRecord)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceRecordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<Translation, List<TranslationData>>
      _translationRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.translation,
              aliasName: $_aliasNameGenerator(
                  db.wordSense.stableId, db.translation.wordSenseId));

  $TranslationProcessedTableManager get translationRefs {
    final manager = $TranslationTableManager($_db, $_db.translation).filter(
        (f) => f.wordSenseId.stableId
            .sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_translationRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<ExampleSentence, List<ExampleSentenceData>>
      _exampleSentenceRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.exampleSentence,
              aliasName: $_aliasNameGenerator(
                  db.wordSense.stableId, db.exampleSentence.wordSenseId));

  $ExampleSentenceProcessedTableManager get exampleSentenceRefs {
    final manager = $ExampleSentenceTableManager($_db, $_db.exampleSentence)
        .filter((f) => f.wordSenseId.stableId
            .sqlEquals($_itemColumn<String>('stable_id')!));

    final cache =
        $_typedResult.readTableOrNull(_exampleSentenceRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<GrammarLink, List<GrammarLinkData>>
      _grammarLinkRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.grammarLink,
              aliasName: $_aliasNameGenerator(
                  db.wordSense.stableId, db.grammarLink.wordSenseId));

  $GrammarLinkProcessedTableManager get grammarLinkRefs {
    final manager = $GrammarLinkTableManager($_db, $_db.grammarLink).filter(
        (f) => f.wordSenseId.stableId
            .sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_grammarLinkRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $WordSenseFilterComposer
    extends Composer<_$KnowledgeDatabase, WordSense> {
  $WordSenseFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get definitionText => $composableBuilder(
      column: $table.definitionText,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get senseOrder => $composableBuilder(
      column: $table.senseOrder, builder: (column) => ColumnFilters(column));

  $LexemeFilterComposer get lexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageFilterComposer get definitionLanguageCode {
    final $LanguageFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.definitionLanguageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageFilterComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordFilterComposer get sourceRecordId {
    final $SourceRecordFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordFilterComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> translationRefs(
      Expression<bool> Function($TranslationFilterComposer f) f) {
    final $TranslationFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationFilterComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> exampleSentenceRefs(
      Expression<bool> Function($ExampleSentenceFilterComposer f) f) {
    final $ExampleSentenceFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceFilterComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> grammarLinkRefs(
      Expression<bool> Function($GrammarLinkFilterComposer f) f) {
    final $GrammarLinkFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.grammarLink,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $GrammarLinkFilterComposer(
              $db: $db,
              $table: $db.grammarLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $WordSenseOrderingComposer
    extends Composer<_$KnowledgeDatabase, WordSense> {
  $WordSenseOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get definitionText => $composableBuilder(
      column: $table.definitionText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get senseOrder => $composableBuilder(
      column: $table.senseOrder, builder: (column) => ColumnOrderings(column));

  $LexemeOrderingComposer get lexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageOrderingComposer get definitionLanguageCode {
    final $LanguageOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.definitionLanguageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageOrderingComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordOrderingComposer get sourceRecordId {
    final $SourceRecordOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordOrderingComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $WordSenseAnnotationComposer
    extends Composer<_$KnowledgeDatabase, WordSense> {
  $WordSenseAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get definitionText => $composableBuilder(
      column: $table.definitionText, builder: (column) => column);

  GeneratedColumn<int> get senseOrder => $composableBuilder(
      column: $table.senseOrder, builder: (column) => column);

  $LexemeAnnotationComposer get lexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageAnnotationComposer get definitionLanguageCode {
    final $LanguageAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.definitionLanguageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageAnnotationComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordAnnotationComposer get sourceRecordId {
    final $SourceRecordAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordAnnotationComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> translationRefs<T extends Object>(
      Expression<T> Function($TranslationAnnotationComposer a) f) {
    final $TranslationAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.translation,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $TranslationAnnotationComposer(
              $db: $db,
              $table: $db.translation,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> exampleSentenceRefs<T extends Object>(
      Expression<T> Function($ExampleSentenceAnnotationComposer a) f) {
    final $ExampleSentenceAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceAnnotationComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> grammarLinkRefs<T extends Object>(
      Expression<T> Function($GrammarLinkAnnotationComposer a) f) {
    final $GrammarLinkAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.grammarLink,
        getReferencedColumn: (t) => t.wordSenseId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $GrammarLinkAnnotationComposer(
              $db: $db,
              $table: $db.grammarLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $WordSenseTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    WordSense,
    WordSenseData,
    $WordSenseFilterComposer,
    $WordSenseOrderingComposer,
    $WordSenseAnnotationComposer,
    $WordSenseCreateCompanionBuilder,
    $WordSenseUpdateCompanionBuilder,
    (WordSenseData, $WordSenseReferences),
    WordSenseData,
    PrefetchHooks Function(
        {bool lexemeId,
        bool definitionLanguageCode,
        bool sourceRecordId,
        bool translationRefs,
        bool exampleSentenceRefs,
        bool grammarLinkRefs})> {
  $WordSenseTableManager(_$KnowledgeDatabase db, WordSense table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WordSenseFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WordSenseOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WordSenseAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> lexemeId = const Value.absent(),
            Value<String> definitionText = const Value.absent(),
            Value<String> definitionLanguageCode = const Value.absent(),
            Value<int> senseOrder = const Value.absent(),
            Value<String> sourceRecordId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WordSenseCompanion(
            stableId: stableId,
            lexemeId: lexemeId,
            definitionText: definitionText,
            definitionLanguageCode: definitionLanguageCode,
            senseOrder: senseOrder,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String lexemeId,
            required String definitionText,
            required String definitionLanguageCode,
            required int senseOrder,
            required String sourceRecordId,
            Value<int> rowid = const Value.absent(),
          }) =>
              WordSenseCompanion.insert(
            stableId: stableId,
            lexemeId: lexemeId,
            definitionText: definitionText,
            definitionLanguageCode: definitionLanguageCode,
            senseOrder: senseOrder,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $WordSenseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {lexemeId = false,
              definitionLanguageCode = false,
              sourceRecordId = false,
              translationRefs = false,
              exampleSentenceRefs = false,
              grammarLinkRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (translationRefs) db.translation,
                if (exampleSentenceRefs) db.exampleSentence,
                if (grammarLinkRefs) db.grammarLink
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
                if (lexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.lexemeId,
                    referencedTable: $WordSenseReferences._lexemeIdTable(db),
                    referencedColumn:
                        $WordSenseReferences._lexemeIdTable(db).stableId,
                  ) as T;
                }
                if (definitionLanguageCode) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.definitionLanguageCode,
                    referencedTable:
                        $WordSenseReferences._definitionLanguageCodeTable(db),
                    referencedColumn: $WordSenseReferences
                        ._definitionLanguageCodeTable(db)
                        .code,
                  ) as T;
                }
                if (sourceRecordId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sourceRecordId,
                    referencedTable:
                        $WordSenseReferences._sourceRecordIdTable(db),
                    referencedColumn:
                        $WordSenseReferences._sourceRecordIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (translationRefs)
                    await $_getPrefetchedData<WordSenseData, WordSense,
                            TranslationData>(
                        currentTable: table,
                        referencedTable:
                            $WordSenseReferences._translationRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $WordSenseReferences(db, table, p0).translationRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.wordSenseId == item.stableId),
                        typedResults: items),
                  if (exampleSentenceRefs)
                    await $_getPrefetchedData<WordSenseData, WordSense,
                            ExampleSentenceData>(
                        currentTable: table,
                        referencedTable:
                            $WordSenseReferences._exampleSentenceRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $WordSenseReferences(db, table, p0)
                                .exampleSentenceRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.wordSenseId == item.stableId),
                        typedResults: items),
                  if (grammarLinkRefs)
                    await $_getPrefetchedData<WordSenseData, WordSense,
                            GrammarLinkData>(
                        currentTable: table,
                        referencedTable:
                            $WordSenseReferences._grammarLinkRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $WordSenseReferences(db, table, p0).grammarLinkRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.wordSenseId == item.stableId),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $WordSenseProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    WordSense,
    WordSenseData,
    $WordSenseFilterComposer,
    $WordSenseOrderingComposer,
    $WordSenseAnnotationComposer,
    $WordSenseCreateCompanionBuilder,
    $WordSenseUpdateCompanionBuilder,
    (WordSenseData, $WordSenseReferences),
    WordSenseData,
    PrefetchHooks Function(
        {bool lexemeId,
        bool definitionLanguageCode,
        bool sourceRecordId,
        bool translationRefs,
        bool exampleSentenceRefs,
        bool grammarLinkRefs})>;
typedef $TranslationCreateCompanionBuilder = TranslationCompanion Function({
  required String stableId,
  Value<String?> wordSenseId,
  Value<String?> lexemeId,
  Value<int> senseUnknown,
  required String targetText,
  required String foldedTargetText,
  required String targetLanguageCode,
  required String sourceRecordId,
  Value<int> rowid,
});
typedef $TranslationUpdateCompanionBuilder = TranslationCompanion Function({
  Value<String> stableId,
  Value<String?> wordSenseId,
  Value<String?> lexemeId,
  Value<int> senseUnknown,
  Value<String> targetText,
  Value<String> foldedTargetText,
  Value<String> targetLanguageCode,
  Value<String> sourceRecordId,
  Value<int> rowid,
});

final class $TranslationReferences
    extends BaseReferences<_$KnowledgeDatabase, Translation, TranslationData> {
  $TranslationReferences(super.$_db, super.$_table, super.$_typedResult);

  static WordSense _wordSenseIdTable(_$KnowledgeDatabase db) =>
      db.wordSense.createAlias($_aliasNameGenerator(
          db.translation.wordSenseId, db.wordSense.stableId));

  $WordSenseProcessedTableManager? get wordSenseId {
    final $_column = $_itemColumn<String>('word_sense_id');
    if ($_column == null) return null;
    final manager = $WordSenseTableManager($_db, $_db.wordSense)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_wordSenseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Lexeme _lexemeIdTable(_$KnowledgeDatabase db) => db.lexeme.createAlias(
      $_aliasNameGenerator(db.translation.lexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager? get lexemeId {
    final $_column = $_itemColumn<String>('lexeme_id');
    if ($_column == null) return null;
    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Language _targetLanguageCodeTable(_$KnowledgeDatabase db) =>
      db.language.createAlias($_aliasNameGenerator(
          db.translation.targetLanguageCode, db.language.code));

  $LanguageProcessedTableManager get targetLanguageCode {
    final $_column = $_itemColumn<String>('target_language_code')!;

    final manager = $LanguageTableManager($_db, $_db.language)
        .filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_targetLanguageCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static SourceRecord _sourceRecordIdTable(_$KnowledgeDatabase db) =>
      db.sourceRecord.createAlias($_aliasNameGenerator(
          db.translation.sourceRecordId, db.sourceRecord.id));

  $SourceRecordProcessedTableManager get sourceRecordId {
    final $_column = $_itemColumn<String>('source_record_id')!;

    final manager = $SourceRecordTableManager($_db, $_db.sourceRecord)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceRecordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $TranslationFilterComposer
    extends Composer<_$KnowledgeDatabase, Translation> {
  $TranslationFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get senseUnknown => $composableBuilder(
      column: $table.senseUnknown, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get foldedTargetText => $composableBuilder(
      column: $table.foldedTargetText,
      builder: (column) => ColumnFilters(column));

  $WordSenseFilterComposer get wordSenseId {
    final $WordSenseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseFilterComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeFilterComposer get lexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageFilterComposer get targetLanguageCode {
    final $LanguageFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.targetLanguageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageFilterComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordFilterComposer get sourceRecordId {
    final $SourceRecordFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordFilterComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $TranslationOrderingComposer
    extends Composer<_$KnowledgeDatabase, Translation> {
  $TranslationOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get senseUnknown => $composableBuilder(
      column: $table.senseUnknown,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foldedTargetText => $composableBuilder(
      column: $table.foldedTargetText,
      builder: (column) => ColumnOrderings(column));

  $WordSenseOrderingComposer get wordSenseId {
    final $WordSenseOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseOrderingComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeOrderingComposer get lexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageOrderingComposer get targetLanguageCode {
    final $LanguageOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.targetLanguageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageOrderingComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordOrderingComposer get sourceRecordId {
    final $SourceRecordOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordOrderingComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $TranslationAnnotationComposer
    extends Composer<_$KnowledgeDatabase, Translation> {
  $TranslationAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<int> get senseUnknown => $composableBuilder(
      column: $table.senseUnknown, builder: (column) => column);

  GeneratedColumn<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => column);

  GeneratedColumn<String> get foldedTargetText => $composableBuilder(
      column: $table.foldedTargetText, builder: (column) => column);

  $WordSenseAnnotationComposer get wordSenseId {
    final $WordSenseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseAnnotationComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeAnnotationComposer get lexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageAnnotationComposer get targetLanguageCode {
    final $LanguageAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.targetLanguageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageAnnotationComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordAnnotationComposer get sourceRecordId {
    final $SourceRecordAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordAnnotationComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $TranslationTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    Translation,
    TranslationData,
    $TranslationFilterComposer,
    $TranslationOrderingComposer,
    $TranslationAnnotationComposer,
    $TranslationCreateCompanionBuilder,
    $TranslationUpdateCompanionBuilder,
    (TranslationData, $TranslationReferences),
    TranslationData,
    PrefetchHooks Function(
        {bool wordSenseId,
        bool lexemeId,
        bool targetLanguageCode,
        bool sourceRecordId})> {
  $TranslationTableManager(_$KnowledgeDatabase db, Translation table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TranslationFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TranslationOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TranslationAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String?> wordSenseId = const Value.absent(),
            Value<String?> lexemeId = const Value.absent(),
            Value<int> senseUnknown = const Value.absent(),
            Value<String> targetText = const Value.absent(),
            Value<String> foldedTargetText = const Value.absent(),
            Value<String> targetLanguageCode = const Value.absent(),
            Value<String> sourceRecordId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TranslationCompanion(
            stableId: stableId,
            wordSenseId: wordSenseId,
            lexemeId: lexemeId,
            senseUnknown: senseUnknown,
            targetText: targetText,
            foldedTargetText: foldedTargetText,
            targetLanguageCode: targetLanguageCode,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            Value<String?> wordSenseId = const Value.absent(),
            Value<String?> lexemeId = const Value.absent(),
            Value<int> senseUnknown = const Value.absent(),
            required String targetText,
            required String foldedTargetText,
            required String targetLanguageCode,
            required String sourceRecordId,
            Value<int> rowid = const Value.absent(),
          }) =>
              TranslationCompanion.insert(
            stableId: stableId,
            wordSenseId: wordSenseId,
            lexemeId: lexemeId,
            senseUnknown: senseUnknown,
            targetText: targetText,
            foldedTargetText: foldedTargetText,
            targetLanguageCode: targetLanguageCode,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $TranslationReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {wordSenseId = false,
              lexemeId = false,
              targetLanguageCode = false,
              sourceRecordId = false}) {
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
                        $TranslationReferences._wordSenseIdTable(db),
                    referencedColumn:
                        $TranslationReferences._wordSenseIdTable(db).stableId,
                  ) as T;
                }
                if (lexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.lexemeId,
                    referencedTable: $TranslationReferences._lexemeIdTable(db),
                    referencedColumn:
                        $TranslationReferences._lexemeIdTable(db).stableId,
                  ) as T;
                }
                if (targetLanguageCode) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.targetLanguageCode,
                    referencedTable:
                        $TranslationReferences._targetLanguageCodeTable(db),
                    referencedColumn: $TranslationReferences
                        ._targetLanguageCodeTable(db)
                        .code,
                  ) as T;
                }
                if (sourceRecordId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sourceRecordId,
                    referencedTable:
                        $TranslationReferences._sourceRecordIdTable(db),
                    referencedColumn:
                        $TranslationReferences._sourceRecordIdTable(db).id,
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

typedef $TranslationProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    Translation,
    TranslationData,
    $TranslationFilterComposer,
    $TranslationOrderingComposer,
    $TranslationAnnotationComposer,
    $TranslationCreateCompanionBuilder,
    $TranslationUpdateCompanionBuilder,
    (TranslationData, $TranslationReferences),
    TranslationData,
    PrefetchHooks Function(
        {bool wordSenseId,
        bool lexemeId,
        bool targetLanguageCode,
        bool sourceRecordId})>;
typedef $PronunciationCreateCompanionBuilder = PronunciationCompanion Function({
  required String stableId,
  Value<String?> lexemeId,
  Value<String?> lexemeFormId,
  Value<String?> ipa,
  Value<String?> region,
  Value<String?> audioAssetRef,
  required String sourceRecordId,
  Value<int> rowid,
});
typedef $PronunciationUpdateCompanionBuilder = PronunciationCompanion Function({
  Value<String> stableId,
  Value<String?> lexemeId,
  Value<String?> lexemeFormId,
  Value<String?> ipa,
  Value<String?> region,
  Value<String?> audioAssetRef,
  Value<String> sourceRecordId,
  Value<int> rowid,
});

final class $PronunciationReferences extends BaseReferences<_$KnowledgeDatabase,
    Pronunciation, PronunciationData> {
  $PronunciationReferences(super.$_db, super.$_table, super.$_typedResult);

  static Lexeme _lexemeIdTable(_$KnowledgeDatabase db) => db.lexeme.createAlias(
      $_aliasNameGenerator(db.pronunciation.lexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager? get lexemeId {
    final $_column = $_itemColumn<String>('lexeme_id');
    if ($_column == null) return null;
    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static LexemeForm _lexemeFormIdTable(_$KnowledgeDatabase db) =>
      db.lexemeForm.createAlias($_aliasNameGenerator(
          db.pronunciation.lexemeFormId, db.lexemeForm.stableId));

  $LexemeFormProcessedTableManager? get lexemeFormId {
    final $_column = $_itemColumn<String>('lexeme_form_id');
    if ($_column == null) return null;
    final manager = $LexemeFormTableManager($_db, $_db.lexemeForm)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lexemeFormIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static SourceRecord _sourceRecordIdTable(_$KnowledgeDatabase db) =>
      db.sourceRecord.createAlias($_aliasNameGenerator(
          db.pronunciation.sourceRecordId, db.sourceRecord.id));

  $SourceRecordProcessedTableManager get sourceRecordId {
    final $_column = $_itemColumn<String>('source_record_id')!;

    final manager = $SourceRecordTableManager($_db, $_db.sourceRecord)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceRecordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $PronunciationFilterComposer
    extends Composer<_$KnowledgeDatabase, Pronunciation> {
  $PronunciationFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ipa => $composableBuilder(
      column: $table.ipa, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get region => $composableBuilder(
      column: $table.region, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get audioAssetRef => $composableBuilder(
      column: $table.audioAssetRef, builder: (column) => ColumnFilters(column));

  $LexemeFilterComposer get lexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeFormFilterComposer get lexemeFormId {
    final $LexemeFormFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeFormId,
        referencedTable: $db.lexemeForm,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFormFilterComposer(
              $db: $db,
              $table: $db.lexemeForm,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordFilterComposer get sourceRecordId {
    final $SourceRecordFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordFilterComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $PronunciationOrderingComposer
    extends Composer<_$KnowledgeDatabase, Pronunciation> {
  $PronunciationOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ipa => $composableBuilder(
      column: $table.ipa, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get region => $composableBuilder(
      column: $table.region, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get audioAssetRef => $composableBuilder(
      column: $table.audioAssetRef,
      builder: (column) => ColumnOrderings(column));

  $LexemeOrderingComposer get lexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeFormOrderingComposer get lexemeFormId {
    final $LexemeFormOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeFormId,
        referencedTable: $db.lexemeForm,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFormOrderingComposer(
              $db: $db,
              $table: $db.lexemeForm,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordOrderingComposer get sourceRecordId {
    final $SourceRecordOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordOrderingComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $PronunciationAnnotationComposer
    extends Composer<_$KnowledgeDatabase, Pronunciation> {
  $PronunciationAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get ipa =>
      $composableBuilder(column: $table.ipa, builder: (column) => column);

  GeneratedColumn<String> get region =>
      $composableBuilder(column: $table.region, builder: (column) => column);

  GeneratedColumn<String> get audioAssetRef => $composableBuilder(
      column: $table.audioAssetRef, builder: (column) => column);

  $LexemeAnnotationComposer get lexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeFormAnnotationComposer get lexemeFormId {
    final $LexemeFormAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeFormId,
        referencedTable: $db.lexemeForm,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFormAnnotationComposer(
              $db: $db,
              $table: $db.lexemeForm,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordAnnotationComposer get sourceRecordId {
    final $SourceRecordAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordAnnotationComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $PronunciationTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    Pronunciation,
    PronunciationData,
    $PronunciationFilterComposer,
    $PronunciationOrderingComposer,
    $PronunciationAnnotationComposer,
    $PronunciationCreateCompanionBuilder,
    $PronunciationUpdateCompanionBuilder,
    (PronunciationData, $PronunciationReferences),
    PronunciationData,
    PrefetchHooks Function(
        {bool lexemeId, bool lexemeFormId, bool sourceRecordId})> {
  $PronunciationTableManager(_$KnowledgeDatabase db, Pronunciation table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PronunciationFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PronunciationOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PronunciationAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String?> lexemeId = const Value.absent(),
            Value<String?> lexemeFormId = const Value.absent(),
            Value<String?> ipa = const Value.absent(),
            Value<String?> region = const Value.absent(),
            Value<String?> audioAssetRef = const Value.absent(),
            Value<String> sourceRecordId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PronunciationCompanion(
            stableId: stableId,
            lexemeId: lexemeId,
            lexemeFormId: lexemeFormId,
            ipa: ipa,
            region: region,
            audioAssetRef: audioAssetRef,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            Value<String?> lexemeId = const Value.absent(),
            Value<String?> lexemeFormId = const Value.absent(),
            Value<String?> ipa = const Value.absent(),
            Value<String?> region = const Value.absent(),
            Value<String?> audioAssetRef = const Value.absent(),
            required String sourceRecordId,
            Value<int> rowid = const Value.absent(),
          }) =>
              PronunciationCompanion.insert(
            stableId: stableId,
            lexemeId: lexemeId,
            lexemeFormId: lexemeFormId,
            ipa: ipa,
            region: region,
            audioAssetRef: audioAssetRef,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $PronunciationReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {lexemeId = false,
              lexemeFormId = false,
              sourceRecordId = false}) {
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
                if (lexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.lexemeId,
                    referencedTable:
                        $PronunciationReferences._lexemeIdTable(db),
                    referencedColumn:
                        $PronunciationReferences._lexemeIdTable(db).stableId,
                  ) as T;
                }
                if (lexemeFormId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.lexemeFormId,
                    referencedTable:
                        $PronunciationReferences._lexemeFormIdTable(db),
                    referencedColumn: $PronunciationReferences
                        ._lexemeFormIdTable(db)
                        .stableId,
                  ) as T;
                }
                if (sourceRecordId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sourceRecordId,
                    referencedTable:
                        $PronunciationReferences._sourceRecordIdTable(db),
                    referencedColumn:
                        $PronunciationReferences._sourceRecordIdTable(db).id,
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

typedef $PronunciationProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    Pronunciation,
    PronunciationData,
    $PronunciationFilterComposer,
    $PronunciationOrderingComposer,
    $PronunciationAnnotationComposer,
    $PronunciationCreateCompanionBuilder,
    $PronunciationUpdateCompanionBuilder,
    (PronunciationData, $PronunciationReferences),
    PronunciationData,
    PrefetchHooks Function(
        {bool lexemeId, bool lexemeFormId, bool sourceRecordId})>;
typedef $ExampleSentenceCreateCompanionBuilder = ExampleSentenceCompanion
    Function({
  required String stableId,
  Value<String?> wordSenseId,
  Value<String?> lexemeId,
  required String sentenceText,
  required String languageCode,
  required String sourceRecordId,
  Value<int> rowid,
});
typedef $ExampleSentenceUpdateCompanionBuilder = ExampleSentenceCompanion
    Function({
  Value<String> stableId,
  Value<String?> wordSenseId,
  Value<String?> lexemeId,
  Value<String> sentenceText,
  Value<String> languageCode,
  Value<String> sourceRecordId,
  Value<int> rowid,
});

final class $ExampleSentenceReferences extends BaseReferences<
    _$KnowledgeDatabase, ExampleSentence, ExampleSentenceData> {
  $ExampleSentenceReferences(super.$_db, super.$_table, super.$_typedResult);

  static WordSense _wordSenseIdTable(_$KnowledgeDatabase db) =>
      db.wordSense.createAlias($_aliasNameGenerator(
          db.exampleSentence.wordSenseId, db.wordSense.stableId));

  $WordSenseProcessedTableManager? get wordSenseId {
    final $_column = $_itemColumn<String>('word_sense_id');
    if ($_column == null) return null;
    final manager = $WordSenseTableManager($_db, $_db.wordSense)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_wordSenseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Lexeme _lexemeIdTable(_$KnowledgeDatabase db) => db.lexeme.createAlias(
      $_aliasNameGenerator(db.exampleSentence.lexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager? get lexemeId {
    final $_column = $_itemColumn<String>('lexeme_id');
    if ($_column == null) return null;
    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Language _languageCodeTable(_$KnowledgeDatabase db) =>
      db.language.createAlias($_aliasNameGenerator(
          db.exampleSentence.languageCode, db.language.code));

  $LanguageProcessedTableManager get languageCode {
    final $_column = $_itemColumn<String>('language_code')!;

    final manager = $LanguageTableManager($_db, $_db.language)
        .filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_languageCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static SourceRecord _sourceRecordIdTable(_$KnowledgeDatabase db) =>
      db.sourceRecord.createAlias($_aliasNameGenerator(
          db.exampleSentence.sourceRecordId, db.sourceRecord.id));

  $SourceRecordProcessedTableManager get sourceRecordId {
    final $_column = $_itemColumn<String>('source_record_id')!;

    final manager = $SourceRecordTableManager($_db, $_db.sourceRecord)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceRecordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<ExampleLink, List<ExampleLinkData>>
      _exampleLinkRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.exampleLink,
              aliasName: $_aliasNameGenerator(
                  db.exampleSentence.stableId, db.exampleLink.exampleId));

  $ExampleLinkProcessedTableManager get exampleLinkRefs {
    final manager = $ExampleLinkTableManager($_db, $_db.exampleLink).filter(
        (f) =>
            f.exampleId.stableId.sqlEquals($_itemColumn<String>('stable_id')!));

    final cache = $_typedResult.readTableOrNull(_exampleLinkRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $ExampleSentenceFilterComposer
    extends Composer<_$KnowledgeDatabase, ExampleSentence> {
  $ExampleSentenceFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sentenceText => $composableBuilder(
      column: $table.sentenceText, builder: (column) => ColumnFilters(column));

  $WordSenseFilterComposer get wordSenseId {
    final $WordSenseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseFilterComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeFilterComposer get lexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageFilterComposer get languageCode {
    final $LanguageFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.languageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageFilterComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordFilterComposer get sourceRecordId {
    final $SourceRecordFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordFilterComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> exampleLinkRefs(
      Expression<bool> Function($ExampleLinkFilterComposer f) f) {
    final $ExampleLinkFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleLink,
        getReferencedColumn: (t) => t.exampleId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleLinkFilterComposer(
              $db: $db,
              $table: $db.exampleLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $ExampleSentenceOrderingComposer
    extends Composer<_$KnowledgeDatabase, ExampleSentence> {
  $ExampleSentenceOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sentenceText => $composableBuilder(
      column: $table.sentenceText,
      builder: (column) => ColumnOrderings(column));

  $WordSenseOrderingComposer get wordSenseId {
    final $WordSenseOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseOrderingComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeOrderingComposer get lexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageOrderingComposer get languageCode {
    final $LanguageOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.languageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageOrderingComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordOrderingComposer get sourceRecordId {
    final $SourceRecordOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordOrderingComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ExampleSentenceAnnotationComposer
    extends Composer<_$KnowledgeDatabase, ExampleSentence> {
  $ExampleSentenceAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get sentenceText => $composableBuilder(
      column: $table.sentenceText, builder: (column) => column);

  $WordSenseAnnotationComposer get wordSenseId {
    final $WordSenseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseAnnotationComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeAnnotationComposer get lexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LanguageAnnotationComposer get languageCode {
    final $LanguageAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.languageCode,
        referencedTable: $db.language,
        getReferencedColumn: (t) => t.code,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LanguageAnnotationComposer(
              $db: $db,
              $table: $db.language,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordAnnotationComposer get sourceRecordId {
    final $SourceRecordAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordAnnotationComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> exampleLinkRefs<T extends Object>(
      Expression<T> Function($ExampleLinkAnnotationComposer a) f) {
    final $ExampleLinkAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.stableId,
        referencedTable: $db.exampleLink,
        getReferencedColumn: (t) => t.exampleId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleLinkAnnotationComposer(
              $db: $db,
              $table: $db.exampleLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $ExampleSentenceTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    ExampleSentence,
    ExampleSentenceData,
    $ExampleSentenceFilterComposer,
    $ExampleSentenceOrderingComposer,
    $ExampleSentenceAnnotationComposer,
    $ExampleSentenceCreateCompanionBuilder,
    $ExampleSentenceUpdateCompanionBuilder,
    (ExampleSentenceData, $ExampleSentenceReferences),
    ExampleSentenceData,
    PrefetchHooks Function(
        {bool wordSenseId,
        bool lexemeId,
        bool languageCode,
        bool sourceRecordId,
        bool exampleLinkRefs})> {
  $ExampleSentenceTableManager(_$KnowledgeDatabase db, ExampleSentence table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ExampleSentenceFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ExampleSentenceOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ExampleSentenceAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String?> wordSenseId = const Value.absent(),
            Value<String?> lexemeId = const Value.absent(),
            Value<String> sentenceText = const Value.absent(),
            Value<String> languageCode = const Value.absent(),
            Value<String> sourceRecordId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ExampleSentenceCompanion(
            stableId: stableId,
            wordSenseId: wordSenseId,
            lexemeId: lexemeId,
            sentenceText: sentenceText,
            languageCode: languageCode,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            Value<String?> wordSenseId = const Value.absent(),
            Value<String?> lexemeId = const Value.absent(),
            required String sentenceText,
            required String languageCode,
            required String sourceRecordId,
            Value<int> rowid = const Value.absent(),
          }) =>
              ExampleSentenceCompanion.insert(
            stableId: stableId,
            wordSenseId: wordSenseId,
            lexemeId: lexemeId,
            sentenceText: sentenceText,
            languageCode: languageCode,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $ExampleSentenceReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {wordSenseId = false,
              lexemeId = false,
              languageCode = false,
              sourceRecordId = false,
              exampleLinkRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (exampleLinkRefs) db.exampleLink],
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
                        $ExampleSentenceReferences._wordSenseIdTable(db),
                    referencedColumn: $ExampleSentenceReferences
                        ._wordSenseIdTable(db)
                        .stableId,
                  ) as T;
                }
                if (lexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.lexemeId,
                    referencedTable:
                        $ExampleSentenceReferences._lexemeIdTable(db),
                    referencedColumn:
                        $ExampleSentenceReferences._lexemeIdTable(db).stableId,
                  ) as T;
                }
                if (languageCode) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.languageCode,
                    referencedTable:
                        $ExampleSentenceReferences._languageCodeTable(db),
                    referencedColumn:
                        $ExampleSentenceReferences._languageCodeTable(db).code,
                  ) as T;
                }
                if (sourceRecordId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sourceRecordId,
                    referencedTable:
                        $ExampleSentenceReferences._sourceRecordIdTable(db),
                    referencedColumn:
                        $ExampleSentenceReferences._sourceRecordIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (exampleLinkRefs)
                    await $_getPrefetchedData<ExampleSentenceData,
                            ExampleSentence, ExampleLinkData>(
                        currentTable: table,
                        referencedTable: $ExampleSentenceReferences
                            ._exampleLinkRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $ExampleSentenceReferences(db, table, p0)
                                .exampleLinkRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.exampleId == item.stableId),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $ExampleSentenceProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    ExampleSentence,
    ExampleSentenceData,
    $ExampleSentenceFilterComposer,
    $ExampleSentenceOrderingComposer,
    $ExampleSentenceAnnotationComposer,
    $ExampleSentenceCreateCompanionBuilder,
    $ExampleSentenceUpdateCompanionBuilder,
    (ExampleSentenceData, $ExampleSentenceReferences),
    ExampleSentenceData,
    PrefetchHooks Function(
        {bool wordSenseId,
        bool lexemeId,
        bool languageCode,
        bool sourceRecordId,
        bool exampleLinkRefs})>;
typedef $ExampleLinkCreateCompanionBuilder = ExampleLinkCompanion Function({
  required String exampleId,
  required String lexemeId,
  required int rank,
});
typedef $ExampleLinkUpdateCompanionBuilder = ExampleLinkCompanion Function({
  Value<String> exampleId,
  Value<String> lexemeId,
  Value<int> rank,
});

final class $ExampleLinkReferences
    extends BaseReferences<_$KnowledgeDatabase, ExampleLink, ExampleLinkData> {
  $ExampleLinkReferences(super.$_db, super.$_table, super.$_typedResult);

  static ExampleSentence _exampleIdTable(_$KnowledgeDatabase db) =>
      db.exampleSentence.createAlias($_aliasNameGenerator(
          db.exampleLink.exampleId, db.exampleSentence.stableId));

  $ExampleSentenceProcessedTableManager get exampleId {
    final $_column = $_itemColumn<String>('example_id')!;

    final manager = $ExampleSentenceTableManager($_db, $_db.exampleSentence)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exampleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Lexeme _lexemeIdTable(_$KnowledgeDatabase db) => db.lexeme.createAlias(
      $_aliasNameGenerator(db.exampleLink.lexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager get lexemeId {
    final $_column = $_itemColumn<String>('lexeme_id')!;

    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $ExampleLinkFilterComposer
    extends Composer<_$KnowledgeDatabase, ExampleLink> {
  $ExampleLinkFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get rank => $composableBuilder(
      column: $table.rank, builder: (column) => ColumnFilters(column));

  $ExampleSentenceFilterComposer get exampleId {
    final $ExampleSentenceFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.exampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceFilterComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeFilterComposer get lexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ExampleLinkOrderingComposer
    extends Composer<_$KnowledgeDatabase, ExampleLink> {
  $ExampleLinkOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get rank => $composableBuilder(
      column: $table.rank, builder: (column) => ColumnOrderings(column));

  $ExampleSentenceOrderingComposer get exampleId {
    final $ExampleSentenceOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.exampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceOrderingComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeOrderingComposer get lexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ExampleLinkAnnotationComposer
    extends Composer<_$KnowledgeDatabase, ExampleLink> {
  $ExampleLinkAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get rank =>
      $composableBuilder(column: $table.rank, builder: (column) => column);

  $ExampleSentenceAnnotationComposer get exampleId {
    final $ExampleSentenceAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.exampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceAnnotationComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeAnnotationComposer get lexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.lexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ExampleLinkTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    ExampleLink,
    ExampleLinkData,
    $ExampleLinkFilterComposer,
    $ExampleLinkOrderingComposer,
    $ExampleLinkAnnotationComposer,
    $ExampleLinkCreateCompanionBuilder,
    $ExampleLinkUpdateCompanionBuilder,
    (ExampleLinkData, $ExampleLinkReferences),
    ExampleLinkData,
    PrefetchHooks Function({bool exampleId, bool lexemeId})> {
  $ExampleLinkTableManager(_$KnowledgeDatabase db, ExampleLink table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ExampleLinkFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ExampleLinkOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ExampleLinkAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> exampleId = const Value.absent(),
            Value<String> lexemeId = const Value.absent(),
            Value<int> rank = const Value.absent(),
          }) =>
              ExampleLinkCompanion(
            exampleId: exampleId,
            lexemeId: lexemeId,
            rank: rank,
          ),
          createCompanionCallback: ({
            required String exampleId,
            required String lexemeId,
            required int rank,
          }) =>
              ExampleLinkCompanion.insert(
            exampleId: exampleId,
            lexemeId: lexemeId,
            rank: rank,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $ExampleLinkReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({exampleId = false, lexemeId = false}) {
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
                if (exampleId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.exampleId,
                    referencedTable: $ExampleLinkReferences._exampleIdTable(db),
                    referencedColumn:
                        $ExampleLinkReferences._exampleIdTable(db).stableId,
                  ) as T;
                }
                if (lexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.lexemeId,
                    referencedTable: $ExampleLinkReferences._lexemeIdTable(db),
                    referencedColumn:
                        $ExampleLinkReferences._lexemeIdTable(db).stableId,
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

typedef $ExampleLinkProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    ExampleLink,
    ExampleLinkData,
    $ExampleLinkFilterComposer,
    $ExampleLinkOrderingComposer,
    $ExampleLinkAnnotationComposer,
    $ExampleLinkCreateCompanionBuilder,
    $ExampleLinkUpdateCompanionBuilder,
    (ExampleLinkData, $ExampleLinkReferences),
    ExampleLinkData,
    PrefetchHooks Function({bool exampleId, bool lexemeId})>;
typedef $ExampleTranslationCreateCompanionBuilder = ExampleTranslationCompanion
    Function({
  required String exampleId,
  required String translationExampleId,
});
typedef $ExampleTranslationUpdateCompanionBuilder = ExampleTranslationCompanion
    Function({
  Value<String> exampleId,
  Value<String> translationExampleId,
});

final class $ExampleTranslationReferences extends BaseReferences<
    _$KnowledgeDatabase, ExampleTranslation, ExampleTranslationData> {
  $ExampleTranslationReferences(super.$_db, super.$_table, super.$_typedResult);

  static ExampleSentence _exampleIdTable(_$KnowledgeDatabase db) =>
      db.exampleSentence.createAlias($_aliasNameGenerator(
          db.exampleTranslation.exampleId, db.exampleSentence.stableId));

  $ExampleSentenceProcessedTableManager get exampleId {
    final $_column = $_itemColumn<String>('example_id')!;

    final manager = $ExampleSentenceTableManager($_db, $_db.exampleSentence)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exampleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static ExampleSentence _translationExampleIdTable(_$KnowledgeDatabase db) =>
      db.exampleSentence.createAlias($_aliasNameGenerator(
          db.exampleTranslation.translationExampleId,
          db.exampleSentence.stableId));

  $ExampleSentenceProcessedTableManager get translationExampleId {
    final $_column = $_itemColumn<String>('translation_example_id')!;

    final manager = $ExampleSentenceTableManager($_db, $_db.exampleSentence)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item =
        $_typedResult.readTableOrNull(_translationExampleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $ExampleTranslationFilterComposer
    extends Composer<_$KnowledgeDatabase, ExampleTranslation> {
  $ExampleTranslationFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $ExampleSentenceFilterComposer get exampleId {
    final $ExampleSentenceFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.exampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceFilterComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $ExampleSentenceFilterComposer get translationExampleId {
    final $ExampleSentenceFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.translationExampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceFilterComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ExampleTranslationOrderingComposer
    extends Composer<_$KnowledgeDatabase, ExampleTranslation> {
  $ExampleTranslationOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $ExampleSentenceOrderingComposer get exampleId {
    final $ExampleSentenceOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.exampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceOrderingComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $ExampleSentenceOrderingComposer get translationExampleId {
    final $ExampleSentenceOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.translationExampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceOrderingComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ExampleTranslationAnnotationComposer
    extends Composer<_$KnowledgeDatabase, ExampleTranslation> {
  $ExampleTranslationAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $ExampleSentenceAnnotationComposer get exampleId {
    final $ExampleSentenceAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.exampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceAnnotationComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $ExampleSentenceAnnotationComposer get translationExampleId {
    final $ExampleSentenceAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.translationExampleId,
        referencedTable: $db.exampleSentence,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $ExampleSentenceAnnotationComposer(
              $db: $db,
              $table: $db.exampleSentence,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $ExampleTranslationTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    ExampleTranslation,
    ExampleTranslationData,
    $ExampleTranslationFilterComposer,
    $ExampleTranslationOrderingComposer,
    $ExampleTranslationAnnotationComposer,
    $ExampleTranslationCreateCompanionBuilder,
    $ExampleTranslationUpdateCompanionBuilder,
    (ExampleTranslationData, $ExampleTranslationReferences),
    ExampleTranslationData,
    PrefetchHooks Function({bool exampleId, bool translationExampleId})> {
  $ExampleTranslationTableManager(
      _$KnowledgeDatabase db, ExampleTranslation table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ExampleTranslationFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ExampleTranslationOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ExampleTranslationAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> exampleId = const Value.absent(),
            Value<String> translationExampleId = const Value.absent(),
          }) =>
              ExampleTranslationCompanion(
            exampleId: exampleId,
            translationExampleId: translationExampleId,
          ),
          createCompanionCallback: ({
            required String exampleId,
            required String translationExampleId,
          }) =>
              ExampleTranslationCompanion.insert(
            exampleId: exampleId,
            translationExampleId: translationExampleId,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $ExampleTranslationReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {exampleId = false, translationExampleId = false}) {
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
                if (exampleId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.exampleId,
                    referencedTable:
                        $ExampleTranslationReferences._exampleIdTable(db),
                    referencedColumn: $ExampleTranslationReferences
                        ._exampleIdTable(db)
                        .stableId,
                  ) as T;
                }
                if (translationExampleId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.translationExampleId,
                    referencedTable: $ExampleTranslationReferences
                        ._translationExampleIdTable(db),
                    referencedColumn: $ExampleTranslationReferences
                        ._translationExampleIdTable(db)
                        .stableId,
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

typedef $ExampleTranslationProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    ExampleTranslation,
    ExampleTranslationData,
    $ExampleTranslationFilterComposer,
    $ExampleTranslationOrderingComposer,
    $ExampleTranslationAnnotationComposer,
    $ExampleTranslationCreateCompanionBuilder,
    $ExampleTranslationUpdateCompanionBuilder,
    (ExampleTranslationData, $ExampleTranslationReferences),
    ExampleTranslationData,
    PrefetchHooks Function({bool exampleId, bool translationExampleId})>;
typedef $WordRelationCreateCompanionBuilder = WordRelationCompanion Function({
  required String stableId,
  required String fromLexemeId,
  required String toLexemeId,
  required String relationType,
  required String sourceRecordId,
  Value<int> rowid,
});
typedef $WordRelationUpdateCompanionBuilder = WordRelationCompanion Function({
  Value<String> stableId,
  Value<String> fromLexemeId,
  Value<String> toLexemeId,
  Value<String> relationType,
  Value<String> sourceRecordId,
  Value<int> rowid,
});

final class $WordRelationReferences extends BaseReferences<_$KnowledgeDatabase,
    WordRelation, WordRelationData> {
  $WordRelationReferences(super.$_db, super.$_table, super.$_typedResult);

  static Lexeme _fromLexemeIdTable(_$KnowledgeDatabase db) =>
      db.lexeme.createAlias($_aliasNameGenerator(
          db.wordRelation.fromLexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager get fromLexemeId {
    final $_column = $_itemColumn<String>('from_lexeme_id')!;

    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fromLexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static Lexeme _toLexemeIdTable(_$KnowledgeDatabase db) =>
      db.lexeme.createAlias(
          $_aliasNameGenerator(db.wordRelation.toLexemeId, db.lexeme.stableId));

  $LexemeProcessedTableManager get toLexemeId {
    final $_column = $_itemColumn<String>('to_lexeme_id')!;

    final manager = $LexemeTableManager($_db, $_db.lexeme)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_toLexemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static SourceRecord _sourceRecordIdTable(_$KnowledgeDatabase db) =>
      db.sourceRecord.createAlias($_aliasNameGenerator(
          db.wordRelation.sourceRecordId, db.sourceRecord.id));

  $SourceRecordProcessedTableManager get sourceRecordId {
    final $_column = $_itemColumn<String>('source_record_id')!;

    final manager = $SourceRecordTableManager($_db, $_db.sourceRecord)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceRecordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $WordRelationFilterComposer
    extends Composer<_$KnowledgeDatabase, WordRelation> {
  $WordRelationFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get relationType => $composableBuilder(
      column: $table.relationType, builder: (column) => ColumnFilters(column));

  $LexemeFilterComposer get fromLexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.fromLexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeFilterComposer get toLexemeId {
    final $LexemeFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.toLexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeFilterComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordFilterComposer get sourceRecordId {
    final $SourceRecordFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordFilterComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $WordRelationOrderingComposer
    extends Composer<_$KnowledgeDatabase, WordRelation> {
  $WordRelationOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get relationType => $composableBuilder(
      column: $table.relationType,
      builder: (column) => ColumnOrderings(column));

  $LexemeOrderingComposer get fromLexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.fromLexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeOrderingComposer get toLexemeId {
    final $LexemeOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.toLexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeOrderingComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordOrderingComposer get sourceRecordId {
    final $SourceRecordOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordOrderingComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $WordRelationAnnotationComposer
    extends Composer<_$KnowledgeDatabase, WordRelation> {
  $WordRelationAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get relationType => $composableBuilder(
      column: $table.relationType, builder: (column) => column);

  $LexemeAnnotationComposer get fromLexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.fromLexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $LexemeAnnotationComposer get toLexemeId {
    final $LexemeAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.toLexemeId,
        referencedTable: $db.lexeme,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $LexemeAnnotationComposer(
              $db: $db,
              $table: $db.lexeme,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $SourceRecordAnnotationComposer get sourceRecordId {
    final $SourceRecordAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sourceRecordId,
        referencedTable: $db.sourceRecord,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $SourceRecordAnnotationComposer(
              $db: $db,
              $table: $db.sourceRecord,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $WordRelationTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    WordRelation,
    WordRelationData,
    $WordRelationFilterComposer,
    $WordRelationOrderingComposer,
    $WordRelationAnnotationComposer,
    $WordRelationCreateCompanionBuilder,
    $WordRelationUpdateCompanionBuilder,
    (WordRelationData, $WordRelationReferences),
    WordRelationData,
    PrefetchHooks Function(
        {bool fromLexemeId, bool toLexemeId, bool sourceRecordId})> {
  $WordRelationTableManager(_$KnowledgeDatabase db, WordRelation table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WordRelationFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WordRelationOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WordRelationAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> fromLexemeId = const Value.absent(),
            Value<String> toLexemeId = const Value.absent(),
            Value<String> relationType = const Value.absent(),
            Value<String> sourceRecordId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WordRelationCompanion(
            stableId: stableId,
            fromLexemeId: fromLexemeId,
            toLexemeId: toLexemeId,
            relationType: relationType,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String fromLexemeId,
            required String toLexemeId,
            required String relationType,
            required String sourceRecordId,
            Value<int> rowid = const Value.absent(),
          }) =>
              WordRelationCompanion.insert(
            stableId: stableId,
            fromLexemeId: fromLexemeId,
            toLexemeId: toLexemeId,
            relationType: relationType,
            sourceRecordId: sourceRecordId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $WordRelationReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {fromLexemeId = false,
              toLexemeId = false,
              sourceRecordId = false}) {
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
                if (fromLexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.fromLexemeId,
                    referencedTable:
                        $WordRelationReferences._fromLexemeIdTable(db),
                    referencedColumn:
                        $WordRelationReferences._fromLexemeIdTable(db).stableId,
                  ) as T;
                }
                if (toLexemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.toLexemeId,
                    referencedTable:
                        $WordRelationReferences._toLexemeIdTable(db),
                    referencedColumn:
                        $WordRelationReferences._toLexemeIdTable(db).stableId,
                  ) as T;
                }
                if (sourceRecordId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sourceRecordId,
                    referencedTable:
                        $WordRelationReferences._sourceRecordIdTable(db),
                    referencedColumn:
                        $WordRelationReferences._sourceRecordIdTable(db).id,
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

typedef $WordRelationProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    WordRelation,
    WordRelationData,
    $WordRelationFilterComposer,
    $WordRelationOrderingComposer,
    $WordRelationAnnotationComposer,
    $WordRelationCreateCompanionBuilder,
    $WordRelationUpdateCompanionBuilder,
    (WordRelationData, $WordRelationReferences),
    WordRelationData,
    PrefetchHooks Function(
        {bool fromLexemeId, bool toLexemeId, bool sourceRecordId})>;
typedef $GrammarLinkCreateCompanionBuilder = GrammarLinkCompanion Function({
  required String wordSenseId,
  required String grammarRuleId,
  Value<int> rowid,
});
typedef $GrammarLinkUpdateCompanionBuilder = GrammarLinkCompanion Function({
  Value<String> wordSenseId,
  Value<String> grammarRuleId,
  Value<int> rowid,
});

final class $GrammarLinkReferences
    extends BaseReferences<_$KnowledgeDatabase, GrammarLink, GrammarLinkData> {
  $GrammarLinkReferences(super.$_db, super.$_table, super.$_typedResult);

  static WordSense _wordSenseIdTable(_$KnowledgeDatabase db) =>
      db.wordSense.createAlias($_aliasNameGenerator(
          db.grammarLink.wordSenseId, db.wordSense.stableId));

  $WordSenseProcessedTableManager get wordSenseId {
    final $_column = $_itemColumn<String>('word_sense_id')!;

    final manager = $WordSenseTableManager($_db, $_db.wordSense)
        .filter((f) => f.stableId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_wordSenseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $GrammarLinkFilterComposer
    extends Composer<_$KnowledgeDatabase, GrammarLink> {
  $GrammarLinkFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get grammarRuleId => $composableBuilder(
      column: $table.grammarRuleId, builder: (column) => ColumnFilters(column));

  $WordSenseFilterComposer get wordSenseId {
    final $WordSenseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseFilterComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $GrammarLinkOrderingComposer
    extends Composer<_$KnowledgeDatabase, GrammarLink> {
  $GrammarLinkOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get grammarRuleId => $composableBuilder(
      column: $table.grammarRuleId,
      builder: (column) => ColumnOrderings(column));

  $WordSenseOrderingComposer get wordSenseId {
    final $WordSenseOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseOrderingComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $GrammarLinkAnnotationComposer
    extends Composer<_$KnowledgeDatabase, GrammarLink> {
  $GrammarLinkAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get grammarRuleId => $composableBuilder(
      column: $table.grammarRuleId, builder: (column) => column);

  $WordSenseAnnotationComposer get wordSenseId {
    final $WordSenseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordSenseId,
        referencedTable: $db.wordSense,
        getReferencedColumn: (t) => t.stableId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $WordSenseAnnotationComposer(
              $db: $db,
              $table: $db.wordSense,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $GrammarLinkTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    GrammarLink,
    GrammarLinkData,
    $GrammarLinkFilterComposer,
    $GrammarLinkOrderingComposer,
    $GrammarLinkAnnotationComposer,
    $GrammarLinkCreateCompanionBuilder,
    $GrammarLinkUpdateCompanionBuilder,
    (GrammarLinkData, $GrammarLinkReferences),
    GrammarLinkData,
    PrefetchHooks Function({bool wordSenseId})> {
  $GrammarLinkTableManager(_$KnowledgeDatabase db, GrammarLink table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $GrammarLinkFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $GrammarLinkOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $GrammarLinkAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> wordSenseId = const Value.absent(),
            Value<String> grammarRuleId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GrammarLinkCompanion(
            wordSenseId: wordSenseId,
            grammarRuleId: grammarRuleId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String wordSenseId,
            required String grammarRuleId,
            Value<int> rowid = const Value.absent(),
          }) =>
              GrammarLinkCompanion.insert(
            wordSenseId: wordSenseId,
            grammarRuleId: grammarRuleId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $GrammarLinkReferences(db, table, e)))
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
                        $GrammarLinkReferences._wordSenseIdTable(db),
                    referencedColumn:
                        $GrammarLinkReferences._wordSenseIdTable(db).stableId,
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

typedef $GrammarLinkProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    GrammarLink,
    GrammarLinkData,
    $GrammarLinkFilterComposer,
    $GrammarLinkOrderingComposer,
    $GrammarLinkAnnotationComposer,
    $GrammarLinkCreateCompanionBuilder,
    $GrammarLinkUpdateCompanionBuilder,
    (GrammarLinkData, $GrammarLinkReferences),
    GrammarLinkData,
    PrefetchHooks Function({bool wordSenseId})>;
typedef $MediaAssetCreateCompanionBuilder = MediaAssetCompanion Function({
  required String id,
  required String mediaType,
  required String licenseId,
  required String attributionText,
  required String sourceReference,
  Value<int> rowid,
});
typedef $MediaAssetUpdateCompanionBuilder = MediaAssetCompanion Function({
  Value<String> id,
  Value<String> mediaType,
  Value<String> licenseId,
  Value<String> attributionText,
  Value<String> sourceReference,
  Value<int> rowid,
});

final class $MediaAssetReferences
    extends BaseReferences<_$KnowledgeDatabase, MediaAsset, MediaAssetData> {
  $MediaAssetReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<MediaLink, List<MediaLinkData>>
      _mediaLinkRefsTable(_$KnowledgeDatabase db) =>
          MultiTypedResultKey.fromTable(db.mediaLink,
              aliasName: $_aliasNameGenerator(
                  db.mediaAsset.id, db.mediaLink.mediaAssetId));

  $MediaLinkProcessedTableManager get mediaLinkRefs {
    final manager = $MediaLinkTableManager($_db, $_db.mediaLink).filter(
        (f) => f.mediaAssetId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_mediaLinkRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $MediaAssetFilterComposer
    extends Composer<_$KnowledgeDatabase, MediaAsset> {
  $MediaAssetFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mediaType => $composableBuilder(
      column: $table.mediaType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get licenseId => $composableBuilder(
      column: $table.licenseId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get attributionText => $composableBuilder(
      column: $table.attributionText,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceReference => $composableBuilder(
      column: $table.sourceReference,
      builder: (column) => ColumnFilters(column));

  Expression<bool> mediaLinkRefs(
      Expression<bool> Function($MediaLinkFilterComposer f) f) {
    final $MediaLinkFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.mediaLink,
        getReferencedColumn: (t) => t.mediaAssetId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $MediaLinkFilterComposer(
              $db: $db,
              $table: $db.mediaLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $MediaAssetOrderingComposer
    extends Composer<_$KnowledgeDatabase, MediaAsset> {
  $MediaAssetOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mediaType => $composableBuilder(
      column: $table.mediaType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get licenseId => $composableBuilder(
      column: $table.licenseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get attributionText => $composableBuilder(
      column: $table.attributionText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceReference => $composableBuilder(
      column: $table.sourceReference,
      builder: (column) => ColumnOrderings(column));
}

class $MediaAssetAnnotationComposer
    extends Composer<_$KnowledgeDatabase, MediaAsset> {
  $MediaAssetAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaType =>
      $composableBuilder(column: $table.mediaType, builder: (column) => column);

  GeneratedColumn<String> get licenseId =>
      $composableBuilder(column: $table.licenseId, builder: (column) => column);

  GeneratedColumn<String> get attributionText => $composableBuilder(
      column: $table.attributionText, builder: (column) => column);

  GeneratedColumn<String> get sourceReference => $composableBuilder(
      column: $table.sourceReference, builder: (column) => column);

  Expression<T> mediaLinkRefs<T extends Object>(
      Expression<T> Function($MediaLinkAnnotationComposer a) f) {
    final $MediaLinkAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.mediaLink,
        getReferencedColumn: (t) => t.mediaAssetId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $MediaLinkAnnotationComposer(
              $db: $db,
              $table: $db.mediaLink,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $MediaAssetTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    MediaAsset,
    MediaAssetData,
    $MediaAssetFilterComposer,
    $MediaAssetOrderingComposer,
    $MediaAssetAnnotationComposer,
    $MediaAssetCreateCompanionBuilder,
    $MediaAssetUpdateCompanionBuilder,
    (MediaAssetData, $MediaAssetReferences),
    MediaAssetData,
    PrefetchHooks Function({bool mediaLinkRefs})> {
  $MediaAssetTableManager(_$KnowledgeDatabase db, MediaAsset table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $MediaAssetFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $MediaAssetOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $MediaAssetAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> mediaType = const Value.absent(),
            Value<String> licenseId = const Value.absent(),
            Value<String> attributionText = const Value.absent(),
            Value<String> sourceReference = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MediaAssetCompanion(
            id: id,
            mediaType: mediaType,
            licenseId: licenseId,
            attributionText: attributionText,
            sourceReference: sourceReference,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String mediaType,
            required String licenseId,
            required String attributionText,
            required String sourceReference,
            Value<int> rowid = const Value.absent(),
          }) =>
              MediaAssetCompanion.insert(
            id: id,
            mediaType: mediaType,
            licenseId: licenseId,
            attributionText: attributionText,
            sourceReference: sourceReference,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $MediaAssetReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({mediaLinkRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (mediaLinkRefs) db.mediaLink],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (mediaLinkRefs)
                    await $_getPrefetchedData<MediaAssetData, MediaAsset,
                            MediaLinkData>(
                        currentTable: table,
                        referencedTable:
                            $MediaAssetReferences._mediaLinkRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $MediaAssetReferences(db, table, p0).mediaLinkRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.mediaAssetId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $MediaAssetProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    MediaAsset,
    MediaAssetData,
    $MediaAssetFilterComposer,
    $MediaAssetOrderingComposer,
    $MediaAssetAnnotationComposer,
    $MediaAssetCreateCompanionBuilder,
    $MediaAssetUpdateCompanionBuilder,
    (MediaAssetData, $MediaAssetReferences),
    MediaAssetData,
    PrefetchHooks Function({bool mediaLinkRefs})>;
typedef $MediaLinkCreateCompanionBuilder = MediaLinkCompanion Function({
  required String entityStableId,
  required String mediaAssetId,
  Value<int> rowid,
});
typedef $MediaLinkUpdateCompanionBuilder = MediaLinkCompanion Function({
  Value<String> entityStableId,
  Value<String> mediaAssetId,
  Value<int> rowid,
});

final class $MediaLinkReferences
    extends BaseReferences<_$KnowledgeDatabase, MediaLink, MediaLinkData> {
  $MediaLinkReferences(super.$_db, super.$_table, super.$_typedResult);

  static MediaAsset _mediaAssetIdTable(_$KnowledgeDatabase db) =>
      db.mediaAsset.createAlias(
          $_aliasNameGenerator(db.mediaLink.mediaAssetId, db.mediaAsset.id));

  $MediaAssetProcessedTableManager get mediaAssetId {
    final $_column = $_itemColumn<String>('media_asset_id')!;

    final manager = $MediaAssetTableManager($_db, $_db.mediaAsset)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaAssetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $MediaLinkFilterComposer
    extends Composer<_$KnowledgeDatabase, MediaLink> {
  $MediaLinkFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entityStableId => $composableBuilder(
      column: $table.entityStableId,
      builder: (column) => ColumnFilters(column));

  $MediaAssetFilterComposer get mediaAssetId {
    final $MediaAssetFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.mediaAssetId,
        referencedTable: $db.mediaAsset,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $MediaAssetFilterComposer(
              $db: $db,
              $table: $db.mediaAsset,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $MediaLinkOrderingComposer
    extends Composer<_$KnowledgeDatabase, MediaLink> {
  $MediaLinkOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entityStableId => $composableBuilder(
      column: $table.entityStableId,
      builder: (column) => ColumnOrderings(column));

  $MediaAssetOrderingComposer get mediaAssetId {
    final $MediaAssetOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.mediaAssetId,
        referencedTable: $db.mediaAsset,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $MediaAssetOrderingComposer(
              $db: $db,
              $table: $db.mediaAsset,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $MediaLinkAnnotationComposer
    extends Composer<_$KnowledgeDatabase, MediaLink> {
  $MediaLinkAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entityStableId => $composableBuilder(
      column: $table.entityStableId, builder: (column) => column);

  $MediaAssetAnnotationComposer get mediaAssetId {
    final $MediaAssetAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.mediaAssetId,
        referencedTable: $db.mediaAsset,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $MediaAssetAnnotationComposer(
              $db: $db,
              $table: $db.mediaAsset,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $MediaLinkTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    MediaLink,
    MediaLinkData,
    $MediaLinkFilterComposer,
    $MediaLinkOrderingComposer,
    $MediaLinkAnnotationComposer,
    $MediaLinkCreateCompanionBuilder,
    $MediaLinkUpdateCompanionBuilder,
    (MediaLinkData, $MediaLinkReferences),
    MediaLinkData,
    PrefetchHooks Function({bool mediaAssetId})> {
  $MediaLinkTableManager(_$KnowledgeDatabase db, MediaLink table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $MediaLinkFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $MediaLinkOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $MediaLinkAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> entityStableId = const Value.absent(),
            Value<String> mediaAssetId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MediaLinkCompanion(
            entityStableId: entityStableId,
            mediaAssetId: mediaAssetId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String entityStableId,
            required String mediaAssetId,
            Value<int> rowid = const Value.absent(),
          }) =>
              MediaLinkCompanion.insert(
            entityStableId: entityStableId,
            mediaAssetId: mediaAssetId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $MediaLinkReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({mediaAssetId = false}) {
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
                if (mediaAssetId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.mediaAssetId,
                    referencedTable:
                        $MediaLinkReferences._mediaAssetIdTable(db),
                    referencedColumn:
                        $MediaLinkReferences._mediaAssetIdTable(db).id,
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

typedef $MediaLinkProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    MediaLink,
    MediaLinkData,
    $MediaLinkFilterComposer,
    $MediaLinkOrderingComposer,
    $MediaLinkAnnotationComposer,
    $MediaLinkCreateCompanionBuilder,
    $MediaLinkUpdateCompanionBuilder,
    (MediaLinkData, $MediaLinkReferences),
    MediaLinkData,
    PrefetchHooks Function({bool mediaAssetId})>;
typedef $DatasetReleaseCreateCompanionBuilder = DatasetReleaseCompanion
    Function({
  required String version,
  required String checksum,
  required int publishedAt,
  Value<int> rowid,
});
typedef $DatasetReleaseUpdateCompanionBuilder = DatasetReleaseCompanion
    Function({
  Value<String> version,
  Value<String> checksum,
  Value<int> publishedAt,
  Value<int> rowid,
});

final class $DatasetReleaseReferences extends BaseReferences<
    _$KnowledgeDatabase, DatasetRelease, DatasetReleaseData> {
  $DatasetReleaseReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<IdRemap, List<IdRemapData>> _idRemapRefsTable(
          _$KnowledgeDatabase db) =>
      MultiTypedResultKey.fromTable(db.idRemap,
          aliasName: $_aliasNameGenerator(
              db.datasetRelease.version, db.idRemap.datasetReleaseVersion));

  $IdRemapProcessedTableManager get idRemapRefs {
    final manager = $IdRemapTableManager($_db, $_db.idRemap).filter((f) => f
        .datasetReleaseVersion.version
        .sqlEquals($_itemColumn<String>('version')!));

    final cache = $_typedResult.readTableOrNull(_idRemapRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $DatasetReleaseFilterComposer
    extends Composer<_$KnowledgeDatabase, DatasetRelease> {
  $DatasetReleaseFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get checksum => $composableBuilder(
      column: $table.checksum, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get publishedAt => $composableBuilder(
      column: $table.publishedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> idRemapRefs(
      Expression<bool> Function($IdRemapFilterComposer f) f) {
    final $IdRemapFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.version,
        referencedTable: $db.idRemap,
        getReferencedColumn: (t) => t.datasetReleaseVersion,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $IdRemapFilterComposer(
              $db: $db,
              $table: $db.idRemap,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $DatasetReleaseOrderingComposer
    extends Composer<_$KnowledgeDatabase, DatasetRelease> {
  $DatasetReleaseOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get checksum => $composableBuilder(
      column: $table.checksum, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get publishedAt => $composableBuilder(
      column: $table.publishedAt, builder: (column) => ColumnOrderings(column));
}

class $DatasetReleaseAnnotationComposer
    extends Composer<_$KnowledgeDatabase, DatasetRelease> {
  $DatasetReleaseAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

  GeneratedColumn<int> get publishedAt => $composableBuilder(
      column: $table.publishedAt, builder: (column) => column);

  Expression<T> idRemapRefs<T extends Object>(
      Expression<T> Function($IdRemapAnnotationComposer a) f) {
    final $IdRemapAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.version,
        referencedTable: $db.idRemap,
        getReferencedColumn: (t) => t.datasetReleaseVersion,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $IdRemapAnnotationComposer(
              $db: $db,
              $table: $db.idRemap,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $DatasetReleaseTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    DatasetRelease,
    DatasetReleaseData,
    $DatasetReleaseFilterComposer,
    $DatasetReleaseOrderingComposer,
    $DatasetReleaseAnnotationComposer,
    $DatasetReleaseCreateCompanionBuilder,
    $DatasetReleaseUpdateCompanionBuilder,
    (DatasetReleaseData, $DatasetReleaseReferences),
    DatasetReleaseData,
    PrefetchHooks Function({bool idRemapRefs})> {
  $DatasetReleaseTableManager(_$KnowledgeDatabase db, DatasetRelease table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DatasetReleaseFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DatasetReleaseOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DatasetReleaseAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> version = const Value.absent(),
            Value<String> checksum = const Value.absent(),
            Value<int> publishedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              DatasetReleaseCompanion(
            version: version,
            checksum: checksum,
            publishedAt: publishedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String version,
            required String checksum,
            required int publishedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              DatasetReleaseCompanion.insert(
            version: version,
            checksum: checksum,
            publishedAt: publishedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $DatasetReleaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({idRemapRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (idRemapRefs) db.idRemap],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (idRemapRefs)
                    await $_getPrefetchedData<DatasetReleaseData,
                            DatasetRelease, IdRemapData>(
                        currentTable: table,
                        referencedTable:
                            $DatasetReleaseReferences._idRemapRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $DatasetReleaseReferences(db, table, p0)
                                .idRemapRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems.where(
                                (e) => e.datasetReleaseVersion == item.version),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $DatasetReleaseProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    DatasetRelease,
    DatasetReleaseData,
    $DatasetReleaseFilterComposer,
    $DatasetReleaseOrderingComposer,
    $DatasetReleaseAnnotationComposer,
    $DatasetReleaseCreateCompanionBuilder,
    $DatasetReleaseUpdateCompanionBuilder,
    (DatasetReleaseData, $DatasetReleaseReferences),
    DatasetReleaseData,
    PrefetchHooks Function({bool idRemapRefs})>;
typedef $IdRemapCreateCompanionBuilder = IdRemapCompanion Function({
  required String oldStableId,
  required String newStableId,
  required String datasetReleaseVersion,
  Value<int> rowid,
});
typedef $IdRemapUpdateCompanionBuilder = IdRemapCompanion Function({
  Value<String> oldStableId,
  Value<String> newStableId,
  Value<String> datasetReleaseVersion,
  Value<int> rowid,
});

final class $IdRemapReferences
    extends BaseReferences<_$KnowledgeDatabase, IdRemap, IdRemapData> {
  $IdRemapReferences(super.$_db, super.$_table, super.$_typedResult);

  static DatasetRelease _datasetReleaseVersionTable(_$KnowledgeDatabase db) =>
      db.datasetRelease.createAlias($_aliasNameGenerator(
          db.idRemap.datasetReleaseVersion, db.datasetRelease.version));

  $DatasetReleaseProcessedTableManager get datasetReleaseVersion {
    final $_column = $_itemColumn<String>('dataset_release_version')!;

    final manager = $DatasetReleaseTableManager($_db, $_db.datasetRelease)
        .filter((f) => f.version.sqlEquals($_column));
    final item =
        $_typedResult.readTableOrNull(_datasetReleaseVersionTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $IdRemapFilterComposer extends Composer<_$KnowledgeDatabase, IdRemap> {
  $IdRemapFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get oldStableId => $composableBuilder(
      column: $table.oldStableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get newStableId => $composableBuilder(
      column: $table.newStableId, builder: (column) => ColumnFilters(column));

  $DatasetReleaseFilterComposer get datasetReleaseVersion {
    final $DatasetReleaseFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.datasetReleaseVersion,
        referencedTable: $db.datasetRelease,
        getReferencedColumn: (t) => t.version,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $DatasetReleaseFilterComposer(
              $db: $db,
              $table: $db.datasetRelease,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $IdRemapOrderingComposer extends Composer<_$KnowledgeDatabase, IdRemap> {
  $IdRemapOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get oldStableId => $composableBuilder(
      column: $table.oldStableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get newStableId => $composableBuilder(
      column: $table.newStableId, builder: (column) => ColumnOrderings(column));

  $DatasetReleaseOrderingComposer get datasetReleaseVersion {
    final $DatasetReleaseOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.datasetReleaseVersion,
        referencedTable: $db.datasetRelease,
        getReferencedColumn: (t) => t.version,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $DatasetReleaseOrderingComposer(
              $db: $db,
              $table: $db.datasetRelease,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $IdRemapAnnotationComposer
    extends Composer<_$KnowledgeDatabase, IdRemap> {
  $IdRemapAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get oldStableId => $composableBuilder(
      column: $table.oldStableId, builder: (column) => column);

  GeneratedColumn<String> get newStableId => $composableBuilder(
      column: $table.newStableId, builder: (column) => column);

  $DatasetReleaseAnnotationComposer get datasetReleaseVersion {
    final $DatasetReleaseAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.datasetReleaseVersion,
        referencedTable: $db.datasetRelease,
        getReferencedColumn: (t) => t.version,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $DatasetReleaseAnnotationComposer(
              $db: $db,
              $table: $db.datasetRelease,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $IdRemapTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    IdRemap,
    IdRemapData,
    $IdRemapFilterComposer,
    $IdRemapOrderingComposer,
    $IdRemapAnnotationComposer,
    $IdRemapCreateCompanionBuilder,
    $IdRemapUpdateCompanionBuilder,
    (IdRemapData, $IdRemapReferences),
    IdRemapData,
    PrefetchHooks Function({bool datasetReleaseVersion})> {
  $IdRemapTableManager(_$KnowledgeDatabase db, IdRemap table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $IdRemapFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $IdRemapOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $IdRemapAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> oldStableId = const Value.absent(),
            Value<String> newStableId = const Value.absent(),
            Value<String> datasetReleaseVersion = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              IdRemapCompanion(
            oldStableId: oldStableId,
            newStableId: newStableId,
            datasetReleaseVersion: datasetReleaseVersion,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String oldStableId,
            required String newStableId,
            required String datasetReleaseVersion,
            Value<int> rowid = const Value.absent(),
          }) =>
              IdRemapCompanion.insert(
            oldStableId: oldStableId,
            newStableId: newStableId,
            datasetReleaseVersion: datasetReleaseVersion,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map(
                  (e) => (e.readTable(table), $IdRemapReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({datasetReleaseVersion = false}) {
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
                if (datasetReleaseVersion) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.datasetReleaseVersion,
                    referencedTable:
                        $IdRemapReferences._datasetReleaseVersionTable(db),
                    referencedColumn: $IdRemapReferences
                        ._datasetReleaseVersionTable(db)
                        .version,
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

typedef $IdRemapProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    IdRemap,
    IdRemapData,
    $IdRemapFilterComposer,
    $IdRemapOrderingComposer,
    $IdRemapAnnotationComposer,
    $IdRemapCreateCompanionBuilder,
    $IdRemapUpdateCompanionBuilder,
    (IdRemapData, $IdRemapReferences),
    IdRemapData,
    PrefetchHooks Function({bool datasetReleaseVersion})>;
typedef $PackInfoCreateCompanionBuilder = PackInfoCompanion Function({
  required String packId,
  required String packVersion,
  required String languageCode,
  required String tier,
  Value<String> dependsOn,
  required String sourceRelease,
  required int formatVersion,
  Value<int> rowid,
});
typedef $PackInfoUpdateCompanionBuilder = PackInfoCompanion Function({
  Value<String> packId,
  Value<String> packVersion,
  Value<String> languageCode,
  Value<String> tier,
  Value<String> dependsOn,
  Value<String> sourceRelease,
  Value<int> formatVersion,
  Value<int> rowid,
});

class $PackInfoFilterComposer extends Composer<_$KnowledgeDatabase, PackInfo> {
  $PackInfoFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packId => $composableBuilder(
      column: $table.packId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get packVersion => $composableBuilder(
      column: $table.packVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tier => $composableBuilder(
      column: $table.tier, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dependsOn => $composableBuilder(
      column: $table.dependsOn, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceRelease => $composableBuilder(
      column: $table.sourceRelease, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get formatVersion => $composableBuilder(
      column: $table.formatVersion, builder: (column) => ColumnFilters(column));
}

class $PackInfoOrderingComposer
    extends Composer<_$KnowledgeDatabase, PackInfo> {
  $PackInfoOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packId => $composableBuilder(
      column: $table.packId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get packVersion => $composableBuilder(
      column: $table.packVersion, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get languageCode => $composableBuilder(
      column: $table.languageCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tier => $composableBuilder(
      column: $table.tier, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dependsOn => $composableBuilder(
      column: $table.dependsOn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceRelease => $composableBuilder(
      column: $table.sourceRelease,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get formatVersion => $composableBuilder(
      column: $table.formatVersion,
      builder: (column) => ColumnOrderings(column));
}

class $PackInfoAnnotationComposer
    extends Composer<_$KnowledgeDatabase, PackInfo> {
  $PackInfoAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packId =>
      $composableBuilder(column: $table.packId, builder: (column) => column);

  GeneratedColumn<String> get packVersion => $composableBuilder(
      column: $table.packVersion, builder: (column) => column);

  GeneratedColumn<String> get languageCode => $composableBuilder(
      column: $table.languageCode, builder: (column) => column);

  GeneratedColumn<String> get tier =>
      $composableBuilder(column: $table.tier, builder: (column) => column);

  GeneratedColumn<String> get dependsOn =>
      $composableBuilder(column: $table.dependsOn, builder: (column) => column);

  GeneratedColumn<String> get sourceRelease => $composableBuilder(
      column: $table.sourceRelease, builder: (column) => column);

  GeneratedColumn<int> get formatVersion => $composableBuilder(
      column: $table.formatVersion, builder: (column) => column);
}

class $PackInfoTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    PackInfo,
    PackInfoData,
    $PackInfoFilterComposer,
    $PackInfoOrderingComposer,
    $PackInfoAnnotationComposer,
    $PackInfoCreateCompanionBuilder,
    $PackInfoUpdateCompanionBuilder,
    (PackInfoData, BaseReferences<_$KnowledgeDatabase, PackInfo, PackInfoData>),
    PackInfoData,
    PrefetchHooks Function()> {
  $PackInfoTableManager(_$KnowledgeDatabase db, PackInfo table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PackInfoFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PackInfoOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PackInfoAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> packId = const Value.absent(),
            Value<String> packVersion = const Value.absent(),
            Value<String> languageCode = const Value.absent(),
            Value<String> tier = const Value.absent(),
            Value<String> dependsOn = const Value.absent(),
            Value<String> sourceRelease = const Value.absent(),
            Value<int> formatVersion = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PackInfoCompanion(
            packId: packId,
            packVersion: packVersion,
            languageCode: languageCode,
            tier: tier,
            dependsOn: dependsOn,
            sourceRelease: sourceRelease,
            formatVersion: formatVersion,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String packId,
            required String packVersion,
            required String languageCode,
            required String tier,
            Value<String> dependsOn = const Value.absent(),
            required String sourceRelease,
            required int formatVersion,
            Value<int> rowid = const Value.absent(),
          }) =>
              PackInfoCompanion.insert(
            packId: packId,
            packVersion: packVersion,
            languageCode: languageCode,
            tier: tier,
            dependsOn: dependsOn,
            sourceRelease: sourceRelease,
            formatVersion: formatVersion,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $PackInfoProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    PackInfo,
    PackInfoData,
    $PackInfoFilterComposer,
    $PackInfoOrderingComposer,
    $PackInfoAnnotationComposer,
    $PackInfoCreateCompanionBuilder,
    $PackInfoUpdateCompanionBuilder,
    (PackInfoData, BaseReferences<_$KnowledgeDatabase, PackInfo, PackInfoData>),
    PackInfoData,
    PrefetchHooks Function()>;
typedef $LexemeFtsCreateCompanionBuilder = LexemeFtsCompanion Function({
  required String stableId,
  required String lemma,
  required String foldedLemma,
  Value<int> rowid,
});
typedef $LexemeFtsUpdateCompanionBuilder = LexemeFtsCompanion Function({
  Value<String> stableId,
  Value<String> lemma,
  Value<String> foldedLemma,
  Value<int> rowid,
});

class $LexemeFtsFilterComposer
    extends Composer<_$KnowledgeDatabase, LexemeFts> {
  $LexemeFtsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => ColumnFilters(column));
}

class $LexemeFtsOrderingComposer
    extends Composer<_$KnowledgeDatabase, LexemeFts> {
  $LexemeFtsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => ColumnOrderings(column));
}

class $LexemeFtsAnnotationComposer
    extends Composer<_$KnowledgeDatabase, LexemeFts> {
  $LexemeFtsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get lemma =>
      $composableBuilder(column: $table.lemma, builder: (column) => column);

  GeneratedColumn<String> get foldedLemma => $composableBuilder(
      column: $table.foldedLemma, builder: (column) => column);
}

class $LexemeFtsTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    LexemeFts,
    LexemeFt,
    $LexemeFtsFilterComposer,
    $LexemeFtsOrderingComposer,
    $LexemeFtsAnnotationComposer,
    $LexemeFtsCreateCompanionBuilder,
    $LexemeFtsUpdateCompanionBuilder,
    (LexemeFt, BaseReferences<_$KnowledgeDatabase, LexemeFts, LexemeFt>),
    LexemeFt,
    PrefetchHooks Function()> {
  $LexemeFtsTableManager(_$KnowledgeDatabase db, LexemeFts table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LexemeFtsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LexemeFtsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LexemeFtsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> lemma = const Value.absent(),
            Value<String> foldedLemma = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LexemeFtsCompanion(
            stableId: stableId,
            lemma: lemma,
            foldedLemma: foldedLemma,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String lemma,
            required String foldedLemma,
            Value<int> rowid = const Value.absent(),
          }) =>
              LexemeFtsCompanion.insert(
            stableId: stableId,
            lemma: lemma,
            foldedLemma: foldedLemma,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $LexemeFtsProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    LexemeFts,
    LexemeFt,
    $LexemeFtsFilterComposer,
    $LexemeFtsOrderingComposer,
    $LexemeFtsAnnotationComposer,
    $LexemeFtsCreateCompanionBuilder,
    $LexemeFtsUpdateCompanionBuilder,
    (LexemeFt, BaseReferences<_$KnowledgeDatabase, LexemeFts, LexemeFt>),
    LexemeFt,
    PrefetchHooks Function()>;
typedef $TranslationFtsCreateCompanionBuilder = TranslationFtsCompanion
    Function({
  required String stableId,
  required String targetText,
  required String foldedText,
  Value<int> rowid,
});
typedef $TranslationFtsUpdateCompanionBuilder = TranslationFtsCompanion
    Function({
  Value<String> stableId,
  Value<String> targetText,
  Value<String> foldedText,
  Value<int> rowid,
});

class $TranslationFtsFilterComposer
    extends Composer<_$KnowledgeDatabase, TranslationFts> {
  $TranslationFtsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get foldedText => $composableBuilder(
      column: $table.foldedText, builder: (column) => ColumnFilters(column));
}

class $TranslationFtsOrderingComposer
    extends Composer<_$KnowledgeDatabase, TranslationFts> {
  $TranslationFtsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foldedText => $composableBuilder(
      column: $table.foldedText, builder: (column) => ColumnOrderings(column));
}

class $TranslationFtsAnnotationComposer
    extends Composer<_$KnowledgeDatabase, TranslationFts> {
  $TranslationFtsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get targetText => $composableBuilder(
      column: $table.targetText, builder: (column) => column);

  GeneratedColumn<String> get foldedText => $composableBuilder(
      column: $table.foldedText, builder: (column) => column);
}

class $TranslationFtsTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    TranslationFts,
    TranslationFt,
    $TranslationFtsFilterComposer,
    $TranslationFtsOrderingComposer,
    $TranslationFtsAnnotationComposer,
    $TranslationFtsCreateCompanionBuilder,
    $TranslationFtsUpdateCompanionBuilder,
    (
      TranslationFt,
      BaseReferences<_$KnowledgeDatabase, TranslationFts, TranslationFt>
    ),
    TranslationFt,
    PrefetchHooks Function()> {
  $TranslationFtsTableManager(_$KnowledgeDatabase db, TranslationFts table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TranslationFtsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TranslationFtsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TranslationFtsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> targetText = const Value.absent(),
            Value<String> foldedText = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TranslationFtsCompanion(
            stableId: stableId,
            targetText: targetText,
            foldedText: foldedText,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String targetText,
            required String foldedText,
            Value<int> rowid = const Value.absent(),
          }) =>
              TranslationFtsCompanion.insert(
            stableId: stableId,
            targetText: targetText,
            foldedText: foldedText,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $TranslationFtsProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    TranslationFts,
    TranslationFt,
    $TranslationFtsFilterComposer,
    $TranslationFtsOrderingComposer,
    $TranslationFtsAnnotationComposer,
    $TranslationFtsCreateCompanionBuilder,
    $TranslationFtsUpdateCompanionBuilder,
    (
      TranslationFt,
      BaseReferences<_$KnowledgeDatabase, TranslationFts, TranslationFt>
    ),
    TranslationFt,
    PrefetchHooks Function()>;
typedef $DefinitionFtsCreateCompanionBuilder = DefinitionFtsCompanion Function({
  required String stableId,
  required String definitionText,
  Value<int> rowid,
});
typedef $DefinitionFtsUpdateCompanionBuilder = DefinitionFtsCompanion Function({
  Value<String> stableId,
  Value<String> definitionText,
  Value<int> rowid,
});

class $DefinitionFtsFilterComposer
    extends Composer<_$KnowledgeDatabase, DefinitionFts> {
  $DefinitionFtsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get definitionText => $composableBuilder(
      column: $table.definitionText,
      builder: (column) => ColumnFilters(column));
}

class $DefinitionFtsOrderingComposer
    extends Composer<_$KnowledgeDatabase, DefinitionFts> {
  $DefinitionFtsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get definitionText => $composableBuilder(
      column: $table.definitionText,
      builder: (column) => ColumnOrderings(column));
}

class $DefinitionFtsAnnotationComposer
    extends Composer<_$KnowledgeDatabase, DefinitionFts> {
  $DefinitionFtsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get definitionText => $composableBuilder(
      column: $table.definitionText, builder: (column) => column);
}

class $DefinitionFtsTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    DefinitionFts,
    DefinitionFt,
    $DefinitionFtsFilterComposer,
    $DefinitionFtsOrderingComposer,
    $DefinitionFtsAnnotationComposer,
    $DefinitionFtsCreateCompanionBuilder,
    $DefinitionFtsUpdateCompanionBuilder,
    (
      DefinitionFt,
      BaseReferences<_$KnowledgeDatabase, DefinitionFts, DefinitionFt>
    ),
    DefinitionFt,
    PrefetchHooks Function()> {
  $DefinitionFtsTableManager(_$KnowledgeDatabase db, DefinitionFts table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DefinitionFtsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DefinitionFtsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DefinitionFtsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> definitionText = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              DefinitionFtsCompanion(
            stableId: stableId,
            definitionText: definitionText,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String definitionText,
            Value<int> rowid = const Value.absent(),
          }) =>
              DefinitionFtsCompanion.insert(
            stableId: stableId,
            definitionText: definitionText,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $DefinitionFtsProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    DefinitionFts,
    DefinitionFt,
    $DefinitionFtsFilterComposer,
    $DefinitionFtsOrderingComposer,
    $DefinitionFtsAnnotationComposer,
    $DefinitionFtsCreateCompanionBuilder,
    $DefinitionFtsUpdateCompanionBuilder,
    (
      DefinitionFt,
      BaseReferences<_$KnowledgeDatabase, DefinitionFts, DefinitionFt>
    ),
    DefinitionFt,
    PrefetchHooks Function()>;
typedef $LemmaTrigramCreateCompanionBuilder = LemmaTrigramCompanion Function({
  required String stableId,
  required String lemma,
  Value<int> rowid,
});
typedef $LemmaTrigramUpdateCompanionBuilder = LemmaTrigramCompanion Function({
  Value<String> stableId,
  Value<String> lemma,
  Value<int> rowid,
});

class $LemmaTrigramFilterComposer
    extends Composer<_$KnowledgeDatabase, LemmaTrigram> {
  $LemmaTrigramFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnFilters(column));
}

class $LemmaTrigramOrderingComposer
    extends Composer<_$KnowledgeDatabase, LemmaTrigram> {
  $LemmaTrigramOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stableId => $composableBuilder(
      column: $table.stableId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lemma => $composableBuilder(
      column: $table.lemma, builder: (column) => ColumnOrderings(column));
}

class $LemmaTrigramAnnotationComposer
    extends Composer<_$KnowledgeDatabase, LemmaTrigram> {
  $LemmaTrigramAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stableId =>
      $composableBuilder(column: $table.stableId, builder: (column) => column);

  GeneratedColumn<String> get lemma =>
      $composableBuilder(column: $table.lemma, builder: (column) => column);
}

class $LemmaTrigramTableManager extends RootTableManager<
    _$KnowledgeDatabase,
    LemmaTrigram,
    LemmaTrigramData,
    $LemmaTrigramFilterComposer,
    $LemmaTrigramOrderingComposer,
    $LemmaTrigramAnnotationComposer,
    $LemmaTrigramCreateCompanionBuilder,
    $LemmaTrigramUpdateCompanionBuilder,
    (
      LemmaTrigramData,
      BaseReferences<_$KnowledgeDatabase, LemmaTrigram, LemmaTrigramData>
    ),
    LemmaTrigramData,
    PrefetchHooks Function()> {
  $LemmaTrigramTableManager(_$KnowledgeDatabase db, LemmaTrigram table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LemmaTrigramFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LemmaTrigramOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LemmaTrigramAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> stableId = const Value.absent(),
            Value<String> lemma = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LemmaTrigramCompanion(
            stableId: stableId,
            lemma: lemma,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String stableId,
            required String lemma,
            Value<int> rowid = const Value.absent(),
          }) =>
              LemmaTrigramCompanion.insert(
            stableId: stableId,
            lemma: lemma,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $LemmaTrigramProcessedTableManager = ProcessedTableManager<
    _$KnowledgeDatabase,
    LemmaTrigram,
    LemmaTrigramData,
    $LemmaTrigramFilterComposer,
    $LemmaTrigramOrderingComposer,
    $LemmaTrigramAnnotationComposer,
    $LemmaTrigramCreateCompanionBuilder,
    $LemmaTrigramUpdateCompanionBuilder,
    (
      LemmaTrigramData,
      BaseReferences<_$KnowledgeDatabase, LemmaTrigram, LemmaTrigramData>
    ),
    LemmaTrigramData,
    PrefetchHooks Function()>;

class $KnowledgeDatabaseManager {
  final _$KnowledgeDatabase _db;
  $KnowledgeDatabaseManager(this._db);
  $LanguageTableManager get language =>
      $LanguageTableManager(_db, _db.language);
  $SourceRecordTableManager get sourceRecord =>
      $SourceRecordTableManager(_db, _db.sourceRecord);
  $LexemeTableManager get lexeme => $LexemeTableManager(_db, _db.lexeme);
  $LexemeFormTableManager get lexemeForm =>
      $LexemeFormTableManager(_db, _db.lexemeForm);
  $WordSenseTableManager get wordSense =>
      $WordSenseTableManager(_db, _db.wordSense);
  $TranslationTableManager get translation =>
      $TranslationTableManager(_db, _db.translation);
  $PronunciationTableManager get pronunciation =>
      $PronunciationTableManager(_db, _db.pronunciation);
  $ExampleSentenceTableManager get exampleSentence =>
      $ExampleSentenceTableManager(_db, _db.exampleSentence);
  $ExampleLinkTableManager get exampleLink =>
      $ExampleLinkTableManager(_db, _db.exampleLink);
  $ExampleTranslationTableManager get exampleTranslation =>
      $ExampleTranslationTableManager(_db, _db.exampleTranslation);
  $WordRelationTableManager get wordRelation =>
      $WordRelationTableManager(_db, _db.wordRelation);
  $GrammarLinkTableManager get grammarLink =>
      $GrammarLinkTableManager(_db, _db.grammarLink);
  $MediaAssetTableManager get mediaAsset =>
      $MediaAssetTableManager(_db, _db.mediaAsset);
  $MediaLinkTableManager get mediaLink =>
      $MediaLinkTableManager(_db, _db.mediaLink);
  $DatasetReleaseTableManager get datasetRelease =>
      $DatasetReleaseTableManager(_db, _db.datasetRelease);
  $IdRemapTableManager get idRemap => $IdRemapTableManager(_db, _db.idRemap);
  $PackInfoTableManager get packInfo =>
      $PackInfoTableManager(_db, _db.packInfo);
  $LexemeFtsTableManager get lexemeFts =>
      $LexemeFtsTableManager(_db, _db.lexemeFts);
  $TranslationFtsTableManager get translationFts =>
      $TranslationFtsTableManager(_db, _db.translationFts);
  $DefinitionFtsTableManager get definitionFts =>
      $DefinitionFtsTableManager(_db, _db.definitionFts);
  $LemmaTrigramTableManager get lemmaTrigram =>
      $LemmaTrigramTableManager(_db, _db.lemmaTrigram);
}
