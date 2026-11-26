// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalTacticsTable extends LocalTactics
    with TableInfo<$LocalTacticsTable, LocalTactic> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTacticsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
      'team_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorIdMeta =
      const VerificationMeta('authorId');
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
      'author_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorRoleMeta =
      const VerificationMeta('authorRole');
  @override
  late final GeneratedColumn<String> authorRole = GeneratedColumn<String>(
      'author_role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _courtTypeMeta =
      const VerificationMeta('courtType');
  @override
  late final GeneratedColumn<String> courtType = GeneratedColumn<String>(
      'court_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _keyframesJsonMeta =
      const VerificationMeta('keyframesJson');
  @override
  late final GeneratedColumn<String> keyframesJson = GeneratedColumn<String>(
      'keyframes_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _aiProviderMeta =
      const VerificationMeta('aiProvider');
  @override
  late final GeneratedColumn<String> aiProvider = GeneratedColumn<String>(
      'ai_provider', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('manual'));
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _isDirtyMeta =
      const VerificationMeta('isDirty');
  @override
  late final GeneratedColumn<bool> isDirty = GeneratedColumn<bool>(
      'is_dirty', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_dirty" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        teamId,
        authorId,
        authorRole,
        title,
        courtType,
        keyframesJson,
        description,
        aiProvider,
        isDeleted,
        updatedAt,
        isDirty
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_tactics';
  @override
  VerificationContext validateIntegrity(Insertable<LocalTactic> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('team_id')) {
      context.handle(_teamIdMeta,
          teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta));
    } else if (isInserting) {
      context.missing(_teamIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(_authorIdMeta,
          authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta));
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('author_role')) {
      context.handle(
          _authorRoleMeta,
          authorRole.isAcceptableOrUnknown(
              data['author_role']!, _authorRoleMeta));
    } else if (isInserting) {
      context.missing(_authorRoleMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('court_type')) {
      context.handle(_courtTypeMeta,
          courtType.isAcceptableOrUnknown(data['court_type']!, _courtTypeMeta));
    } else if (isInserting) {
      context.missing(_courtTypeMeta);
    }
    if (data.containsKey('keyframes_json')) {
      context.handle(
          _keyframesJsonMeta,
          keyframesJson.isAcceptableOrUnknown(
              data['keyframes_json']!, _keyframesJsonMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('ai_provider')) {
      context.handle(
          _aiProviderMeta,
          aiProvider.isAcceptableOrUnknown(
              data['ai_provider']!, _aiProviderMeta));
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_dirty')) {
      context.handle(_isDirtyMeta,
          isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTactic map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTactic(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      teamId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}team_id'])!,
      authorId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_id'])!,
      authorRole: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_role'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      courtType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}court_type'])!,
      keyframesJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}keyframes_json'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      aiProvider: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ai_provider'])!,
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_deleted'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      isDirty: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_dirty'])!,
    );
  }

  @override
  $LocalTacticsTable createAlias(String alias) {
    return $LocalTacticsTable(attachedDatabase, alias);
  }
}

class LocalTactic extends DataClass implements Insertable<LocalTactic> {
  final String id;
  final String teamId;
  final String authorId;
  final String authorRole;
  final String title;
  final String courtType;
  final String keyframesJson;
  final String description;
  final String aiProvider;
  final bool isDeleted;
  final DateTime updatedAt;
  final bool isDirty;
  const LocalTactic(
      {required this.id,
      required this.teamId,
      required this.authorId,
      required this.authorRole,
      required this.title,
      required this.courtType,
      required this.keyframesJson,
      required this.description,
      required this.aiProvider,
      required this.isDeleted,
      required this.updatedAt,
      required this.isDirty});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['team_id'] = Variable<String>(teamId);
    map['author_id'] = Variable<String>(authorId);
    map['author_role'] = Variable<String>(authorRole);
    map['title'] = Variable<String>(title);
    map['court_type'] = Variable<String>(courtType);
    map['keyframes_json'] = Variable<String>(keyframesJson);
    map['description'] = Variable<String>(description);
    map['ai_provider'] = Variable<String>(aiProvider);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    return map;
  }

  LocalTacticsCompanion toCompanion(bool nullToAbsent) {
    return LocalTacticsCompanion(
      id: Value(id),
      teamId: Value(teamId),
      authorId: Value(authorId),
      authorRole: Value(authorRole),
      title: Value(title),
      courtType: Value(courtType),
      keyframesJson: Value(keyframesJson),
      description: Value(description),
      aiProvider: Value(aiProvider),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
    );
  }

  factory LocalTactic.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTactic(
      id: serializer.fromJson<String>(json['id']),
      teamId: serializer.fromJson<String>(json['teamId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      authorRole: serializer.fromJson<String>(json['authorRole']),
      title: serializer.fromJson<String>(json['title']),
      courtType: serializer.fromJson<String>(json['courtType']),
      keyframesJson: serializer.fromJson<String>(json['keyframesJson']),
      description: serializer.fromJson<String>(json['description']),
      aiProvider: serializer.fromJson<String>(json['aiProvider']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'teamId': serializer.toJson<String>(teamId),
      'authorId': serializer.toJson<String>(authorId),
      'authorRole': serializer.toJson<String>(authorRole),
      'title': serializer.toJson<String>(title),
      'courtType': serializer.toJson<String>(courtType),
      'keyframesJson': serializer.toJson<String>(keyframesJson),
      'description': serializer.toJson<String>(description),
      'aiProvider': serializer.toJson<String>(aiProvider),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
    };
  }

  LocalTactic copyWith(
          {String? id,
          String? teamId,
          String? authorId,
          String? authorRole,
          String? title,
          String? courtType,
          String? keyframesJson,
          String? description,
          String? aiProvider,
          bool? isDeleted,
          DateTime? updatedAt,
          bool? isDirty}) =>
      LocalTactic(
        id: id ?? this.id,
        teamId: teamId ?? this.teamId,
        authorId: authorId ?? this.authorId,
        authorRole: authorRole ?? this.authorRole,
        title: title ?? this.title,
        courtType: courtType ?? this.courtType,
        keyframesJson: keyframesJson ?? this.keyframesJson,
        description: description ?? this.description,
        aiProvider: aiProvider ?? this.aiProvider,
        isDeleted: isDeleted ?? this.isDeleted,
        updatedAt: updatedAt ?? this.updatedAt,
        isDirty: isDirty ?? this.isDirty,
      );
  LocalTactic copyWithCompanion(LocalTacticsCompanion data) {
    return LocalTactic(
      id: data.id.present ? data.id.value : this.id,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      authorRole:
          data.authorRole.present ? data.authorRole.value : this.authorRole,
      title: data.title.present ? data.title.value : this.title,
      courtType: data.courtType.present ? data.courtType.value : this.courtType,
      keyframesJson: data.keyframesJson.present
          ? data.keyframesJson.value
          : this.keyframesJson,
      description:
          data.description.present ? data.description.value : this.description,
      aiProvider:
          data.aiProvider.present ? data.aiProvider.value : this.aiProvider,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTactic(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('authorId: $authorId, ')
          ..write('authorRole: $authorRole, ')
          ..write('title: $title, ')
          ..write('courtType: $courtType, ')
          ..write('keyframesJson: $keyframesJson, ')
          ..write('description: $description, ')
          ..write('aiProvider: $aiProvider, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      teamId,
      authorId,
      authorRole,
      title,
      courtType,
      keyframesJson,
      description,
      aiProvider,
      isDeleted,
      updatedAt,
      isDirty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTactic &&
          other.id == this.id &&
          other.teamId == this.teamId &&
          other.authorId == this.authorId &&
          other.authorRole == this.authorRole &&
          other.title == this.title &&
          other.courtType == this.courtType &&
          other.keyframesJson == this.keyframesJson &&
          other.description == this.description &&
          other.aiProvider == this.aiProvider &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty);
}

class LocalTacticsCompanion extends UpdateCompanion<LocalTactic> {
  final Value<String> id;
  final Value<String> teamId;
  final Value<String> authorId;
  final Value<String> authorRole;
  final Value<String> title;
  final Value<String> courtType;
  final Value<String> keyframesJson;
  final Value<String> description;
  final Value<String> aiProvider;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<int> rowid;
  const LocalTacticsCompanion({
    this.id = const Value.absent(),
    this.teamId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.title = const Value.absent(),
    this.courtType = const Value.absent(),
    this.keyframesJson = const Value.absent(),
    this.description = const Value.absent(),
    this.aiProvider = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTacticsCompanion.insert({
    required String id,
    required String teamId,
    required String authorId,
    required String authorRole,
    required String title,
    required String courtType,
    this.keyframesJson = const Value.absent(),
    this.description = const Value.absent(),
    this.aiProvider = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        teamId = Value(teamId),
        authorId = Value(authorId),
        authorRole = Value(authorRole),
        title = Value(title),
        courtType = Value(courtType),
        updatedAt = Value(updatedAt);
  static Insertable<LocalTactic> custom({
    Expression<String>? id,
    Expression<String>? teamId,
    Expression<String>? authorId,
    Expression<String>? authorRole,
    Expression<String>? title,
    Expression<String>? courtType,
    Expression<String>? keyframesJson,
    Expression<String>? description,
    Expression<String>? aiProvider,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (teamId != null) 'team_id': teamId,
      if (authorId != null) 'author_id': authorId,
      if (authorRole != null) 'author_role': authorRole,
      if (title != null) 'title': title,
      if (courtType != null) 'court_type': courtType,
      if (keyframesJson != null) 'keyframes_json': keyframesJson,
      if (description != null) 'description': description,
      if (aiProvider != null) 'ai_provider': aiProvider,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTacticsCompanion copyWith(
      {Value<String>? id,
      Value<String>? teamId,
      Value<String>? authorId,
      Value<String>? authorRole,
      Value<String>? title,
      Value<String>? courtType,
      Value<String>? keyframesJson,
      Value<String>? description,
      Value<String>? aiProvider,
      Value<bool>? isDeleted,
      Value<DateTime>? updatedAt,
      Value<bool>? isDirty,
      Value<int>? rowid}) {
    return LocalTacticsCompanion(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      authorId: authorId ?? this.authorId,
      authorRole: authorRole ?? this.authorRole,
      title: title ?? this.title,
      courtType: courtType ?? this.courtType,
      keyframesJson: keyframesJson ?? this.keyframesJson,
      description: description ?? this.description,
      aiProvider: aiProvider ?? this.aiProvider,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (authorRole.present) {
      map['author_role'] = Variable<String>(authorRole.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (courtType.present) {
      map['court_type'] = Variable<String>(courtType.value);
    }
    if (keyframesJson.present) {
      map['keyframes_json'] = Variable<String>(keyframesJson.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (aiProvider.present) {
      map['ai_provider'] = Variable<String>(aiProvider.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTacticsCompanion(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('authorId: $authorId, ')
          ..write('authorRole: $authorRole, ')
          ..write('title: $title, ')
          ..write('courtType: $courtType, ')
          ..write('keyframesJson: $keyframesJson, ')
          ..write('description: $description, ')
          ..write('aiProvider: $aiProvider, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPracticeMenusTable extends LocalPracticeMenus
    with TableInfo<$LocalPracticeMenusTable, LocalPracticeMenusData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPracticeMenusTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
      'team_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorIdMeta =
      const VerificationMeta('authorId');
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
      'author_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorRoleMeta =
      const VerificationMeta('authorRole');
  @override
  late final GeneratedColumn<String> authorRole = GeneratedColumn<String>(
      'author_role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _requiredPlayersMeta =
      const VerificationMeta('requiredPlayers');
  @override
  late final GeneratedColumn<int> requiredPlayers = GeneratedColumn<int>(
      'required_players', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
      'memo', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _durationMinMeta =
      const VerificationMeta('durationMin');
  @override
  late final GeneratedColumn<int> durationMin = GeneratedColumn<int>(
      'duration_min', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _courtCountMeta =
      const VerificationMeta('courtCount');
  @override
  late final GeneratedColumn<int> courtCount = GeneratedColumn<int>(
      'court_count', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _linkedTacticIdMeta =
      const VerificationMeta('linkedTacticId');
  @override
  late final GeneratedColumn<String> linkedTacticId = GeneratedColumn<String>(
      'linked_tactic_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _isDirtyMeta =
      const VerificationMeta('isDirty');
  @override
  late final GeneratedColumn<bool> isDirty = GeneratedColumn<bool>(
      'is_dirty', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_dirty" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        teamId,
        authorId,
        authorRole,
        title,
        category,
        requiredPlayers,
        memo,
        durationMin,
        courtCount,
        linkedTacticId,
        isDeleted,
        updatedAt,
        isDirty
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_practice_menus';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalPracticeMenusData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('team_id')) {
      context.handle(_teamIdMeta,
          teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta));
    } else if (isInserting) {
      context.missing(_teamIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(_authorIdMeta,
          authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta));
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('author_role')) {
      context.handle(
          _authorRoleMeta,
          authorRole.isAcceptableOrUnknown(
              data['author_role']!, _authorRoleMeta));
    } else if (isInserting) {
      context.missing(_authorRoleMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('required_players')) {
      context.handle(
          _requiredPlayersMeta,
          requiredPlayers.isAcceptableOrUnknown(
              data['required_players']!, _requiredPlayersMeta));
    }
    if (data.containsKey('memo')) {
      context.handle(
          _memoMeta, memo.isAcceptableOrUnknown(data['memo']!, _memoMeta));
    }
    if (data.containsKey('duration_min')) {
      context.handle(
          _durationMinMeta,
          durationMin.isAcceptableOrUnknown(
              data['duration_min']!, _durationMinMeta));
    }
    if (data.containsKey('court_count')) {
      context.handle(
          _courtCountMeta,
          courtCount.isAcceptableOrUnknown(
              data['court_count']!, _courtCountMeta));
    }
    if (data.containsKey('linked_tactic_id')) {
      context.handle(
          _linkedTacticIdMeta,
          linkedTacticId.isAcceptableOrUnknown(
              data['linked_tactic_id']!, _linkedTacticIdMeta));
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_dirty')) {
      context.handle(_isDirtyMeta,
          isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPracticeMenusData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPracticeMenusData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      teamId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}team_id'])!,
      authorId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_id'])!,
      authorRole: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_role'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      requiredPlayers: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}required_players'])!,
      memo: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}memo'])!,
      durationMin: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_min']),
      courtCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}court_count']),
      linkedTacticId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}linked_tactic_id']),
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_deleted'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      isDirty: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_dirty'])!,
    );
  }

  @override
  $LocalPracticeMenusTable createAlias(String alias) {
    return $LocalPracticeMenusTable(attachedDatabase, alias);
  }
}

class LocalPracticeMenusData extends DataClass
    implements Insertable<LocalPracticeMenusData> {
  final String id;
  final String teamId;
  final String authorId;
  final String authorRole;
  final String title;
  final String category;
  final int requiredPlayers;
  final String memo;
  final int? durationMin;
  final int? courtCount;
  final String? linkedTacticId;
  final bool isDeleted;
  final DateTime updatedAt;
  final bool isDirty;
  const LocalPracticeMenusData(
      {required this.id,
      required this.teamId,
      required this.authorId,
      required this.authorRole,
      required this.title,
      required this.category,
      required this.requiredPlayers,
      required this.memo,
      this.durationMin,
      this.courtCount,
      this.linkedTacticId,
      required this.isDeleted,
      required this.updatedAt,
      required this.isDirty});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['team_id'] = Variable<String>(teamId);
    map['author_id'] = Variable<String>(authorId);
    map['author_role'] = Variable<String>(authorRole);
    map['title'] = Variable<String>(title);
    map['category'] = Variable<String>(category);
    map['required_players'] = Variable<int>(requiredPlayers);
    map['memo'] = Variable<String>(memo);
    if (!nullToAbsent || durationMin != null) {
      map['duration_min'] = Variable<int>(durationMin);
    }
    if (!nullToAbsent || courtCount != null) {
      map['court_count'] = Variable<int>(courtCount);
    }
    if (!nullToAbsent || linkedTacticId != null) {
      map['linked_tactic_id'] = Variable<String>(linkedTacticId);
    }
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    return map;
  }

  LocalPracticeMenusCompanion toCompanion(bool nullToAbsent) {
    return LocalPracticeMenusCompanion(
      id: Value(id),
      teamId: Value(teamId),
      authorId: Value(authorId),
      authorRole: Value(authorRole),
      title: Value(title),
      category: Value(category),
      requiredPlayers: Value(requiredPlayers),
      memo: Value(memo),
      durationMin: durationMin == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMin),
      courtCount: courtCount == null && nullToAbsent
          ? const Value.absent()
          : Value(courtCount),
      linkedTacticId: linkedTacticId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedTacticId),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
    );
  }

  factory LocalPracticeMenusData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPracticeMenusData(
      id: serializer.fromJson<String>(json['id']),
      teamId: serializer.fromJson<String>(json['teamId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      authorRole: serializer.fromJson<String>(json['authorRole']),
      title: serializer.fromJson<String>(json['title']),
      category: serializer.fromJson<String>(json['category']),
      requiredPlayers: serializer.fromJson<int>(json['requiredPlayers']),
      memo: serializer.fromJson<String>(json['memo']),
      durationMin: serializer.fromJson<int?>(json['durationMin']),
      courtCount: serializer.fromJson<int?>(json['courtCount']),
      linkedTacticId: serializer.fromJson<String?>(json['linkedTacticId']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'teamId': serializer.toJson<String>(teamId),
      'authorId': serializer.toJson<String>(authorId),
      'authorRole': serializer.toJson<String>(authorRole),
      'title': serializer.toJson<String>(title),
      'category': serializer.toJson<String>(category),
      'requiredPlayers': serializer.toJson<int>(requiredPlayers),
      'memo': serializer.toJson<String>(memo),
      'durationMin': serializer.toJson<int?>(durationMin),
      'courtCount': serializer.toJson<int?>(courtCount),
      'linkedTacticId': serializer.toJson<String?>(linkedTacticId),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
    };
  }

  LocalPracticeMenusData copyWith(
          {String? id,
          String? teamId,
          String? authorId,
          String? authorRole,
          String? title,
          String? category,
          int? requiredPlayers,
          String? memo,
          Value<int?> durationMin = const Value.absent(),
          Value<int?> courtCount = const Value.absent(),
          Value<String?> linkedTacticId = const Value.absent(),
          bool? isDeleted,
          DateTime? updatedAt,
          bool? isDirty}) =>
      LocalPracticeMenusData(
        id: id ?? this.id,
        teamId: teamId ?? this.teamId,
        authorId: authorId ?? this.authorId,
        authorRole: authorRole ?? this.authorRole,
        title: title ?? this.title,
        category: category ?? this.category,
        requiredPlayers: requiredPlayers ?? this.requiredPlayers,
        memo: memo ?? this.memo,
        durationMin: durationMin.present ? durationMin.value : this.durationMin,
        courtCount: courtCount.present ? courtCount.value : this.courtCount,
        linkedTacticId:
            linkedTacticId.present ? linkedTacticId.value : this.linkedTacticId,
        isDeleted: isDeleted ?? this.isDeleted,
        updatedAt: updatedAt ?? this.updatedAt,
        isDirty: isDirty ?? this.isDirty,
      );
  LocalPracticeMenusData copyWithCompanion(LocalPracticeMenusCompanion data) {
    return LocalPracticeMenusData(
      id: data.id.present ? data.id.value : this.id,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      authorRole:
          data.authorRole.present ? data.authorRole.value : this.authorRole,
      title: data.title.present ? data.title.value : this.title,
      category: data.category.present ? data.category.value : this.category,
      requiredPlayers: data.requiredPlayers.present
          ? data.requiredPlayers.value
          : this.requiredPlayers,
      memo: data.memo.present ? data.memo.value : this.memo,
      durationMin:
          data.durationMin.present ? data.durationMin.value : this.durationMin,
      courtCount:
          data.courtCount.present ? data.courtCount.value : this.courtCount,
      linkedTacticId: data.linkedTacticId.present
          ? data.linkedTacticId.value
          : this.linkedTacticId,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPracticeMenusData(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('authorId: $authorId, ')
          ..write('authorRole: $authorRole, ')
          ..write('title: $title, ')
          ..write('category: $category, ')
          ..write('requiredPlayers: $requiredPlayers, ')
          ..write('memo: $memo, ')
          ..write('durationMin: $durationMin, ')
          ..write('courtCount: $courtCount, ')
          ..write('linkedTacticId: $linkedTacticId, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      teamId,
      authorId,
      authorRole,
      title,
      category,
      requiredPlayers,
      memo,
      durationMin,
      courtCount,
      linkedTacticId,
      isDeleted,
      updatedAt,
      isDirty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPracticeMenusData &&
          other.id == this.id &&
          other.teamId == this.teamId &&
          other.authorId == this.authorId &&
          other.authorRole == this.authorRole &&
          other.title == this.title &&
          other.category == this.category &&
          other.requiredPlayers == this.requiredPlayers &&
          other.memo == this.memo &&
          other.durationMin == this.durationMin &&
          other.courtCount == this.courtCount &&
          other.linkedTacticId == this.linkedTacticId &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty);
}

class LocalPracticeMenusCompanion
    extends UpdateCompanion<LocalPracticeMenusData> {
  final Value<String> id;
  final Value<String> teamId;
  final Value<String> authorId;
  final Value<String> authorRole;
  final Value<String> title;
  final Value<String> category;
  final Value<int> requiredPlayers;
  final Value<String> memo;
  final Value<int?> durationMin;
  final Value<int?> courtCount;
  final Value<String?> linkedTacticId;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<int> rowid;
  const LocalPracticeMenusCompanion({
    this.id = const Value.absent(),
    this.teamId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.title = const Value.absent(),
    this.category = const Value.absent(),
    this.requiredPlayers = const Value.absent(),
    this.memo = const Value.absent(),
    this.durationMin = const Value.absent(),
    this.courtCount = const Value.absent(),
    this.linkedTacticId = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPracticeMenusCompanion.insert({
    required String id,
    required String teamId,
    required String authorId,
    required String authorRole,
    required String title,
    required String category,
    this.requiredPlayers = const Value.absent(),
    this.memo = const Value.absent(),
    this.durationMin = const Value.absent(),
    this.courtCount = const Value.absent(),
    this.linkedTacticId = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        teamId = Value(teamId),
        authorId = Value(authorId),
        authorRole = Value(authorRole),
        title = Value(title),
        category = Value(category),
        updatedAt = Value(updatedAt);
  static Insertable<LocalPracticeMenusData> custom({
    Expression<String>? id,
    Expression<String>? teamId,
    Expression<String>? authorId,
    Expression<String>? authorRole,
    Expression<String>? title,
    Expression<String>? category,
    Expression<int>? requiredPlayers,
    Expression<String>? memo,
    Expression<int>? durationMin,
    Expression<int>? courtCount,
    Expression<String>? linkedTacticId,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (teamId != null) 'team_id': teamId,
      if (authorId != null) 'author_id': authorId,
      if (authorRole != null) 'author_role': authorRole,
      if (title != null) 'title': title,
      if (category != null) 'category': category,
      if (requiredPlayers != null) 'required_players': requiredPlayers,
      if (memo != null) 'memo': memo,
      if (durationMin != null) 'duration_min': durationMin,
      if (courtCount != null) 'court_count': courtCount,
      if (linkedTacticId != null) 'linked_tactic_id': linkedTacticId,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPracticeMenusCompanion copyWith(
      {Value<String>? id,
      Value<String>? teamId,
      Value<String>? authorId,
      Value<String>? authorRole,
      Value<String>? title,
      Value<String>? category,
      Value<int>? requiredPlayers,
      Value<String>? memo,
      Value<int?>? durationMin,
      Value<int?>? courtCount,
      Value<String?>? linkedTacticId,
      Value<bool>? isDeleted,
      Value<DateTime>? updatedAt,
      Value<bool>? isDirty,
      Value<int>? rowid}) {
    return LocalPracticeMenusCompanion(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      authorId: authorId ?? this.authorId,
      authorRole: authorRole ?? this.authorRole,
      title: title ?? this.title,
      category: category ?? this.category,
      requiredPlayers: requiredPlayers ?? this.requiredPlayers,
      memo: memo ?? this.memo,
      durationMin: durationMin ?? this.durationMin,
      courtCount: courtCount ?? this.courtCount,
      linkedTacticId: linkedTacticId ?? this.linkedTacticId,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (authorRole.present) {
      map['author_role'] = Variable<String>(authorRole.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (requiredPlayers.present) {
      map['required_players'] = Variable<int>(requiredPlayers.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (durationMin.present) {
      map['duration_min'] = Variable<int>(durationMin.value);
    }
    if (courtCount.present) {
      map['court_count'] = Variable<int>(courtCount.value);
    }
    if (linkedTacticId.present) {
      map['linked_tactic_id'] = Variable<String>(linkedTacticId.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPracticeMenusCompanion(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('authorId: $authorId, ')
          ..write('authorRole: $authorRole, ')
          ..write('title: $title, ')
          ..write('category: $category, ')
          ..write('requiredPlayers: $requiredPlayers, ')
          ..write('memo: $memo, ')
          ..write('durationMin: $durationMin, ')
          ..write('courtCount: $courtCount, ')
          ..write('linkedTacticId: $linkedTacticId, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPracticeSchedulesTable extends LocalPracticeSchedules
    with TableInfo<$LocalPracticeSchedulesTable, LocalPracticeSchedule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPracticeSchedulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
      'team_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorIdMeta =
      const VerificationMeta('authorId');
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
      'author_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorRoleMeta =
      const VerificationMeta('authorRole');
  @override
  late final GeneratedColumn<String> authorRole = GeneratedColumn<String>(
      'author_role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetDateMeta =
      const VerificationMeta('targetDate');
  @override
  late final GeneratedColumn<DateTime> targetDate = GeneratedColumn<DateTime>(
      'target_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _itemsJsonMeta =
      const VerificationMeta('itemsJson');
  @override
  late final GeneratedColumn<String> itemsJson = GeneratedColumn<String>(
      'items_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _isDirtyMeta =
      const VerificationMeta('isDirty');
  @override
  late final GeneratedColumn<bool> isDirty = GeneratedColumn<bool>(
      'is_dirty', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_dirty" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        teamId,
        authorId,
        authorRole,
        targetDate,
        title,
        itemsJson,
        isDeleted,
        updatedAt,
        isDirty
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_practice_schedules';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalPracticeSchedule> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('team_id')) {
      context.handle(_teamIdMeta,
          teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta));
    } else if (isInserting) {
      context.missing(_teamIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(_authorIdMeta,
          authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta));
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('author_role')) {
      context.handle(
          _authorRoleMeta,
          authorRole.isAcceptableOrUnknown(
              data['author_role']!, _authorRoleMeta));
    } else if (isInserting) {
      context.missing(_authorRoleMeta);
    }
    if (data.containsKey('target_date')) {
      context.handle(
          _targetDateMeta,
          targetDate.isAcceptableOrUnknown(
              data['target_date']!, _targetDateMeta));
    } else if (isInserting) {
      context.missing(_targetDateMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('items_json')) {
      context.handle(_itemsJsonMeta,
          itemsJson.isAcceptableOrUnknown(data['items_json']!, _itemsJsonMeta));
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_dirty')) {
      context.handle(_isDirtyMeta,
          isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPracticeSchedule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPracticeSchedule(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      teamId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}team_id'])!,
      authorId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_id'])!,
      authorRole: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_role'])!,
      targetDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}target_date'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      itemsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}items_json'])!,
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_deleted'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      isDirty: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_dirty'])!,
    );
  }

  @override
  $LocalPracticeSchedulesTable createAlias(String alias) {
    return $LocalPracticeSchedulesTable(attachedDatabase, alias);
  }
}

class LocalPracticeSchedule extends DataClass
    implements Insertable<LocalPracticeSchedule> {
  final String id;
  final String teamId;
  final String authorId;
  final String authorRole;
  final DateTime targetDate;
  final String title;
  final String itemsJson;
  final bool isDeleted;
  final DateTime updatedAt;
  final bool isDirty;
  const LocalPracticeSchedule(
      {required this.id,
      required this.teamId,
      required this.authorId,
      required this.authorRole,
      required this.targetDate,
      required this.title,
      required this.itemsJson,
      required this.isDeleted,
      required this.updatedAt,
      required this.isDirty});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['team_id'] = Variable<String>(teamId);
    map['author_id'] = Variable<String>(authorId);
    map['author_role'] = Variable<String>(authorRole);
    map['target_date'] = Variable<DateTime>(targetDate);
    map['title'] = Variable<String>(title);
    map['items_json'] = Variable<String>(itemsJson);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    return map;
  }

  LocalPracticeSchedulesCompanion toCompanion(bool nullToAbsent) {
    return LocalPracticeSchedulesCompanion(
      id: Value(id),
      teamId: Value(teamId),
      authorId: Value(authorId),
      authorRole: Value(authorRole),
      targetDate: Value(targetDate),
      title: Value(title),
      itemsJson: Value(itemsJson),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
    );
  }

  factory LocalPracticeSchedule.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPracticeSchedule(
      id: serializer.fromJson<String>(json['id']),
      teamId: serializer.fromJson<String>(json['teamId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      authorRole: serializer.fromJson<String>(json['authorRole']),
      targetDate: serializer.fromJson<DateTime>(json['targetDate']),
      title: serializer.fromJson<String>(json['title']),
      itemsJson: serializer.fromJson<String>(json['itemsJson']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'teamId': serializer.toJson<String>(teamId),
      'authorId': serializer.toJson<String>(authorId),
      'authorRole': serializer.toJson<String>(authorRole),
      'targetDate': serializer.toJson<DateTime>(targetDate),
      'title': serializer.toJson<String>(title),
      'itemsJson': serializer.toJson<String>(itemsJson),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
    };
  }

  LocalPracticeSchedule copyWith(
          {String? id,
          String? teamId,
          String? authorId,
          String? authorRole,
          DateTime? targetDate,
          String? title,
          String? itemsJson,
          bool? isDeleted,
          DateTime? updatedAt,
          bool? isDirty}) =>
      LocalPracticeSchedule(
        id: id ?? this.id,
        teamId: teamId ?? this.teamId,
        authorId: authorId ?? this.authorId,
        authorRole: authorRole ?? this.authorRole,
        targetDate: targetDate ?? this.targetDate,
        title: title ?? this.title,
        itemsJson: itemsJson ?? this.itemsJson,
        isDeleted: isDeleted ?? this.isDeleted,
        updatedAt: updatedAt ?? this.updatedAt,
        isDirty: isDirty ?? this.isDirty,
      );
  LocalPracticeSchedule copyWithCompanion(
      LocalPracticeSchedulesCompanion data) {
    return LocalPracticeSchedule(
      id: data.id.present ? data.id.value : this.id,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      authorRole:
          data.authorRole.present ? data.authorRole.value : this.authorRole,
      targetDate:
          data.targetDate.present ? data.targetDate.value : this.targetDate,
      title: data.title.present ? data.title.value : this.title,
      itemsJson: data.itemsJson.present ? data.itemsJson.value : this.itemsJson,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPracticeSchedule(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('authorId: $authorId, ')
          ..write('authorRole: $authorRole, ')
          ..write('targetDate: $targetDate, ')
          ..write('title: $title, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, teamId, authorId, authorRole, targetDate,
      title, itemsJson, isDeleted, updatedAt, isDirty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPracticeSchedule &&
          other.id == this.id &&
          other.teamId == this.teamId &&
          other.authorId == this.authorId &&
          other.authorRole == this.authorRole &&
          other.targetDate == this.targetDate &&
          other.title == this.title &&
          other.itemsJson == this.itemsJson &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty);
}

class LocalPracticeSchedulesCompanion
    extends UpdateCompanion<LocalPracticeSchedule> {
  final Value<String> id;
  final Value<String> teamId;
  final Value<String> authorId;
  final Value<String> authorRole;
  final Value<DateTime> targetDate;
  final Value<String> title;
  final Value<String> itemsJson;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<int> rowid;
  const LocalPracticeSchedulesCompanion({
    this.id = const Value.absent(),
    this.teamId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.title = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPracticeSchedulesCompanion.insert({
    required String id,
    required String teamId,
    required String authorId,
    required String authorRole,
    required DateTime targetDate,
    required String title,
    this.itemsJson = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        teamId = Value(teamId),
        authorId = Value(authorId),
        authorRole = Value(authorRole),
        targetDate = Value(targetDate),
        title = Value(title),
        updatedAt = Value(updatedAt);
  static Insertable<LocalPracticeSchedule> custom({
    Expression<String>? id,
    Expression<String>? teamId,
    Expression<String>? authorId,
    Expression<String>? authorRole,
    Expression<DateTime>? targetDate,
    Expression<String>? title,
    Expression<String>? itemsJson,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (teamId != null) 'team_id': teamId,
      if (authorId != null) 'author_id': authorId,
      if (authorRole != null) 'author_role': authorRole,
      if (targetDate != null) 'target_date': targetDate,
      if (title != null) 'title': title,
      if (itemsJson != null) 'items_json': itemsJson,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPracticeSchedulesCompanion copyWith(
      {Value<String>? id,
      Value<String>? teamId,
      Value<String>? authorId,
      Value<String>? authorRole,
      Value<DateTime>? targetDate,
      Value<String>? title,
      Value<String>? itemsJson,
      Value<bool>? isDeleted,
      Value<DateTime>? updatedAt,
      Value<bool>? isDirty,
      Value<int>? rowid}) {
    return LocalPracticeSchedulesCompanion(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      authorId: authorId ?? this.authorId,
      authorRole: authorRole ?? this.authorRole,
      targetDate: targetDate ?? this.targetDate,
      title: title ?? this.title,
      itemsJson: itemsJson ?? this.itemsJson,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (authorRole.present) {
      map['author_role'] = Variable<String>(authorRole.value);
    }
    if (targetDate.present) {
      map['target_date'] = Variable<DateTime>(targetDate.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (itemsJson.present) {
      map['items_json'] = Variable<String>(itemsJson.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPracticeSchedulesCompanion(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('authorId: $authorId, ')
          ..write('authorRole: $authorRole, ')
          ..write('targetDate: $targetDate, ')
          ..write('title: $title, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalVideosTable extends LocalVideos
    with TableInfo<$LocalVideosTable, LocalVideo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalVideosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
      'team_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _uploaderIdMeta =
      const VerificationMeta('uploaderId');
  @override
  late final GeneratedColumn<String> uploaderId = GeneratedColumn<String>(
      'uploader_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _localFilePathMeta =
      const VerificationMeta('localFilePath');
  @override
  late final GeneratedColumn<String> localFilePath = GeneratedColumn<String>(
      'local_file_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _storagePathMeta =
      const VerificationMeta('storagePath');
  @override
  late final GeneratedColumn<String> storagePath = GeneratedColumn<String>(
      'storage_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fileSizeBytesMeta =
      const VerificationMeta('fileSizeBytes');
  @override
  late final GeneratedColumn<int> fileSizeBytes = GeneratedColumn<int>(
      'file_size_bytes', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _durationSecMeta =
      const VerificationMeta('durationSec');
  @override
  late final GeneratedColumn<int> durationSec = GeneratedColumn<int>(
      'duration_sec', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isSharedCloudMeta =
      const VerificationMeta('isSharedCloud');
  @override
  late final GeneratedColumn<bool> isSharedCloud = GeneratedColumn<bool>(
      'is_shared_cloud', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_shared_cloud" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        teamId,
        uploaderId,
        title,
        localFilePath,
        storagePath,
        fileSizeBytes,
        durationSec,
        isSharedCloud,
        isDeleted,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_videos';
  @override
  VerificationContext validateIntegrity(Insertable<LocalVideo> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('team_id')) {
      context.handle(_teamIdMeta,
          teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta));
    } else if (isInserting) {
      context.missing(_teamIdMeta);
    }
    if (data.containsKey('uploader_id')) {
      context.handle(
          _uploaderIdMeta,
          uploaderId.isAcceptableOrUnknown(
              data['uploader_id']!, _uploaderIdMeta));
    } else if (isInserting) {
      context.missing(_uploaderIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('local_file_path')) {
      context.handle(
          _localFilePathMeta,
          localFilePath.isAcceptableOrUnknown(
              data['local_file_path']!, _localFilePathMeta));
    }
    if (data.containsKey('storage_path')) {
      context.handle(
          _storagePathMeta,
          storagePath.isAcceptableOrUnknown(
              data['storage_path']!, _storagePathMeta));
    }
    if (data.containsKey('file_size_bytes')) {
      context.handle(
          _fileSizeBytesMeta,
          fileSizeBytes.isAcceptableOrUnknown(
              data['file_size_bytes']!, _fileSizeBytesMeta));
    }
    if (data.containsKey('duration_sec')) {
      context.handle(
          _durationSecMeta,
          durationSec.isAcceptableOrUnknown(
              data['duration_sec']!, _durationSecMeta));
    }
    if (data.containsKey('is_shared_cloud')) {
      context.handle(
          _isSharedCloudMeta,
          isSharedCloud.isAcceptableOrUnknown(
              data['is_shared_cloud']!, _isSharedCloudMeta));
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalVideo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalVideo(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      teamId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}team_id'])!,
      uploaderId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}uploader_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      localFilePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}local_file_path']),
      storagePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}storage_path']),
      fileSizeBytes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}file_size_bytes'])!,
      durationSec: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_sec'])!,
      isSharedCloud: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_shared_cloud'])!,
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_deleted'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalVideosTable createAlias(String alias) {
    return $LocalVideosTable(attachedDatabase, alias);
  }
}

class LocalVideo extends DataClass implements Insertable<LocalVideo> {
  final String id;
  final String teamId;
  final String uploaderId;
  final String title;
  final String? localFilePath;
  final String? storagePath;
  final int fileSizeBytes;
  final int durationSec;
  final bool isSharedCloud;
  final bool isDeleted;
  final DateTime updatedAt;
  const LocalVideo(
      {required this.id,
      required this.teamId,
      required this.uploaderId,
      required this.title,
      this.localFilePath,
      this.storagePath,
      required this.fileSizeBytes,
      required this.durationSec,
      required this.isSharedCloud,
      required this.isDeleted,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['team_id'] = Variable<String>(teamId);
    map['uploader_id'] = Variable<String>(uploaderId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || localFilePath != null) {
      map['local_file_path'] = Variable<String>(localFilePath);
    }
    if (!nullToAbsent || storagePath != null) {
      map['storage_path'] = Variable<String>(storagePath);
    }
    map['file_size_bytes'] = Variable<int>(fileSizeBytes);
    map['duration_sec'] = Variable<int>(durationSec);
    map['is_shared_cloud'] = Variable<bool>(isSharedCloud);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalVideosCompanion toCompanion(bool nullToAbsent) {
    return LocalVideosCompanion(
      id: Value(id),
      teamId: Value(teamId),
      uploaderId: Value(uploaderId),
      title: Value(title),
      localFilePath: localFilePath == null && nullToAbsent
          ? const Value.absent()
          : Value(localFilePath),
      storagePath: storagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(storagePath),
      fileSizeBytes: Value(fileSizeBytes),
      durationSec: Value(durationSec),
      isSharedCloud: Value(isSharedCloud),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalVideo.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalVideo(
      id: serializer.fromJson<String>(json['id']),
      teamId: serializer.fromJson<String>(json['teamId']),
      uploaderId: serializer.fromJson<String>(json['uploaderId']),
      title: serializer.fromJson<String>(json['title']),
      localFilePath: serializer.fromJson<String?>(json['localFilePath']),
      storagePath: serializer.fromJson<String?>(json['storagePath']),
      fileSizeBytes: serializer.fromJson<int>(json['fileSizeBytes']),
      durationSec: serializer.fromJson<int>(json['durationSec']),
      isSharedCloud: serializer.fromJson<bool>(json['isSharedCloud']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'teamId': serializer.toJson<String>(teamId),
      'uploaderId': serializer.toJson<String>(uploaderId),
      'title': serializer.toJson<String>(title),
      'localFilePath': serializer.toJson<String?>(localFilePath),
      'storagePath': serializer.toJson<String?>(storagePath),
      'fileSizeBytes': serializer.toJson<int>(fileSizeBytes),
      'durationSec': serializer.toJson<int>(durationSec),
      'isSharedCloud': serializer.toJson<bool>(isSharedCloud),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalVideo copyWith(
          {String? id,
          String? teamId,
          String? uploaderId,
          String? title,
          Value<String?> localFilePath = const Value.absent(),
          Value<String?> storagePath = const Value.absent(),
          int? fileSizeBytes,
          int? durationSec,
          bool? isSharedCloud,
          bool? isDeleted,
          DateTime? updatedAt}) =>
      LocalVideo(
        id: id ?? this.id,
        teamId: teamId ?? this.teamId,
        uploaderId: uploaderId ?? this.uploaderId,
        title: title ?? this.title,
        localFilePath:
            localFilePath.present ? localFilePath.value : this.localFilePath,
        storagePath: storagePath.present ? storagePath.value : this.storagePath,
        fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
        durationSec: durationSec ?? this.durationSec,
        isSharedCloud: isSharedCloud ?? this.isSharedCloud,
        isDeleted: isDeleted ?? this.isDeleted,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  LocalVideo copyWithCompanion(LocalVideosCompanion data) {
    return LocalVideo(
      id: data.id.present ? data.id.value : this.id,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      uploaderId:
          data.uploaderId.present ? data.uploaderId.value : this.uploaderId,
      title: data.title.present ? data.title.value : this.title,
      localFilePath: data.localFilePath.present
          ? data.localFilePath.value
          : this.localFilePath,
      storagePath:
          data.storagePath.present ? data.storagePath.value : this.storagePath,
      fileSizeBytes: data.fileSizeBytes.present
          ? data.fileSizeBytes.value
          : this.fileSizeBytes,
      durationSec:
          data.durationSec.present ? data.durationSec.value : this.durationSec,
      isSharedCloud: data.isSharedCloud.present
          ? data.isSharedCloud.value
          : this.isSharedCloud,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalVideo(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('uploaderId: $uploaderId, ')
          ..write('title: $title, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('storagePath: $storagePath, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('durationSec: $durationSec, ')
          ..write('isSharedCloud: $isSharedCloud, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      teamId,
      uploaderId,
      title,
      localFilePath,
      storagePath,
      fileSizeBytes,
      durationSec,
      isSharedCloud,
      isDeleted,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalVideo &&
          other.id == this.id &&
          other.teamId == this.teamId &&
          other.uploaderId == this.uploaderId &&
          other.title == this.title &&
          other.localFilePath == this.localFilePath &&
          other.storagePath == this.storagePath &&
          other.fileSizeBytes == this.fileSizeBytes &&
          other.durationSec == this.durationSec &&
          other.isSharedCloud == this.isSharedCloud &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt);
}

class LocalVideosCompanion extends UpdateCompanion<LocalVideo> {
  final Value<String> id;
  final Value<String> teamId;
  final Value<String> uploaderId;
  final Value<String> title;
  final Value<String?> localFilePath;
  final Value<String?> storagePath;
  final Value<int> fileSizeBytes;
  final Value<int> durationSec;
  final Value<bool> isSharedCloud;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalVideosCompanion({
    this.id = const Value.absent(),
    this.teamId = const Value.absent(),
    this.uploaderId = const Value.absent(),
    this.title = const Value.absent(),
    this.localFilePath = const Value.absent(),
    this.storagePath = const Value.absent(),
    this.fileSizeBytes = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.isSharedCloud = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalVideosCompanion.insert({
    required String id,
    required String teamId,
    required String uploaderId,
    required String title,
    this.localFilePath = const Value.absent(),
    this.storagePath = const Value.absent(),
    this.fileSizeBytes = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.isSharedCloud = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        teamId = Value(teamId),
        uploaderId = Value(uploaderId),
        title = Value(title),
        updatedAt = Value(updatedAt);
  static Insertable<LocalVideo> custom({
    Expression<String>? id,
    Expression<String>? teamId,
    Expression<String>? uploaderId,
    Expression<String>? title,
    Expression<String>? localFilePath,
    Expression<String>? storagePath,
    Expression<int>? fileSizeBytes,
    Expression<int>? durationSec,
    Expression<bool>? isSharedCloud,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (teamId != null) 'team_id': teamId,
      if (uploaderId != null) 'uploader_id': uploaderId,
      if (title != null) 'title': title,
      if (localFilePath != null) 'local_file_path': localFilePath,
      if (storagePath != null) 'storage_path': storagePath,
      if (fileSizeBytes != null) 'file_size_bytes': fileSizeBytes,
      if (durationSec != null) 'duration_sec': durationSec,
      if (isSharedCloud != null) 'is_shared_cloud': isSharedCloud,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalVideosCompanion copyWith(
      {Value<String>? id,
      Value<String>? teamId,
      Value<String>? uploaderId,
      Value<String>? title,
      Value<String?>? localFilePath,
      Value<String?>? storagePath,
      Value<int>? fileSizeBytes,
      Value<int>? durationSec,
      Value<bool>? isSharedCloud,
      Value<bool>? isDeleted,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return LocalVideosCompanion(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      uploaderId: uploaderId ?? this.uploaderId,
      title: title ?? this.title,
      localFilePath: localFilePath ?? this.localFilePath,
      storagePath: storagePath ?? this.storagePath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      durationSec: durationSec ?? this.durationSec,
      isSharedCloud: isSharedCloud ?? this.isSharedCloud,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (uploaderId.present) {
      map['uploader_id'] = Variable<String>(uploaderId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (localFilePath.present) {
      map['local_file_path'] = Variable<String>(localFilePath.value);
    }
    if (storagePath.present) {
      map['storage_path'] = Variable<String>(storagePath.value);
    }
    if (fileSizeBytes.present) {
      map['file_size_bytes'] = Variable<int>(fileSizeBytes.value);
    }
    if (durationSec.present) {
      map['duration_sec'] = Variable<int>(durationSec.value);
    }
    if (isSharedCloud.present) {
      map['is_shared_cloud'] = Variable<bool>(isSharedCloud.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalVideosCompanion(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('uploaderId: $uploaderId, ')
          ..write('title: $title, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('storagePath: $storagePath, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('durationSec: $durationSec, ')
          ..write('isSharedCloud: $isSharedCloud, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalGamesTable extends LocalGames
    with TableInfo<$LocalGamesTable, LocalGame> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalGamesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
      'team_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _ruleTypeMeta =
      const VerificationMeta('ruleType');
  @override
  late final GeneratedColumn<String> ruleType = GeneratedColumn<String>(
      'rule_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _ruleConfigJsonMeta =
      const VerificationMeta('ruleConfigJson');
  @override
  late final GeneratedColumn<String> ruleConfigJson = GeneratedColumn<String>(
      'rule_config_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _opponentNameMeta =
      const VerificationMeta('opponentName');
  @override
  late final GeneratedColumn<String> opponentName = GeneratedColumn<String>(
      'opponent_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _homeScoreMeta =
      const VerificationMeta('homeScore');
  @override
  late final GeneratedColumn<int> homeScore = GeneratedColumn<int>(
      'home_score', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _awayScoreMeta =
      const VerificationMeta('awayScore');
  @override
  late final GeneratedColumn<int> awayScore = GeneratedColumn<int>(
      'away_score', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _gameLogJsonMeta =
      const VerificationMeta('gameLogJson');
  @override
  late final GeneratedColumn<String> gameLogJson = GeneratedColumn<String>(
      'game_log_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('{}'));
  static const VerificationMeta _playedAtMeta =
      const VerificationMeta('playedAt');
  @override
  late final GeneratedColumn<DateTime> playedAt = GeneratedColumn<DateTime>(
      'played_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _isDirtyMeta =
      const VerificationMeta('isDirty');
  @override
  late final GeneratedColumn<bool> isDirty = GeneratedColumn<bool>(
      'is_dirty', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_dirty" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        teamId,
        ruleType,
        ruleConfigJson,
        opponentName,
        homeScore,
        awayScore,
        gameLogJson,
        playedAt,
        isDeleted,
        updatedAt,
        isDirty
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_games';
  @override
  VerificationContext validateIntegrity(Insertable<LocalGame> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('team_id')) {
      context.handle(_teamIdMeta,
          teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta));
    } else if (isInserting) {
      context.missing(_teamIdMeta);
    }
    if (data.containsKey('rule_type')) {
      context.handle(_ruleTypeMeta,
          ruleType.isAcceptableOrUnknown(data['rule_type']!, _ruleTypeMeta));
    } else if (isInserting) {
      context.missing(_ruleTypeMeta);
    }
    if (data.containsKey('rule_config_json')) {
      context.handle(
          _ruleConfigJsonMeta,
          ruleConfigJson.isAcceptableOrUnknown(
              data['rule_config_json']!, _ruleConfigJsonMeta));
    } else if (isInserting) {
      context.missing(_ruleConfigJsonMeta);
    }
    if (data.containsKey('opponent_name')) {
      context.handle(
          _opponentNameMeta,
          opponentName.isAcceptableOrUnknown(
              data['opponent_name']!, _opponentNameMeta));
    } else if (isInserting) {
      context.missing(_opponentNameMeta);
    }
    if (data.containsKey('home_score')) {
      context.handle(_homeScoreMeta,
          homeScore.isAcceptableOrUnknown(data['home_score']!, _homeScoreMeta));
    }
    if (data.containsKey('away_score')) {
      context.handle(_awayScoreMeta,
          awayScore.isAcceptableOrUnknown(data['away_score']!, _awayScoreMeta));
    }
    if (data.containsKey('game_log_json')) {
      context.handle(
          _gameLogJsonMeta,
          gameLogJson.isAcceptableOrUnknown(
              data['game_log_json']!, _gameLogJsonMeta));
    }
    if (data.containsKey('played_at')) {
      context.handle(_playedAtMeta,
          playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta));
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_dirty')) {
      context.handle(_isDirtyMeta,
          isDirty.isAcceptableOrUnknown(data['is_dirty']!, _isDirtyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalGame map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalGame(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      teamId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}team_id'])!,
      ruleType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rule_type'])!,
      ruleConfigJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}rule_config_json'])!,
      opponentName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}opponent_name'])!,
      homeScore: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}home_score'])!,
      awayScore: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}away_score'])!,
      gameLogJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}game_log_json'])!,
      playedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}played_at'])!,
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_deleted'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      isDirty: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_dirty'])!,
    );
  }

  @override
  $LocalGamesTable createAlias(String alias) {
    return $LocalGamesTable(attachedDatabase, alias);
  }
}

class LocalGame extends DataClass implements Insertable<LocalGame> {
  final String id;
  final String teamId;
  final String ruleType;
  final String ruleConfigJson;
  final String opponentName;
  final int homeScore;
  final int awayScore;
  final String gameLogJson;
  final DateTime playedAt;
  final bool isDeleted;
  final DateTime updatedAt;
  final bool isDirty;
  const LocalGame(
      {required this.id,
      required this.teamId,
      required this.ruleType,
      required this.ruleConfigJson,
      required this.opponentName,
      required this.homeScore,
      required this.awayScore,
      required this.gameLogJson,
      required this.playedAt,
      required this.isDeleted,
      required this.updatedAt,
      required this.isDirty});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['team_id'] = Variable<String>(teamId);
    map['rule_type'] = Variable<String>(ruleType);
    map['rule_config_json'] = Variable<String>(ruleConfigJson);
    map['opponent_name'] = Variable<String>(opponentName);
    map['home_score'] = Variable<int>(homeScore);
    map['away_score'] = Variable<int>(awayScore);
    map['game_log_json'] = Variable<String>(gameLogJson);
    map['played_at'] = Variable<DateTime>(playedAt);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_dirty'] = Variable<bool>(isDirty);
    return map;
  }

  LocalGamesCompanion toCompanion(bool nullToAbsent) {
    return LocalGamesCompanion(
      id: Value(id),
      teamId: Value(teamId),
      ruleType: Value(ruleType),
      ruleConfigJson: Value(ruleConfigJson),
      opponentName: Value(opponentName),
      homeScore: Value(homeScore),
      awayScore: Value(awayScore),
      gameLogJson: Value(gameLogJson),
      playedAt: Value(playedAt),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
      isDirty: Value(isDirty),
    );
  }

  factory LocalGame.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalGame(
      id: serializer.fromJson<String>(json['id']),
      teamId: serializer.fromJson<String>(json['teamId']),
      ruleType: serializer.fromJson<String>(json['ruleType']),
      ruleConfigJson: serializer.fromJson<String>(json['ruleConfigJson']),
      opponentName: serializer.fromJson<String>(json['opponentName']),
      homeScore: serializer.fromJson<int>(json['homeScore']),
      awayScore: serializer.fromJson<int>(json['awayScore']),
      gameLogJson: serializer.fromJson<String>(json['gameLogJson']),
      playedAt: serializer.fromJson<DateTime>(json['playedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDirty: serializer.fromJson<bool>(json['isDirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'teamId': serializer.toJson<String>(teamId),
      'ruleType': serializer.toJson<String>(ruleType),
      'ruleConfigJson': serializer.toJson<String>(ruleConfigJson),
      'opponentName': serializer.toJson<String>(opponentName),
      'homeScore': serializer.toJson<int>(homeScore),
      'awayScore': serializer.toJson<int>(awayScore),
      'gameLogJson': serializer.toJson<String>(gameLogJson),
      'playedAt': serializer.toJson<DateTime>(playedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDirty': serializer.toJson<bool>(isDirty),
    };
  }

  LocalGame copyWith(
          {String? id,
          String? teamId,
          String? ruleType,
          String? ruleConfigJson,
          String? opponentName,
          int? homeScore,
          int? awayScore,
          String? gameLogJson,
          DateTime? playedAt,
          bool? isDeleted,
          DateTime? updatedAt,
          bool? isDirty}) =>
      LocalGame(
        id: id ?? this.id,
        teamId: teamId ?? this.teamId,
        ruleType: ruleType ?? this.ruleType,
        ruleConfigJson: ruleConfigJson ?? this.ruleConfigJson,
        opponentName: opponentName ?? this.opponentName,
        homeScore: homeScore ?? this.homeScore,
        awayScore: awayScore ?? this.awayScore,
        gameLogJson: gameLogJson ?? this.gameLogJson,
        playedAt: playedAt ?? this.playedAt,
        isDeleted: isDeleted ?? this.isDeleted,
        updatedAt: updatedAt ?? this.updatedAt,
        isDirty: isDirty ?? this.isDirty,
      );
  LocalGame copyWithCompanion(LocalGamesCompanion data) {
    return LocalGame(
      id: data.id.present ? data.id.value : this.id,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      ruleType: data.ruleType.present ? data.ruleType.value : this.ruleType,
      ruleConfigJson: data.ruleConfigJson.present
          ? data.ruleConfigJson.value
          : this.ruleConfigJson,
      opponentName: data.opponentName.present
          ? data.opponentName.value
          : this.opponentName,
      homeScore: data.homeScore.present ? data.homeScore.value : this.homeScore,
      awayScore: data.awayScore.present ? data.awayScore.value : this.awayScore,
      gameLogJson:
          data.gameLogJson.present ? data.gameLogJson.value : this.gameLogJson,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDirty: data.isDirty.present ? data.isDirty.value : this.isDirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalGame(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('ruleType: $ruleType, ')
          ..write('ruleConfigJson: $ruleConfigJson, ')
          ..write('opponentName: $opponentName, ')
          ..write('homeScore: $homeScore, ')
          ..write('awayScore: $awayScore, ')
          ..write('gameLogJson: $gameLogJson, ')
          ..write('playedAt: $playedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      teamId,
      ruleType,
      ruleConfigJson,
      opponentName,
      homeScore,
      awayScore,
      gameLogJson,
      playedAt,
      isDeleted,
      updatedAt,
      isDirty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalGame &&
          other.id == this.id &&
          other.teamId == this.teamId &&
          other.ruleType == this.ruleType &&
          other.ruleConfigJson == this.ruleConfigJson &&
          other.opponentName == this.opponentName &&
          other.homeScore == this.homeScore &&
          other.awayScore == this.awayScore &&
          other.gameLogJson == this.gameLogJson &&
          other.playedAt == this.playedAt &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt &&
          other.isDirty == this.isDirty);
}

class LocalGamesCompanion extends UpdateCompanion<LocalGame> {
  final Value<String> id;
  final Value<String> teamId;
  final Value<String> ruleType;
  final Value<String> ruleConfigJson;
  final Value<String> opponentName;
  final Value<int> homeScore;
  final Value<int> awayScore;
  final Value<String> gameLogJson;
  final Value<DateTime> playedAt;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<bool> isDirty;
  final Value<int> rowid;
  const LocalGamesCompanion({
    this.id = const Value.absent(),
    this.teamId = const Value.absent(),
    this.ruleType = const Value.absent(),
    this.ruleConfigJson = const Value.absent(),
    this.opponentName = const Value.absent(),
    this.homeScore = const Value.absent(),
    this.awayScore = const Value.absent(),
    this.gameLogJson = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalGamesCompanion.insert({
    required String id,
    required String teamId,
    required String ruleType,
    required String ruleConfigJson,
    required String opponentName,
    this.homeScore = const Value.absent(),
    this.awayScore = const Value.absent(),
    this.gameLogJson = const Value.absent(),
    required DateTime playedAt,
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.isDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        teamId = Value(teamId),
        ruleType = Value(ruleType),
        ruleConfigJson = Value(ruleConfigJson),
        opponentName = Value(opponentName),
        playedAt = Value(playedAt),
        updatedAt = Value(updatedAt);
  static Insertable<LocalGame> custom({
    Expression<String>? id,
    Expression<String>? teamId,
    Expression<String>? ruleType,
    Expression<String>? ruleConfigJson,
    Expression<String>? opponentName,
    Expression<int>? homeScore,
    Expression<int>? awayScore,
    Expression<String>? gameLogJson,
    Expression<DateTime>? playedAt,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (teamId != null) 'team_id': teamId,
      if (ruleType != null) 'rule_type': ruleType,
      if (ruleConfigJson != null) 'rule_config_json': ruleConfigJson,
      if (opponentName != null) 'opponent_name': opponentName,
      if (homeScore != null) 'home_score': homeScore,
      if (awayScore != null) 'away_score': awayScore,
      if (gameLogJson != null) 'game_log_json': gameLogJson,
      if (playedAt != null) 'played_at': playedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDirty != null) 'is_dirty': isDirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalGamesCompanion copyWith(
      {Value<String>? id,
      Value<String>? teamId,
      Value<String>? ruleType,
      Value<String>? ruleConfigJson,
      Value<String>? opponentName,
      Value<int>? homeScore,
      Value<int>? awayScore,
      Value<String>? gameLogJson,
      Value<DateTime>? playedAt,
      Value<bool>? isDeleted,
      Value<DateTime>? updatedAt,
      Value<bool>? isDirty,
      Value<int>? rowid}) {
    return LocalGamesCompanion(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      ruleType: ruleType ?? this.ruleType,
      ruleConfigJson: ruleConfigJson ?? this.ruleConfigJson,
      opponentName: opponentName ?? this.opponentName,
      homeScore: homeScore ?? this.homeScore,
      awayScore: awayScore ?? this.awayScore,
      gameLogJson: gameLogJson ?? this.gameLogJson,
      playedAt: playedAt ?? this.playedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      isDirty: isDirty ?? this.isDirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (ruleType.present) {
      map['rule_type'] = Variable<String>(ruleType.value);
    }
    if (ruleConfigJson.present) {
      map['rule_config_json'] = Variable<String>(ruleConfigJson.value);
    }
    if (opponentName.present) {
      map['opponent_name'] = Variable<String>(opponentName.value);
    }
    if (homeScore.present) {
      map['home_score'] = Variable<int>(homeScore.value);
    }
    if (awayScore.present) {
      map['away_score'] = Variable<int>(awayScore.value);
    }
    if (gameLogJson.present) {
      map['game_log_json'] = Variable<String>(gameLogJson.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<DateTime>(playedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDirty.present) {
      map['is_dirty'] = Variable<bool>(isDirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalGamesCompanion(')
          ..write('id: $id, ')
          ..write('teamId: $teamId, ')
          ..write('ruleType: $ruleType, ')
          ..write('ruleConfigJson: $ruleConfigJson, ')
          ..write('opponentName: $opponentName, ')
          ..write('homeScore: $homeScore, ')
          ..write('awayScore: $awayScore, ')
          ..write('gameLogJson: $gameLogJson, ')
          ..write('playedAt: $playedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDirty: $isDirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalTacticsTable localTactics = $LocalTacticsTable(this);
  late final $LocalPracticeMenusTable localPracticeMenus =
      $LocalPracticeMenusTable(this);
  late final $LocalPracticeSchedulesTable localPracticeSchedules =
      $LocalPracticeSchedulesTable(this);
  late final $LocalVideosTable localVideos = $LocalVideosTable(this);
  late final $LocalGamesTable localGames = $LocalGamesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        localTactics,
        localPracticeMenus,
        localPracticeSchedules,
        localVideos,
        localGames
      ];
}

typedef $$LocalTacticsTableCreateCompanionBuilder = LocalTacticsCompanion
    Function({
  required String id,
  required String teamId,
  required String authorId,
  required String authorRole,
  required String title,
  required String courtType,
  Value<String> keyframesJson,
  Value<String> description,
  Value<String> aiProvider,
  Value<bool> isDeleted,
  required DateTime updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});
typedef $$LocalTacticsTableUpdateCompanionBuilder = LocalTacticsCompanion
    Function({
  Value<String> id,
  Value<String> teamId,
  Value<String> authorId,
  Value<String> authorRole,
  Value<String> title,
  Value<String> courtType,
  Value<String> keyframesJson,
  Value<String> description,
  Value<String> aiProvider,
  Value<bool> isDeleted,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});

class $$LocalTacticsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalTacticsTable> {
  $$LocalTacticsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get courtType => $composableBuilder(
      column: $table.courtType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get keyframesJson => $composableBuilder(
      column: $table.keyframesJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get aiProvider => $composableBuilder(
      column: $table.aiProvider, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnFilters(column));
}

class $$LocalTacticsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalTacticsTable> {
  $$LocalTacticsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get courtType => $composableBuilder(
      column: $table.courtType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get keyframesJson => $composableBuilder(
      column: $table.keyframesJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get aiProvider => $composableBuilder(
      column: $table.aiProvider, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnOrderings(column));
}

class $$LocalTacticsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalTacticsTable> {
  $$LocalTacticsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get courtType =>
      $composableBuilder(column: $table.courtType, builder: (column) => column);

  GeneratedColumn<String> get keyframesJson => $composableBuilder(
      column: $table.keyframesJson, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get aiProvider => $composableBuilder(
      column: $table.aiProvider, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);
}

class $$LocalTacticsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalTacticsTable,
    LocalTactic,
    $$LocalTacticsTableFilterComposer,
    $$LocalTacticsTableOrderingComposer,
    $$LocalTacticsTableAnnotationComposer,
    $$LocalTacticsTableCreateCompanionBuilder,
    $$LocalTacticsTableUpdateCompanionBuilder,
    (
      LocalTactic,
      BaseReferences<_$AppDatabase, $LocalTacticsTable, LocalTactic>
    ),
    LocalTactic,
    PrefetchHooks Function()> {
  $$LocalTacticsTableTableManager(_$AppDatabase db, $LocalTacticsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTacticsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTacticsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTacticsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> teamId = const Value.absent(),
            Value<String> authorId = const Value.absent(),
            Value<String> authorRole = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> courtType = const Value.absent(),
            Value<String> keyframesJson = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String> aiProvider = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalTacticsCompanion(
            id: id,
            teamId: teamId,
            authorId: authorId,
            authorRole: authorRole,
            title: title,
            courtType: courtType,
            keyframesJson: keyframesJson,
            description: description,
            aiProvider: aiProvider,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String teamId,
            required String authorId,
            required String authorRole,
            required String title,
            required String courtType,
            Value<String> keyframesJson = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String> aiProvider = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            required DateTime updatedAt,
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalTacticsCompanion.insert(
            id: id,
            teamId: teamId,
            authorId: authorId,
            authorRole: authorRole,
            title: title,
            courtType: courtType,
            keyframesJson: keyframesJson,
            description: description,
            aiProvider: aiProvider,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalTacticsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LocalTacticsTable,
    LocalTactic,
    $$LocalTacticsTableFilterComposer,
    $$LocalTacticsTableOrderingComposer,
    $$LocalTacticsTableAnnotationComposer,
    $$LocalTacticsTableCreateCompanionBuilder,
    $$LocalTacticsTableUpdateCompanionBuilder,
    (
      LocalTactic,
      BaseReferences<_$AppDatabase, $LocalTacticsTable, LocalTactic>
    ),
    LocalTactic,
    PrefetchHooks Function()>;
typedef $$LocalPracticeMenusTableCreateCompanionBuilder
    = LocalPracticeMenusCompanion Function({
  required String id,
  required String teamId,
  required String authorId,
  required String authorRole,
  required String title,
  required String category,
  Value<int> requiredPlayers,
  Value<String> memo,
  Value<int?> durationMin,
  Value<int?> courtCount,
  Value<String?> linkedTacticId,
  Value<bool> isDeleted,
  required DateTime updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});
typedef $$LocalPracticeMenusTableUpdateCompanionBuilder
    = LocalPracticeMenusCompanion Function({
  Value<String> id,
  Value<String> teamId,
  Value<String> authorId,
  Value<String> authorRole,
  Value<String> title,
  Value<String> category,
  Value<int> requiredPlayers,
  Value<String> memo,
  Value<int?> durationMin,
  Value<int?> courtCount,
  Value<String?> linkedTacticId,
  Value<bool> isDeleted,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});

class $$LocalPracticeMenusTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPracticeMenusTable> {
  $$LocalPracticeMenusTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get requiredPlayers => $composableBuilder(
      column: $table.requiredPlayers,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMin => $composableBuilder(
      column: $table.durationMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get courtCount => $composableBuilder(
      column: $table.courtCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get linkedTacticId => $composableBuilder(
      column: $table.linkedTacticId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnFilters(column));
}

class $$LocalPracticeMenusTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPracticeMenusTable> {
  $$LocalPracticeMenusTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get requiredPlayers => $composableBuilder(
      column: $table.requiredPlayers,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMin => $composableBuilder(
      column: $table.durationMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get courtCount => $composableBuilder(
      column: $table.courtCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get linkedTacticId => $composableBuilder(
      column: $table.linkedTacticId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnOrderings(column));
}

class $$LocalPracticeMenusTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPracticeMenusTable> {
  $$LocalPracticeMenusTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get requiredPlayers => $composableBuilder(
      column: $table.requiredPlayers, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumn<int> get durationMin => $composableBuilder(
      column: $table.durationMin, builder: (column) => column);

  GeneratedColumn<int> get courtCount => $composableBuilder(
      column: $table.courtCount, builder: (column) => column);

  GeneratedColumn<String> get linkedTacticId => $composableBuilder(
      column: $table.linkedTacticId, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);
}

class $$LocalPracticeMenusTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalPracticeMenusTable,
    LocalPracticeMenusData,
    $$LocalPracticeMenusTableFilterComposer,
    $$LocalPracticeMenusTableOrderingComposer,
    $$LocalPracticeMenusTableAnnotationComposer,
    $$LocalPracticeMenusTableCreateCompanionBuilder,
    $$LocalPracticeMenusTableUpdateCompanionBuilder,
    (
      LocalPracticeMenusData,
      BaseReferences<_$AppDatabase, $LocalPracticeMenusTable,
          LocalPracticeMenusData>
    ),
    LocalPracticeMenusData,
    PrefetchHooks Function()> {
  $$LocalPracticeMenusTableTableManager(
      _$AppDatabase db, $LocalPracticeMenusTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPracticeMenusTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPracticeMenusTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPracticeMenusTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> teamId = const Value.absent(),
            Value<String> authorId = const Value.absent(),
            Value<String> authorRole = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<int> requiredPlayers = const Value.absent(),
            Value<String> memo = const Value.absent(),
            Value<int?> durationMin = const Value.absent(),
            Value<int?> courtCount = const Value.absent(),
            Value<String?> linkedTacticId = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalPracticeMenusCompanion(
            id: id,
            teamId: teamId,
            authorId: authorId,
            authorRole: authorRole,
            title: title,
            category: category,
            requiredPlayers: requiredPlayers,
            memo: memo,
            durationMin: durationMin,
            courtCount: courtCount,
            linkedTacticId: linkedTacticId,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String teamId,
            required String authorId,
            required String authorRole,
            required String title,
            required String category,
            Value<int> requiredPlayers = const Value.absent(),
            Value<String> memo = const Value.absent(),
            Value<int?> durationMin = const Value.absent(),
            Value<int?> courtCount = const Value.absent(),
            Value<String?> linkedTacticId = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            required DateTime updatedAt,
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalPracticeMenusCompanion.insert(
            id: id,
            teamId: teamId,
            authorId: authorId,
            authorRole: authorRole,
            title: title,
            category: category,
            requiredPlayers: requiredPlayers,
            memo: memo,
            durationMin: durationMin,
            courtCount: courtCount,
            linkedTacticId: linkedTacticId,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalPracticeMenusTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LocalPracticeMenusTable,
    LocalPracticeMenusData,
    $$LocalPracticeMenusTableFilterComposer,
    $$LocalPracticeMenusTableOrderingComposer,
    $$LocalPracticeMenusTableAnnotationComposer,
    $$LocalPracticeMenusTableCreateCompanionBuilder,
    $$LocalPracticeMenusTableUpdateCompanionBuilder,
    (
      LocalPracticeMenusData,
      BaseReferences<_$AppDatabase, $LocalPracticeMenusTable,
          LocalPracticeMenusData>
    ),
    LocalPracticeMenusData,
    PrefetchHooks Function()>;
typedef $$LocalPracticeSchedulesTableCreateCompanionBuilder
    = LocalPracticeSchedulesCompanion Function({
  required String id,
  required String teamId,
  required String authorId,
  required String authorRole,
  required DateTime targetDate,
  required String title,
  Value<String> itemsJson,
  Value<bool> isDeleted,
  required DateTime updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});
typedef $$LocalPracticeSchedulesTableUpdateCompanionBuilder
    = LocalPracticeSchedulesCompanion Function({
  Value<String> id,
  Value<String> teamId,
  Value<String> authorId,
  Value<String> authorRole,
  Value<DateTime> targetDate,
  Value<String> title,
  Value<String> itemsJson,
  Value<bool> isDeleted,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});

class $$LocalPracticeSchedulesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPracticeSchedulesTable> {
  $$LocalPracticeSchedulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get targetDate => $composableBuilder(
      column: $table.targetDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemsJson => $composableBuilder(
      column: $table.itemsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnFilters(column));
}

class $$LocalPracticeSchedulesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPracticeSchedulesTable> {
  $$LocalPracticeSchedulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get targetDate => $composableBuilder(
      column: $table.targetDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemsJson => $composableBuilder(
      column: $table.itemsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnOrderings(column));
}

class $$LocalPracticeSchedulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPracticeSchedulesTable> {
  $$LocalPracticeSchedulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get authorRole => $composableBuilder(
      column: $table.authorRole, builder: (column) => column);

  GeneratedColumn<DateTime> get targetDate => $composableBuilder(
      column: $table.targetDate, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get itemsJson =>
      $composableBuilder(column: $table.itemsJson, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);
}

class $$LocalPracticeSchedulesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalPracticeSchedulesTable,
    LocalPracticeSchedule,
    $$LocalPracticeSchedulesTableFilterComposer,
    $$LocalPracticeSchedulesTableOrderingComposer,
    $$LocalPracticeSchedulesTableAnnotationComposer,
    $$LocalPracticeSchedulesTableCreateCompanionBuilder,
    $$LocalPracticeSchedulesTableUpdateCompanionBuilder,
    (
      LocalPracticeSchedule,
      BaseReferences<_$AppDatabase, $LocalPracticeSchedulesTable,
          LocalPracticeSchedule>
    ),
    LocalPracticeSchedule,
    PrefetchHooks Function()> {
  $$LocalPracticeSchedulesTableTableManager(
      _$AppDatabase db, $LocalPracticeSchedulesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPracticeSchedulesTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPracticeSchedulesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPracticeSchedulesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> teamId = const Value.absent(),
            Value<String> authorId = const Value.absent(),
            Value<String> authorRole = const Value.absent(),
            Value<DateTime> targetDate = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> itemsJson = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalPracticeSchedulesCompanion(
            id: id,
            teamId: teamId,
            authorId: authorId,
            authorRole: authorRole,
            targetDate: targetDate,
            title: title,
            itemsJson: itemsJson,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String teamId,
            required String authorId,
            required String authorRole,
            required DateTime targetDate,
            required String title,
            Value<String> itemsJson = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            required DateTime updatedAt,
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalPracticeSchedulesCompanion.insert(
            id: id,
            teamId: teamId,
            authorId: authorId,
            authorRole: authorRole,
            targetDate: targetDate,
            title: title,
            itemsJson: itemsJson,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalPracticeSchedulesTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $LocalPracticeSchedulesTable,
        LocalPracticeSchedule,
        $$LocalPracticeSchedulesTableFilterComposer,
        $$LocalPracticeSchedulesTableOrderingComposer,
        $$LocalPracticeSchedulesTableAnnotationComposer,
        $$LocalPracticeSchedulesTableCreateCompanionBuilder,
        $$LocalPracticeSchedulesTableUpdateCompanionBuilder,
        (
          LocalPracticeSchedule,
          BaseReferences<_$AppDatabase, $LocalPracticeSchedulesTable,
              LocalPracticeSchedule>
        ),
        LocalPracticeSchedule,
        PrefetchHooks Function()>;
typedef $$LocalVideosTableCreateCompanionBuilder = LocalVideosCompanion
    Function({
  required String id,
  required String teamId,
  required String uploaderId,
  required String title,
  Value<String?> localFilePath,
  Value<String?> storagePath,
  Value<int> fileSizeBytes,
  Value<int> durationSec,
  Value<bool> isSharedCloud,
  Value<bool> isDeleted,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$LocalVideosTableUpdateCompanionBuilder = LocalVideosCompanion
    Function({
  Value<String> id,
  Value<String> teamId,
  Value<String> uploaderId,
  Value<String> title,
  Value<String?> localFilePath,
  Value<String?> storagePath,
  Value<int> fileSizeBytes,
  Value<int> durationSec,
  Value<bool> isSharedCloud,
  Value<bool> isDeleted,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$LocalVideosTableFilterComposer
    extends Composer<_$AppDatabase, $LocalVideosTable> {
  $$LocalVideosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uploaderId => $composableBuilder(
      column: $table.uploaderId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localFilePath => $composableBuilder(
      column: $table.localFilePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storagePath => $composableBuilder(
      column: $table.storagePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationSec => $composableBuilder(
      column: $table.durationSec, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSharedCloud => $composableBuilder(
      column: $table.isSharedCloud, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalVideosTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalVideosTable> {
  $$LocalVideosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uploaderId => $composableBuilder(
      column: $table.uploaderId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localFilePath => $composableBuilder(
      column: $table.localFilePath,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storagePath => $composableBuilder(
      column: $table.storagePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationSec => $composableBuilder(
      column: $table.durationSec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSharedCloud => $composableBuilder(
      column: $table.isSharedCloud,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalVideosTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalVideosTable> {
  $$LocalVideosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumn<String> get uploaderId => $composableBuilder(
      column: $table.uploaderId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get localFilePath => $composableBuilder(
      column: $table.localFilePath, builder: (column) => column);

  GeneratedColumn<String> get storagePath => $composableBuilder(
      column: $table.storagePath, builder: (column) => column);

  GeneratedColumn<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes, builder: (column) => column);

  GeneratedColumn<int> get durationSec => $composableBuilder(
      column: $table.durationSec, builder: (column) => column);

  GeneratedColumn<bool> get isSharedCloud => $composableBuilder(
      column: $table.isSharedCloud, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalVideosTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalVideosTable,
    LocalVideo,
    $$LocalVideosTableFilterComposer,
    $$LocalVideosTableOrderingComposer,
    $$LocalVideosTableAnnotationComposer,
    $$LocalVideosTableCreateCompanionBuilder,
    $$LocalVideosTableUpdateCompanionBuilder,
    (LocalVideo, BaseReferences<_$AppDatabase, $LocalVideosTable, LocalVideo>),
    LocalVideo,
    PrefetchHooks Function()> {
  $$LocalVideosTableTableManager(_$AppDatabase db, $LocalVideosTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalVideosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalVideosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalVideosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> teamId = const Value.absent(),
            Value<String> uploaderId = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> localFilePath = const Value.absent(),
            Value<String?> storagePath = const Value.absent(),
            Value<int> fileSizeBytes = const Value.absent(),
            Value<int> durationSec = const Value.absent(),
            Value<bool> isSharedCloud = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalVideosCompanion(
            id: id,
            teamId: teamId,
            uploaderId: uploaderId,
            title: title,
            localFilePath: localFilePath,
            storagePath: storagePath,
            fileSizeBytes: fileSizeBytes,
            durationSec: durationSec,
            isSharedCloud: isSharedCloud,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String teamId,
            required String uploaderId,
            required String title,
            Value<String?> localFilePath = const Value.absent(),
            Value<String?> storagePath = const Value.absent(),
            Value<int> fileSizeBytes = const Value.absent(),
            Value<int> durationSec = const Value.absent(),
            Value<bool> isSharedCloud = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalVideosCompanion.insert(
            id: id,
            teamId: teamId,
            uploaderId: uploaderId,
            title: title,
            localFilePath: localFilePath,
            storagePath: storagePath,
            fileSizeBytes: fileSizeBytes,
            durationSec: durationSec,
            isSharedCloud: isSharedCloud,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalVideosTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LocalVideosTable,
    LocalVideo,
    $$LocalVideosTableFilterComposer,
    $$LocalVideosTableOrderingComposer,
    $$LocalVideosTableAnnotationComposer,
    $$LocalVideosTableCreateCompanionBuilder,
    $$LocalVideosTableUpdateCompanionBuilder,
    (LocalVideo, BaseReferences<_$AppDatabase, $LocalVideosTable, LocalVideo>),
    LocalVideo,
    PrefetchHooks Function()>;
typedef $$LocalGamesTableCreateCompanionBuilder = LocalGamesCompanion Function({
  required String id,
  required String teamId,
  required String ruleType,
  required String ruleConfigJson,
  required String opponentName,
  Value<int> homeScore,
  Value<int> awayScore,
  Value<String> gameLogJson,
  required DateTime playedAt,
  Value<bool> isDeleted,
  required DateTime updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});
typedef $$LocalGamesTableUpdateCompanionBuilder = LocalGamesCompanion Function({
  Value<String> id,
  Value<String> teamId,
  Value<String> ruleType,
  Value<String> ruleConfigJson,
  Value<String> opponentName,
  Value<int> homeScore,
  Value<int> awayScore,
  Value<String> gameLogJson,
  Value<DateTime> playedAt,
  Value<bool> isDeleted,
  Value<DateTime> updatedAt,
  Value<bool> isDirty,
  Value<int> rowid,
});

class $$LocalGamesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalGamesTable> {
  $$LocalGamesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ruleType => $composableBuilder(
      column: $table.ruleType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ruleConfigJson => $composableBuilder(
      column: $table.ruleConfigJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get opponentName => $composableBuilder(
      column: $table.opponentName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get homeScore => $composableBuilder(
      column: $table.homeScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get awayScore => $composableBuilder(
      column: $table.awayScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gameLogJson => $composableBuilder(
      column: $table.gameLogJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get playedAt => $composableBuilder(
      column: $table.playedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnFilters(column));
}

class $$LocalGamesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalGamesTable> {
  $$LocalGamesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get teamId => $composableBuilder(
      column: $table.teamId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ruleType => $composableBuilder(
      column: $table.ruleType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ruleConfigJson => $composableBuilder(
      column: $table.ruleConfigJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get opponentName => $composableBuilder(
      column: $table.opponentName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get homeScore => $composableBuilder(
      column: $table.homeScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get awayScore => $composableBuilder(
      column: $table.awayScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gameLogJson => $composableBuilder(
      column: $table.gameLogJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get playedAt => $composableBuilder(
      column: $table.playedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDirty => $composableBuilder(
      column: $table.isDirty, builder: (column) => ColumnOrderings(column));
}

class $$LocalGamesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalGamesTable> {
  $$LocalGamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumn<String> get ruleType =>
      $composableBuilder(column: $table.ruleType, builder: (column) => column);

  GeneratedColumn<String> get ruleConfigJson => $composableBuilder(
      column: $table.ruleConfigJson, builder: (column) => column);

  GeneratedColumn<String> get opponentName => $composableBuilder(
      column: $table.opponentName, builder: (column) => column);

  GeneratedColumn<int> get homeScore =>
      $composableBuilder(column: $table.homeScore, builder: (column) => column);

  GeneratedColumn<int> get awayScore =>
      $composableBuilder(column: $table.awayScore, builder: (column) => column);

  GeneratedColumn<String> get gameLogJson => $composableBuilder(
      column: $table.gameLogJson, builder: (column) => column);

  GeneratedColumn<DateTime> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDirty =>
      $composableBuilder(column: $table.isDirty, builder: (column) => column);
}

class $$LocalGamesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalGamesTable,
    LocalGame,
    $$LocalGamesTableFilterComposer,
    $$LocalGamesTableOrderingComposer,
    $$LocalGamesTableAnnotationComposer,
    $$LocalGamesTableCreateCompanionBuilder,
    $$LocalGamesTableUpdateCompanionBuilder,
    (LocalGame, BaseReferences<_$AppDatabase, $LocalGamesTable, LocalGame>),
    LocalGame,
    PrefetchHooks Function()> {
  $$LocalGamesTableTableManager(_$AppDatabase db, $LocalGamesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalGamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalGamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalGamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> teamId = const Value.absent(),
            Value<String> ruleType = const Value.absent(),
            Value<String> ruleConfigJson = const Value.absent(),
            Value<String> opponentName = const Value.absent(),
            Value<int> homeScore = const Value.absent(),
            Value<int> awayScore = const Value.absent(),
            Value<String> gameLogJson = const Value.absent(),
            Value<DateTime> playedAt = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalGamesCompanion(
            id: id,
            teamId: teamId,
            ruleType: ruleType,
            ruleConfigJson: ruleConfigJson,
            opponentName: opponentName,
            homeScore: homeScore,
            awayScore: awayScore,
            gameLogJson: gameLogJson,
            playedAt: playedAt,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String teamId,
            required String ruleType,
            required String ruleConfigJson,
            required String opponentName,
            Value<int> homeScore = const Value.absent(),
            Value<int> awayScore = const Value.absent(),
            Value<String> gameLogJson = const Value.absent(),
            required DateTime playedAt,
            Value<bool> isDeleted = const Value.absent(),
            required DateTime updatedAt,
            Value<bool> isDirty = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalGamesCompanion.insert(
            id: id,
            teamId: teamId,
            ruleType: ruleType,
            ruleConfigJson: ruleConfigJson,
            opponentName: opponentName,
            homeScore: homeScore,
            awayScore: awayScore,
            gameLogJson: gameLogJson,
            playedAt: playedAt,
            isDeleted: isDeleted,
            updatedAt: updatedAt,
            isDirty: isDirty,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalGamesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LocalGamesTable,
    LocalGame,
    $$LocalGamesTableFilterComposer,
    $$LocalGamesTableOrderingComposer,
    $$LocalGamesTableAnnotationComposer,
    $$LocalGamesTableCreateCompanionBuilder,
    $$LocalGamesTableUpdateCompanionBuilder,
    (LocalGame, BaseReferences<_$AppDatabase, $LocalGamesTable, LocalGame>),
    LocalGame,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalTacticsTableTableManager get localTactics =>
      $$LocalTacticsTableTableManager(_db, _db.localTactics);
  $$LocalPracticeMenusTableTableManager get localPracticeMenus =>
      $$LocalPracticeMenusTableTableManager(_db, _db.localPracticeMenus);
  $$LocalPracticeSchedulesTableTableManager get localPracticeSchedules =>
      $$LocalPracticeSchedulesTableTableManager(
          _db, _db.localPracticeSchedules);
  $$LocalVideosTableTableManager get localVideos =>
      $$LocalVideosTableTableManager(_db, _db.localVideos);
  $$LocalGamesTableTableManager get localGames =>
      $$LocalGamesTableTableManager(_db, _db.localGames);
}
