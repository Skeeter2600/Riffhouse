// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedTracksTable extends CachedTracks
    with TableInfo<$CachedTracksTable, CachedTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _jellyfinIdMeta =
      const VerificationMeta('jellyfinId');
  @override
  late final GeneratedColumn<String> jellyfinId = GeneratedColumn<String>(
      'jellyfin_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _localPathMeta =
      const VerificationMeta('localPath');
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
      'local_path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sizeBytesMeta =
      const VerificationMeta('sizeBytes');
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
      'size_bytes', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _cachedAtMeta =
      const VerificationMeta('cachedAt');
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
      'cached_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, jellyfinId, localPath, sizeBytes, cachedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_tracks';
  @override
  VerificationContext validateIntegrity(Insertable<CachedTrack> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jellyfin_id')) {
      context.handle(
          _jellyfinIdMeta,
          jellyfinId.isAcceptableOrUnknown(
              data['jellyfin_id']!, _jellyfinIdMeta));
    } else if (isInserting) {
      context.missing(_jellyfinIdMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(_localPathMeta,
          localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta));
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(_sizeBytesMeta,
          sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta));
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(_cachedAtMeta,
          cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta));
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTrack(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      jellyfinId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}jellyfin_id'])!,
      localPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}local_path'])!,
      sizeBytes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}size_bytes'])!,
      cachedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}cached_at'])!,
    );
  }

  @override
  $CachedTracksTable createAlias(String alias) {
    return $CachedTracksTable(attachedDatabase, alias);
  }
}

class CachedTrack extends DataClass implements Insertable<CachedTrack> {
  final int id;
  final String jellyfinId;
  final String localPath;
  final int sizeBytes;
  final DateTime cachedAt;
  const CachedTrack(
      {required this.id,
      required this.jellyfinId,
      required this.localPath,
      required this.sizeBytes,
      required this.cachedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jellyfin_id'] = Variable<String>(jellyfinId);
    map['local_path'] = Variable<String>(localPath);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedTracksCompanion toCompanion(bool nullToAbsent) {
    return CachedTracksCompanion(
      id: Value(id),
      jellyfinId: Value(jellyfinId),
      localPath: Value(localPath),
      sizeBytes: Value(sizeBytes),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedTrack.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTrack(
      id: serializer.fromJson<int>(json['id']),
      jellyfinId: serializer.fromJson<String>(json['jellyfinId']),
      localPath: serializer.fromJson<String>(json['localPath']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jellyfinId': serializer.toJson<String>(jellyfinId),
      'localPath': serializer.toJson<String>(localPath),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedTrack copyWith(
          {int? id,
          String? jellyfinId,
          String? localPath,
          int? sizeBytes,
          DateTime? cachedAt}) =>
      CachedTrack(
        id: id ?? this.id,
        jellyfinId: jellyfinId ?? this.jellyfinId,
        localPath: localPath ?? this.localPath,
        sizeBytes: sizeBytes ?? this.sizeBytes,
        cachedAt: cachedAt ?? this.cachedAt,
      );
  CachedTrack copyWithCompanion(CachedTracksCompanion data) {
    return CachedTrack(
      id: data.id.present ? data.id.value : this.id,
      jellyfinId:
          data.jellyfinId.present ? data.jellyfinId.value : this.jellyfinId,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTrack(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('localPath: $localPath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, jellyfinId, localPath, sizeBytes, cachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTrack &&
          other.id == this.id &&
          other.jellyfinId == this.jellyfinId &&
          other.localPath == this.localPath &&
          other.sizeBytes == this.sizeBytes &&
          other.cachedAt == this.cachedAt);
}

class CachedTracksCompanion extends UpdateCompanion<CachedTrack> {
  final Value<int> id;
  final Value<String> jellyfinId;
  final Value<String> localPath;
  final Value<int> sizeBytes;
  final Value<DateTime> cachedAt;
  const CachedTracksCompanion({
    this.id = const Value.absent(),
    this.jellyfinId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.cachedAt = const Value.absent(),
  });
  CachedTracksCompanion.insert({
    this.id = const Value.absent(),
    required String jellyfinId,
    required String localPath,
    required int sizeBytes,
    required DateTime cachedAt,
  })  : jellyfinId = Value(jellyfinId),
        localPath = Value(localPath),
        sizeBytes = Value(sizeBytes),
        cachedAt = Value(cachedAt);
  static Insertable<CachedTrack> custom({
    Expression<int>? id,
    Expression<String>? jellyfinId,
    Expression<String>? localPath,
    Expression<int>? sizeBytes,
    Expression<DateTime>? cachedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jellyfinId != null) 'jellyfin_id': jellyfinId,
      if (localPath != null) 'local_path': localPath,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (cachedAt != null) 'cached_at': cachedAt,
    });
  }

  CachedTracksCompanion copyWith(
      {Value<int>? id,
      Value<String>? jellyfinId,
      Value<String>? localPath,
      Value<int>? sizeBytes,
      Value<DateTime>? cachedAt}) {
    return CachedTracksCompanion(
      id: id ?? this.id,
      jellyfinId: jellyfinId ?? this.jellyfinId,
      localPath: localPath ?? this.localPath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      cachedAt: cachedAt ?? this.cachedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jellyfinId.present) {
      map['jellyfin_id'] = Variable<String>(jellyfinId.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTracksCompanion(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('localPath: $localPath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }
}

class $PlaybackRecordsTable extends PlaybackRecords
    with TableInfo<$PlaybackRecordsTable, PlaybackRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _jellyfinIdMeta =
      const VerificationMeta('jellyfinId');
  @override
  late final GeneratedColumn<String> jellyfinId = GeneratedColumn<String>(
      'jellyfin_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _playCountMeta =
      const VerificationMeta('playCount');
  @override
  late final GeneratedColumn<int> playCount = GeneratedColumn<int>(
      'play_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _skipCountMeta =
      const VerificationMeta('skipCount');
  @override
  late final GeneratedColumn<int> skipCount = GeneratedColumn<int>(
      'skip_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastPlayedAtMeta =
      const VerificationMeta('lastPlayedAt');
  @override
  late final GeneratedColumn<DateTime> lastPlayedAt = GeneratedColumn<DateTime>(
      'last_played_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, jellyfinId, playCount, skipCount, lastPlayedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_records';
  @override
  VerificationContext validateIntegrity(Insertable<PlaybackRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jellyfin_id')) {
      context.handle(
          _jellyfinIdMeta,
          jellyfinId.isAcceptableOrUnknown(
              data['jellyfin_id']!, _jellyfinIdMeta));
    } else if (isInserting) {
      context.missing(_jellyfinIdMeta);
    }
    if (data.containsKey('play_count')) {
      context.handle(_playCountMeta,
          playCount.isAcceptableOrUnknown(data['play_count']!, _playCountMeta));
    }
    if (data.containsKey('skip_count')) {
      context.handle(_skipCountMeta,
          skipCount.isAcceptableOrUnknown(data['skip_count']!, _skipCountMeta));
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
          _lastPlayedAtMeta,
          lastPlayedAt.isAcceptableOrUnknown(
              data['last_played_at']!, _lastPlayedAtMeta));
    } else if (isInserting) {
      context.missing(_lastPlayedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaybackRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackRecord(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      jellyfinId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}jellyfin_id'])!,
      playCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}play_count'])!,
      skipCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}skip_count'])!,
      lastPlayedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_played_at'])!,
    );
  }

  @override
  $PlaybackRecordsTable createAlias(String alias) {
    return $PlaybackRecordsTable(attachedDatabase, alias);
  }
}

class PlaybackRecord extends DataClass implements Insertable<PlaybackRecord> {
  final int id;
  final String jellyfinId;
  final int playCount;
  final int skipCount;
  final DateTime lastPlayedAt;
  const PlaybackRecord(
      {required this.id,
      required this.jellyfinId,
      required this.playCount,
      required this.skipCount,
      required this.lastPlayedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jellyfin_id'] = Variable<String>(jellyfinId);
    map['play_count'] = Variable<int>(playCount);
    map['skip_count'] = Variable<int>(skipCount);
    map['last_played_at'] = Variable<DateTime>(lastPlayedAt);
    return map;
  }

  PlaybackRecordsCompanion toCompanion(bool nullToAbsent) {
    return PlaybackRecordsCompanion(
      id: Value(id),
      jellyfinId: Value(jellyfinId),
      playCount: Value(playCount),
      skipCount: Value(skipCount),
      lastPlayedAt: Value(lastPlayedAt),
    );
  }

  factory PlaybackRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackRecord(
      id: serializer.fromJson<int>(json['id']),
      jellyfinId: serializer.fromJson<String>(json['jellyfinId']),
      playCount: serializer.fromJson<int>(json['playCount']),
      skipCount: serializer.fromJson<int>(json['skipCount']),
      lastPlayedAt: serializer.fromJson<DateTime>(json['lastPlayedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jellyfinId': serializer.toJson<String>(jellyfinId),
      'playCount': serializer.toJson<int>(playCount),
      'skipCount': serializer.toJson<int>(skipCount),
      'lastPlayedAt': serializer.toJson<DateTime>(lastPlayedAt),
    };
  }

  PlaybackRecord copyWith(
          {int? id,
          String? jellyfinId,
          int? playCount,
          int? skipCount,
          DateTime? lastPlayedAt}) =>
      PlaybackRecord(
        id: id ?? this.id,
        jellyfinId: jellyfinId ?? this.jellyfinId,
        playCount: playCount ?? this.playCount,
        skipCount: skipCount ?? this.skipCount,
        lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      );
  PlaybackRecord copyWithCompanion(PlaybackRecordsCompanion data) {
    return PlaybackRecord(
      id: data.id.present ? data.id.value : this.id,
      jellyfinId:
          data.jellyfinId.present ? data.jellyfinId.value : this.jellyfinId,
      playCount: data.playCount.present ? data.playCount.value : this.playCount,
      skipCount: data.skipCount.present ? data.skipCount.value : this.skipCount,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackRecord(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('playCount: $playCount, ')
          ..write('skipCount: $skipCount, ')
          ..write('lastPlayedAt: $lastPlayedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, jellyfinId, playCount, skipCount, lastPlayedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackRecord &&
          other.id == this.id &&
          other.jellyfinId == this.jellyfinId &&
          other.playCount == this.playCount &&
          other.skipCount == this.skipCount &&
          other.lastPlayedAt == this.lastPlayedAt);
}

class PlaybackRecordsCompanion extends UpdateCompanion<PlaybackRecord> {
  final Value<int> id;
  final Value<String> jellyfinId;
  final Value<int> playCount;
  final Value<int> skipCount;
  final Value<DateTime> lastPlayedAt;
  const PlaybackRecordsCompanion({
    this.id = const Value.absent(),
    this.jellyfinId = const Value.absent(),
    this.playCount = const Value.absent(),
    this.skipCount = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
  });
  PlaybackRecordsCompanion.insert({
    this.id = const Value.absent(),
    required String jellyfinId,
    this.playCount = const Value.absent(),
    this.skipCount = const Value.absent(),
    required DateTime lastPlayedAt,
  })  : jellyfinId = Value(jellyfinId),
        lastPlayedAt = Value(lastPlayedAt);
  static Insertable<PlaybackRecord> custom({
    Expression<int>? id,
    Expression<String>? jellyfinId,
    Expression<int>? playCount,
    Expression<int>? skipCount,
    Expression<DateTime>? lastPlayedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jellyfinId != null) 'jellyfin_id': jellyfinId,
      if (playCount != null) 'play_count': playCount,
      if (skipCount != null) 'skip_count': skipCount,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
    });
  }

  PlaybackRecordsCompanion copyWith(
      {Value<int>? id,
      Value<String>? jellyfinId,
      Value<int>? playCount,
      Value<int>? skipCount,
      Value<DateTime>? lastPlayedAt}) {
    return PlaybackRecordsCompanion(
      id: id ?? this.id,
      jellyfinId: jellyfinId ?? this.jellyfinId,
      playCount: playCount ?? this.playCount,
      skipCount: skipCount ?? this.skipCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jellyfinId.present) {
      map['jellyfin_id'] = Variable<String>(jellyfinId.value);
    }
    if (playCount.present) {
      map['play_count'] = Variable<int>(playCount.value);
    }
    if (skipCount.present) {
      map['skip_count'] = Variable<int>(skipCount.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackRecordsCompanion(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('playCount: $playCount, ')
          ..write('skipCount: $skipCount, ')
          ..write('lastPlayedAt: $lastPlayedAt')
          ..write(')'))
        .toString();
  }
}

class $LocalPlaylistsTable extends LocalPlaylists
    with TableInfo<$LocalPlaylistsTable, LocalPlaylist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _jellyfinIdMeta =
      const VerificationMeta('jellyfinId');
  @override
  late final GeneratedColumn<String> jellyfinId = GeneratedColumn<String>(
      'jellyfin_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _trackIdsJsonMeta =
      const VerificationMeta('trackIdsJson');
  @override
  late final GeneratedColumn<String> trackIdsJson = GeneratedColumn<String>(
      'track_ids_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lastSyncedAtMeta =
      const VerificationMeta('lastSyncedAt');
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
      'last_synced_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, jellyfinId, name, trackIdsJson, lastSyncedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_playlists';
  @override
  VerificationContext validateIntegrity(Insertable<LocalPlaylist> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jellyfin_id')) {
      context.handle(
          _jellyfinIdMeta,
          jellyfinId.isAcceptableOrUnknown(
              data['jellyfin_id']!, _jellyfinIdMeta));
    } else if (isInserting) {
      context.missing(_jellyfinIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('track_ids_json')) {
      context.handle(
          _trackIdsJsonMeta,
          trackIdsJson.isAcceptableOrUnknown(
              data['track_ids_json']!, _trackIdsJsonMeta));
    } else if (isInserting) {
      context.missing(_trackIdsJsonMeta);
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
          _lastSyncedAtMeta,
          lastSyncedAt.isAcceptableOrUnknown(
              data['last_synced_at']!, _lastSyncedAtMeta));
    } else if (isInserting) {
      context.missing(_lastSyncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPlaylist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPlaylist(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      jellyfinId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}jellyfin_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      trackIdsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}track_ids_json'])!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_synced_at'])!,
    );
  }

  @override
  $LocalPlaylistsTable createAlias(String alias) {
    return $LocalPlaylistsTable(attachedDatabase, alias);
  }
}

class LocalPlaylist extends DataClass implements Insertable<LocalPlaylist> {
  final int id;
  final String jellyfinId;
  final String name;
  final String trackIdsJson;
  final DateTime lastSyncedAt;
  const LocalPlaylist(
      {required this.id,
      required this.jellyfinId,
      required this.name,
      required this.trackIdsJson,
      required this.lastSyncedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jellyfin_id'] = Variable<String>(jellyfinId);
    map['name'] = Variable<String>(name);
    map['track_ids_json'] = Variable<String>(trackIdsJson);
    map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    return map;
  }

  LocalPlaylistsCompanion toCompanion(bool nullToAbsent) {
    return LocalPlaylistsCompanion(
      id: Value(id),
      jellyfinId: Value(jellyfinId),
      name: Value(name),
      trackIdsJson: Value(trackIdsJson),
      lastSyncedAt: Value(lastSyncedAt),
    );
  }

  factory LocalPlaylist.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPlaylist(
      id: serializer.fromJson<int>(json['id']),
      jellyfinId: serializer.fromJson<String>(json['jellyfinId']),
      name: serializer.fromJson<String>(json['name']),
      trackIdsJson: serializer.fromJson<String>(json['trackIdsJson']),
      lastSyncedAt: serializer.fromJson<DateTime>(json['lastSyncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jellyfinId': serializer.toJson<String>(jellyfinId),
      'name': serializer.toJson<String>(name),
      'trackIdsJson': serializer.toJson<String>(trackIdsJson),
      'lastSyncedAt': serializer.toJson<DateTime>(lastSyncedAt),
    };
  }

  LocalPlaylist copyWith(
          {int? id,
          String? jellyfinId,
          String? name,
          String? trackIdsJson,
          DateTime? lastSyncedAt}) =>
      LocalPlaylist(
        id: id ?? this.id,
        jellyfinId: jellyfinId ?? this.jellyfinId,
        name: name ?? this.name,
        trackIdsJson: trackIdsJson ?? this.trackIdsJson,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      );
  LocalPlaylist copyWithCompanion(LocalPlaylistsCompanion data) {
    return LocalPlaylist(
      id: data.id.present ? data.id.value : this.id,
      jellyfinId:
          data.jellyfinId.present ? data.jellyfinId.value : this.jellyfinId,
      name: data.name.present ? data.name.value : this.name,
      trackIdsJson: data.trackIdsJson.present
          ? data.trackIdsJson.value
          : this.trackIdsJson,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlaylist(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('name: $name, ')
          ..write('trackIdsJson: $trackIdsJson, ')
          ..write('lastSyncedAt: $lastSyncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, jellyfinId, name, trackIdsJson, lastSyncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPlaylist &&
          other.id == this.id &&
          other.jellyfinId == this.jellyfinId &&
          other.name == this.name &&
          other.trackIdsJson == this.trackIdsJson &&
          other.lastSyncedAt == this.lastSyncedAt);
}

class LocalPlaylistsCompanion extends UpdateCompanion<LocalPlaylist> {
  final Value<int> id;
  final Value<String> jellyfinId;
  final Value<String> name;
  final Value<String> trackIdsJson;
  final Value<DateTime> lastSyncedAt;
  const LocalPlaylistsCompanion({
    this.id = const Value.absent(),
    this.jellyfinId = const Value.absent(),
    this.name = const Value.absent(),
    this.trackIdsJson = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
  });
  LocalPlaylistsCompanion.insert({
    this.id = const Value.absent(),
    required String jellyfinId,
    required String name,
    required String trackIdsJson,
    required DateTime lastSyncedAt,
  })  : jellyfinId = Value(jellyfinId),
        name = Value(name),
        trackIdsJson = Value(trackIdsJson),
        lastSyncedAt = Value(lastSyncedAt);
  static Insertable<LocalPlaylist> custom({
    Expression<int>? id,
    Expression<String>? jellyfinId,
    Expression<String>? name,
    Expression<String>? trackIdsJson,
    Expression<DateTime>? lastSyncedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jellyfinId != null) 'jellyfin_id': jellyfinId,
      if (name != null) 'name': name,
      if (trackIdsJson != null) 'track_ids_json': trackIdsJson,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
    });
  }

  LocalPlaylistsCompanion copyWith(
      {Value<int>? id,
      Value<String>? jellyfinId,
      Value<String>? name,
      Value<String>? trackIdsJson,
      Value<DateTime>? lastSyncedAt}) {
    return LocalPlaylistsCompanion(
      id: id ?? this.id,
      jellyfinId: jellyfinId ?? this.jellyfinId,
      name: name ?? this.name,
      trackIdsJson: trackIdsJson ?? this.trackIdsJson,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jellyfinId.present) {
      map['jellyfin_id'] = Variable<String>(jellyfinId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (trackIdsJson.present) {
      map['track_ids_json'] = Variable<String>(trackIdsJson.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('name: $name, ')
          ..write('trackIdsJson: $trackIdsJson, ')
          ..write('lastSyncedAt: $lastSyncedAt')
          ..write(')'))
        .toString();
  }
}

class $ServerConfigsTable extends ServerConfigs
    with TableInfo<$ServerConfigsTable, ServerConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServerConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _serverUrlMeta =
      const VerificationMeta('serverUrl');
  @override
  late final GeneratedColumn<String> serverUrl = GeneratedColumn<String>(
      'server_url', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _usernameMeta =
      const VerificationMeta('username');
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
      'username', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accessTokenMeta =
      const VerificationMeta('accessToken');
  @override
  late final GeneratedColumn<String> accessToken = GeneratedColumn<String>(
      'access_token', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _serverTypeMeta =
      const VerificationMeta('serverType');
  @override
  late final GeneratedColumn<String> serverType = GeneratedColumn<String>(
      'server_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('jellyfin'));
  @override
  List<GeneratedColumn> get $columns =>
      [id, serverUrl, userId, username, accessToken, serverType];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'server_configs';
  @override
  VerificationContext validateIntegrity(Insertable<ServerConfig> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('server_url')) {
      context.handle(_serverUrlMeta,
          serverUrl.isAcceptableOrUnknown(data['server_url']!, _serverUrlMeta));
    } else if (isInserting) {
      context.missing(_serverUrlMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('username')) {
      context.handle(_usernameMeta,
          username.isAcceptableOrUnknown(data['username']!, _usernameMeta));
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('access_token')) {
      context.handle(
          _accessTokenMeta,
          accessToken.isAcceptableOrUnknown(
              data['access_token']!, _accessTokenMeta));
    } else if (isInserting) {
      context.missing(_accessTokenMeta);
    }
    if (data.containsKey('server_type')) {
      context.handle(
          _serverTypeMeta,
          serverType.isAcceptableOrUnknown(
              data['server_type']!, _serverTypeMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServerConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServerConfig(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      serverUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}server_url'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      username: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}username'])!,
      accessToken: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}access_token'])!,
      serverType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}server_type'])!,
    );
  }

  @override
  $ServerConfigsTable createAlias(String alias) {
    return $ServerConfigsTable(attachedDatabase, alias);
  }
}

class ServerConfig extends DataClass implements Insertable<ServerConfig> {
  final int id;
  final String serverUrl;
  final String userId;
  final String username;
  final String accessToken;

  /// Which kind of server this is (`ServerType.id`). Sign-ins saved before
  /// other servers were supported are Jellyfin.
  final String serverType;
  const ServerConfig(
      {required this.id,
      required this.serverUrl,
      required this.userId,
      required this.username,
      required this.accessToken,
      required this.serverType});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['server_url'] = Variable<String>(serverUrl);
    map['user_id'] = Variable<String>(userId);
    map['username'] = Variable<String>(username);
    map['access_token'] = Variable<String>(accessToken);
    map['server_type'] = Variable<String>(serverType);
    return map;
  }

  ServerConfigsCompanion toCompanion(bool nullToAbsent) {
    return ServerConfigsCompanion(
      id: Value(id),
      serverUrl: Value(serverUrl),
      userId: Value(userId),
      username: Value(username),
      accessToken: Value(accessToken),
      serverType: Value(serverType),
    );
  }

  factory ServerConfig.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServerConfig(
      id: serializer.fromJson<int>(json['id']),
      serverUrl: serializer.fromJson<String>(json['serverUrl']),
      userId: serializer.fromJson<String>(json['userId']),
      username: serializer.fromJson<String>(json['username']),
      accessToken: serializer.fromJson<String>(json['accessToken']),
      serverType: serializer.fromJson<String>(json['serverType']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'serverUrl': serializer.toJson<String>(serverUrl),
      'userId': serializer.toJson<String>(userId),
      'username': serializer.toJson<String>(username),
      'accessToken': serializer.toJson<String>(accessToken),
      'serverType': serializer.toJson<String>(serverType),
    };
  }

  ServerConfig copyWith(
          {int? id,
          String? serverUrl,
          String? userId,
          String? username,
          String? accessToken,
          String? serverType}) =>
      ServerConfig(
        id: id ?? this.id,
        serverUrl: serverUrl ?? this.serverUrl,
        userId: userId ?? this.userId,
        username: username ?? this.username,
        accessToken: accessToken ?? this.accessToken,
        serverType: serverType ?? this.serverType,
      );
  ServerConfig copyWithCompanion(ServerConfigsCompanion data) {
    return ServerConfig(
      id: data.id.present ? data.id.value : this.id,
      serverUrl: data.serverUrl.present ? data.serverUrl.value : this.serverUrl,
      userId: data.userId.present ? data.userId.value : this.userId,
      username: data.username.present ? data.username.value : this.username,
      accessToken:
          data.accessToken.present ? data.accessToken.value : this.accessToken,
      serverType:
          data.serverType.present ? data.serverType.value : this.serverType,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServerConfig(')
          ..write('id: $id, ')
          ..write('serverUrl: $serverUrl, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('accessToken: $accessToken, ')
          ..write('serverType: $serverType')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, serverUrl, userId, username, accessToken, serverType);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServerConfig &&
          other.id == this.id &&
          other.serverUrl == this.serverUrl &&
          other.userId == this.userId &&
          other.username == this.username &&
          other.accessToken == this.accessToken &&
          other.serverType == this.serverType);
}

class ServerConfigsCompanion extends UpdateCompanion<ServerConfig> {
  final Value<int> id;
  final Value<String> serverUrl;
  final Value<String> userId;
  final Value<String> username;
  final Value<String> accessToken;
  final Value<String> serverType;
  const ServerConfigsCompanion({
    this.id = const Value.absent(),
    this.serverUrl = const Value.absent(),
    this.userId = const Value.absent(),
    this.username = const Value.absent(),
    this.accessToken = const Value.absent(),
    this.serverType = const Value.absent(),
  });
  ServerConfigsCompanion.insert({
    this.id = const Value.absent(),
    required String serverUrl,
    required String userId,
    required String username,
    required String accessToken,
    this.serverType = const Value.absent(),
  })  : serverUrl = Value(serverUrl),
        userId = Value(userId),
        username = Value(username),
        accessToken = Value(accessToken);
  static Insertable<ServerConfig> custom({
    Expression<int>? id,
    Expression<String>? serverUrl,
    Expression<String>? userId,
    Expression<String>? username,
    Expression<String>? accessToken,
    Expression<String>? serverType,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serverUrl != null) 'server_url': serverUrl,
      if (userId != null) 'user_id': userId,
      if (username != null) 'username': username,
      if (accessToken != null) 'access_token': accessToken,
      if (serverType != null) 'server_type': serverType,
    });
  }

  ServerConfigsCompanion copyWith(
      {Value<int>? id,
      Value<String>? serverUrl,
      Value<String>? userId,
      Value<String>? username,
      Value<String>? accessToken,
      Value<String>? serverType}) {
    return ServerConfigsCompanion(
      id: id ?? this.id,
      serverUrl: serverUrl ?? this.serverUrl,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      accessToken: accessToken ?? this.accessToken,
      serverType: serverType ?? this.serverType,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (serverUrl.present) {
      map['server_url'] = Variable<String>(serverUrl.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (accessToken.present) {
      map['access_token'] = Variable<String>(accessToken.value);
    }
    if (serverType.present) {
      map['server_type'] = Variable<String>(serverType.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServerConfigsCompanion(')
          ..write('id: $id, ')
          ..write('serverUrl: $serverUrl, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('accessToken: $accessToken, ')
          ..write('serverType: $serverType')
          ..write(')'))
        .toString();
  }
}

class $LocalTracksTable extends LocalTracks
    with TableInfo<$LocalTracksTable, LocalTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _jellyfinIdMeta =
      const VerificationMeta('jellyfinId');
  @override
  late final GeneratedColumn<String> jellyfinId = GeneratedColumn<String>(
      'jellyfin_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _artistsJsonMeta =
      const VerificationMeta('artistsJson');
  @override
  late final GeneratedColumn<String> artistsJson = GeneratedColumn<String>(
      'artists_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _albumArtistMeta =
      const VerificationMeta('albumArtist');
  @override
  late final GeneratedColumn<String> albumArtist = GeneratedColumn<String>(
      'album_artist', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _albumIdMeta =
      const VerificationMeta('albumId');
  @override
  late final GeneratedColumn<String> albumId = GeneratedColumn<String>(
      'album_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _albumNameMeta =
      const VerificationMeta('albumName');
  @override
  late final GeneratedColumn<String> albumName = GeneratedColumn<String>(
      'album_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _genresJsonMeta =
      const VerificationMeta('genresJson');
  @override
  late final GeneratedColumn<String> genresJson = GeneratedColumn<String>(
      'genres_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _durationMsMeta =
      const VerificationMeta('durationMs');
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
      'duration_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _serverIdMeta =
      const VerificationMeta('serverId');
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
      'server_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _imageTagMeta =
      const VerificationMeta('imageTag');
  @override
  late final GeneratedColumn<String> imageTag = GeneratedColumn<String>(
      'image_tag', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dateCreatedMeta =
      const VerificationMeta('dateCreated');
  @override
  late final GeneratedColumn<DateTime> dateCreated = GeneratedColumn<DateTime>(
      'date_created', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        jellyfinId,
        name,
        artistsJson,
        albumArtist,
        albumId,
        albumName,
        genresJson,
        durationMs,
        serverId,
        imageTag,
        dateCreated
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_tracks';
  @override
  VerificationContext validateIntegrity(Insertable<LocalTrack> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jellyfin_id')) {
      context.handle(
          _jellyfinIdMeta,
          jellyfinId.isAcceptableOrUnknown(
              data['jellyfin_id']!, _jellyfinIdMeta));
    } else if (isInserting) {
      context.missing(_jellyfinIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('artists_json')) {
      context.handle(
          _artistsJsonMeta,
          artistsJson.isAcceptableOrUnknown(
              data['artists_json']!, _artistsJsonMeta));
    } else if (isInserting) {
      context.missing(_artistsJsonMeta);
    }
    if (data.containsKey('album_artist')) {
      context.handle(
          _albumArtistMeta,
          albumArtist.isAcceptableOrUnknown(
              data['album_artist']!, _albumArtistMeta));
    } else if (isInserting) {
      context.missing(_albumArtistMeta);
    }
    if (data.containsKey('album_id')) {
      context.handle(_albumIdMeta,
          albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta));
    } else if (isInserting) {
      context.missing(_albumIdMeta);
    }
    if (data.containsKey('album_name')) {
      context.handle(_albumNameMeta,
          albumName.isAcceptableOrUnknown(data['album_name']!, _albumNameMeta));
    } else if (isInserting) {
      context.missing(_albumNameMeta);
    }
    if (data.containsKey('genres_json')) {
      context.handle(
          _genresJsonMeta,
          genresJson.isAcceptableOrUnknown(
              data['genres_json']!, _genresJsonMeta));
    } else if (isInserting) {
      context.missing(_genresJsonMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
          _durationMsMeta,
          durationMs.isAcceptableOrUnknown(
              data['duration_ms']!, _durationMsMeta));
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(_serverIdMeta,
          serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta));
    } else if (isInserting) {
      context.missing(_serverIdMeta);
    }
    if (data.containsKey('image_tag')) {
      context.handle(_imageTagMeta,
          imageTag.isAcceptableOrUnknown(data['image_tag']!, _imageTagMeta));
    }
    if (data.containsKey('date_created')) {
      context.handle(
          _dateCreatedMeta,
          dateCreated.isAcceptableOrUnknown(
              data['date_created']!, _dateCreatedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTrack(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      jellyfinId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}jellyfin_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      artistsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}artists_json'])!,
      albumArtist: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}album_artist'])!,
      albumId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}album_id'])!,
      albumName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}album_name'])!,
      genresJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}genres_json'])!,
      durationMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_ms'])!,
      serverId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}server_id'])!,
      imageTag: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}image_tag']),
      dateCreated: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}date_created']),
    );
  }

  @override
  $LocalTracksTable createAlias(String alias) {
    return $LocalTracksTable(attachedDatabase, alias);
  }
}

class LocalTrack extends DataClass implements Insertable<LocalTrack> {
  final int id;
  final String jellyfinId;
  final String name;
  final String artistsJson;
  final String albumArtist;
  final String albumId;
  final String albumName;
  final String genresJson;
  final int durationMs;
  final String serverId;
  final String? imageTag;
  final DateTime? dateCreated;
  const LocalTrack(
      {required this.id,
      required this.jellyfinId,
      required this.name,
      required this.artistsJson,
      required this.albumArtist,
      required this.albumId,
      required this.albumName,
      required this.genresJson,
      required this.durationMs,
      required this.serverId,
      this.imageTag,
      this.dateCreated});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jellyfin_id'] = Variable<String>(jellyfinId);
    map['name'] = Variable<String>(name);
    map['artists_json'] = Variable<String>(artistsJson);
    map['album_artist'] = Variable<String>(albumArtist);
    map['album_id'] = Variable<String>(albumId);
    map['album_name'] = Variable<String>(albumName);
    map['genres_json'] = Variable<String>(genresJson);
    map['duration_ms'] = Variable<int>(durationMs);
    map['server_id'] = Variable<String>(serverId);
    if (!nullToAbsent || imageTag != null) {
      map['image_tag'] = Variable<String>(imageTag);
    }
    if (!nullToAbsent || dateCreated != null) {
      map['date_created'] = Variable<DateTime>(dateCreated);
    }
    return map;
  }

  LocalTracksCompanion toCompanion(bool nullToAbsent) {
    return LocalTracksCompanion(
      id: Value(id),
      jellyfinId: Value(jellyfinId),
      name: Value(name),
      artistsJson: Value(artistsJson),
      albumArtist: Value(albumArtist),
      albumId: Value(albumId),
      albumName: Value(albumName),
      genresJson: Value(genresJson),
      durationMs: Value(durationMs),
      serverId: Value(serverId),
      imageTag: imageTag == null && nullToAbsent
          ? const Value.absent()
          : Value(imageTag),
      dateCreated: dateCreated == null && nullToAbsent
          ? const Value.absent()
          : Value(dateCreated),
    );
  }

  factory LocalTrack.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTrack(
      id: serializer.fromJson<int>(json['id']),
      jellyfinId: serializer.fromJson<String>(json['jellyfinId']),
      name: serializer.fromJson<String>(json['name']),
      artistsJson: serializer.fromJson<String>(json['artistsJson']),
      albumArtist: serializer.fromJson<String>(json['albumArtist']),
      albumId: serializer.fromJson<String>(json['albumId']),
      albumName: serializer.fromJson<String>(json['albumName']),
      genresJson: serializer.fromJson<String>(json['genresJson']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      serverId: serializer.fromJson<String>(json['serverId']),
      imageTag: serializer.fromJson<String?>(json['imageTag']),
      dateCreated: serializer.fromJson<DateTime?>(json['dateCreated']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jellyfinId': serializer.toJson<String>(jellyfinId),
      'name': serializer.toJson<String>(name),
      'artistsJson': serializer.toJson<String>(artistsJson),
      'albumArtist': serializer.toJson<String>(albumArtist),
      'albumId': serializer.toJson<String>(albumId),
      'albumName': serializer.toJson<String>(albumName),
      'genresJson': serializer.toJson<String>(genresJson),
      'durationMs': serializer.toJson<int>(durationMs),
      'serverId': serializer.toJson<String>(serverId),
      'imageTag': serializer.toJson<String?>(imageTag),
      'dateCreated': serializer.toJson<DateTime?>(dateCreated),
    };
  }

  LocalTrack copyWith(
          {int? id,
          String? jellyfinId,
          String? name,
          String? artistsJson,
          String? albumArtist,
          String? albumId,
          String? albumName,
          String? genresJson,
          int? durationMs,
          String? serverId,
          Value<String?> imageTag = const Value.absent(),
          Value<DateTime?> dateCreated = const Value.absent()}) =>
      LocalTrack(
        id: id ?? this.id,
        jellyfinId: jellyfinId ?? this.jellyfinId,
        name: name ?? this.name,
        artistsJson: artistsJson ?? this.artistsJson,
        albumArtist: albumArtist ?? this.albumArtist,
        albumId: albumId ?? this.albumId,
        albumName: albumName ?? this.albumName,
        genresJson: genresJson ?? this.genresJson,
        durationMs: durationMs ?? this.durationMs,
        serverId: serverId ?? this.serverId,
        imageTag: imageTag.present ? imageTag.value : this.imageTag,
        dateCreated: dateCreated.present ? dateCreated.value : this.dateCreated,
      );
  LocalTrack copyWithCompanion(LocalTracksCompanion data) {
    return LocalTrack(
      id: data.id.present ? data.id.value : this.id,
      jellyfinId:
          data.jellyfinId.present ? data.jellyfinId.value : this.jellyfinId,
      name: data.name.present ? data.name.value : this.name,
      artistsJson:
          data.artistsJson.present ? data.artistsJson.value : this.artistsJson,
      albumArtist:
          data.albumArtist.present ? data.albumArtist.value : this.albumArtist,
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      albumName: data.albumName.present ? data.albumName.value : this.albumName,
      genresJson:
          data.genresJson.present ? data.genresJson.value : this.genresJson,
      durationMs:
          data.durationMs.present ? data.durationMs.value : this.durationMs,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      imageTag: data.imageTag.present ? data.imageTag.value : this.imageTag,
      dateCreated:
          data.dateCreated.present ? data.dateCreated.value : this.dateCreated,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrack(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('name: $name, ')
          ..write('artistsJson: $artistsJson, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('albumId: $albumId, ')
          ..write('albumName: $albumName, ')
          ..write('genresJson: $genresJson, ')
          ..write('durationMs: $durationMs, ')
          ..write('serverId: $serverId, ')
          ..write('imageTag: $imageTag, ')
          ..write('dateCreated: $dateCreated')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      jellyfinId,
      name,
      artistsJson,
      albumArtist,
      albumId,
      albumName,
      genresJson,
      durationMs,
      serverId,
      imageTag,
      dateCreated);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTrack &&
          other.id == this.id &&
          other.jellyfinId == this.jellyfinId &&
          other.name == this.name &&
          other.artistsJson == this.artistsJson &&
          other.albumArtist == this.albumArtist &&
          other.albumId == this.albumId &&
          other.albumName == this.albumName &&
          other.genresJson == this.genresJson &&
          other.durationMs == this.durationMs &&
          other.serverId == this.serverId &&
          other.imageTag == this.imageTag &&
          other.dateCreated == this.dateCreated);
}

class LocalTracksCompanion extends UpdateCompanion<LocalTrack> {
  final Value<int> id;
  final Value<String> jellyfinId;
  final Value<String> name;
  final Value<String> artistsJson;
  final Value<String> albumArtist;
  final Value<String> albumId;
  final Value<String> albumName;
  final Value<String> genresJson;
  final Value<int> durationMs;
  final Value<String> serverId;
  final Value<String?> imageTag;
  final Value<DateTime?> dateCreated;
  const LocalTracksCompanion({
    this.id = const Value.absent(),
    this.jellyfinId = const Value.absent(),
    this.name = const Value.absent(),
    this.artistsJson = const Value.absent(),
    this.albumArtist = const Value.absent(),
    this.albumId = const Value.absent(),
    this.albumName = const Value.absent(),
    this.genresJson = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.serverId = const Value.absent(),
    this.imageTag = const Value.absent(),
    this.dateCreated = const Value.absent(),
  });
  LocalTracksCompanion.insert({
    this.id = const Value.absent(),
    required String jellyfinId,
    required String name,
    required String artistsJson,
    required String albumArtist,
    required String albumId,
    required String albumName,
    required String genresJson,
    required int durationMs,
    required String serverId,
    this.imageTag = const Value.absent(),
    this.dateCreated = const Value.absent(),
  })  : jellyfinId = Value(jellyfinId),
        name = Value(name),
        artistsJson = Value(artistsJson),
        albumArtist = Value(albumArtist),
        albumId = Value(albumId),
        albumName = Value(albumName),
        genresJson = Value(genresJson),
        durationMs = Value(durationMs),
        serverId = Value(serverId);
  static Insertable<LocalTrack> custom({
    Expression<int>? id,
    Expression<String>? jellyfinId,
    Expression<String>? name,
    Expression<String>? artistsJson,
    Expression<String>? albumArtist,
    Expression<String>? albumId,
    Expression<String>? albumName,
    Expression<String>? genresJson,
    Expression<int>? durationMs,
    Expression<String>? serverId,
    Expression<String>? imageTag,
    Expression<DateTime>? dateCreated,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jellyfinId != null) 'jellyfin_id': jellyfinId,
      if (name != null) 'name': name,
      if (artistsJson != null) 'artists_json': artistsJson,
      if (albumArtist != null) 'album_artist': albumArtist,
      if (albumId != null) 'album_id': albumId,
      if (albumName != null) 'album_name': albumName,
      if (genresJson != null) 'genres_json': genresJson,
      if (durationMs != null) 'duration_ms': durationMs,
      if (serverId != null) 'server_id': serverId,
      if (imageTag != null) 'image_tag': imageTag,
      if (dateCreated != null) 'date_created': dateCreated,
    });
  }

  LocalTracksCompanion copyWith(
      {Value<int>? id,
      Value<String>? jellyfinId,
      Value<String>? name,
      Value<String>? artistsJson,
      Value<String>? albumArtist,
      Value<String>? albumId,
      Value<String>? albumName,
      Value<String>? genresJson,
      Value<int>? durationMs,
      Value<String>? serverId,
      Value<String?>? imageTag,
      Value<DateTime?>? dateCreated}) {
    return LocalTracksCompanion(
      id: id ?? this.id,
      jellyfinId: jellyfinId ?? this.jellyfinId,
      name: name ?? this.name,
      artistsJson: artistsJson ?? this.artistsJson,
      albumArtist: albumArtist ?? this.albumArtist,
      albumId: albumId ?? this.albumId,
      albumName: albumName ?? this.albumName,
      genresJson: genresJson ?? this.genresJson,
      durationMs: durationMs ?? this.durationMs,
      serverId: serverId ?? this.serverId,
      imageTag: imageTag ?? this.imageTag,
      dateCreated: dateCreated ?? this.dateCreated,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jellyfinId.present) {
      map['jellyfin_id'] = Variable<String>(jellyfinId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (artistsJson.present) {
      map['artists_json'] = Variable<String>(artistsJson.value);
    }
    if (albumArtist.present) {
      map['album_artist'] = Variable<String>(albumArtist.value);
    }
    if (albumId.present) {
      map['album_id'] = Variable<String>(albumId.value);
    }
    if (albumName.present) {
      map['album_name'] = Variable<String>(albumName.value);
    }
    if (genresJson.present) {
      map['genres_json'] = Variable<String>(genresJson.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (imageTag.present) {
      map['image_tag'] = Variable<String>(imageTag.value);
    }
    if (dateCreated.present) {
      map['date_created'] = Variable<DateTime>(dateCreated.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTracksCompanion(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('name: $name, ')
          ..write('artistsJson: $artistsJson, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('albumId: $albumId, ')
          ..write('albumName: $albumName, ')
          ..write('genresJson: $genresJson, ')
          ..write('durationMs: $durationMs, ')
          ..write('serverId: $serverId, ')
          ..write('imageTag: $imageTag, ')
          ..write('dateCreated: $dateCreated')
          ..write(')'))
        .toString();
  }
}

class $PendingChangesTable extends PendingChanges
    with TableInfo<$PendingChangesTable, PendingChange> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingChangesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _ownerMeta = const VerificationMeta('owner');
  @override
  late final GeneratedColumn<String> owner = GeneratedColumn<String>(
      'owner', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, kind, payloadJson, owner, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_changes';
  @override
  VerificationContext validateIntegrity(Insertable<PendingChange> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('owner')) {
      context.handle(
          _ownerMeta, owner.isAcceptableOrUnknown(data['owner']!, _ownerMeta));
    } else if (isInserting) {
      context.missing(_ownerMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingChange map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingChange(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      owner: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}owner'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PendingChangesTable createAlias(String alias) {
    return $PendingChangesTable(attachedDatabase, alias);
  }
}

class PendingChange extends DataClass implements Insertable<PendingChange> {
  final int id;
  final String kind;
  final String payloadJson;

  /// The account the change was made in (`MusicService.ownerOf`); it is
  /// only ever sent to that account.
  final String owner;
  final DateTime createdAt;
  const PendingChange(
      {required this.id,
      required this.kind,
      required this.payloadJson,
      required this.owner,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['payload_json'] = Variable<String>(payloadJson);
    map['owner'] = Variable<String>(owner);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PendingChangesCompanion toCompanion(bool nullToAbsent) {
    return PendingChangesCompanion(
      id: Value(id),
      kind: Value(kind),
      payloadJson: Value(payloadJson),
      owner: Value(owner),
      createdAt: Value(createdAt),
    );
  }

  factory PendingChange.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingChange(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      owner: serializer.fromJson<String>(json['owner']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'owner': serializer.toJson<String>(owner),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PendingChange copyWith(
          {int? id,
          String? kind,
          String? payloadJson,
          String? owner,
          DateTime? createdAt}) =>
      PendingChange(
        id: id ?? this.id,
        kind: kind ?? this.kind,
        payloadJson: payloadJson ?? this.payloadJson,
        owner: owner ?? this.owner,
        createdAt: createdAt ?? this.createdAt,
      );
  PendingChange copyWithCompanion(PendingChangesCompanion data) {
    return PendingChange(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      owner: data.owner.present ? data.owner.value : this.owner,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingChange(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('owner: $owner, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, payloadJson, owner, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingChange &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.payloadJson == this.payloadJson &&
          other.owner == this.owner &&
          other.createdAt == this.createdAt);
}

class PendingChangesCompanion extends UpdateCompanion<PendingChange> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> payloadJson;
  final Value<String> owner;
  final Value<DateTime> createdAt;
  const PendingChangesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.owner = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PendingChangesCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String payloadJson,
    required String owner,
    required DateTime createdAt,
  })  : kind = Value(kind),
        payloadJson = Value(payloadJson),
        owner = Value(owner),
        createdAt = Value(createdAt);
  static Insertable<PendingChange> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? payloadJson,
    Expression<String>? owner,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (owner != null) 'owner': owner,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PendingChangesCompanion copyWith(
      {Value<int>? id,
      Value<String>? kind,
      Value<String>? payloadJson,
      Value<String>? owner,
      Value<DateTime>? createdAt}) {
    return PendingChangesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      payloadJson: payloadJson ?? this.payloadJson,
      owner: owner ?? this.owner,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (owner.present) {
      map['owner'] = Variable<String>(owner.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingChangesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('owner: $owner, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DownloadedEpisodesTable extends DownloadedEpisodes
    with TableInfo<$DownloadedEpisodesTable, DownloadedEpisode> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadedEpisodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _guidMeta = const VerificationMeta('guid');
  @override
  late final GeneratedColumn<String> guid = GeneratedColumn<String>(
      'guid', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _feedIdMeta = const VerificationMeta('feedId');
  @override
  late final GeneratedColumn<String> feedId = GeneratedColumn<String>(
      'feed_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _streamUrlMeta =
      const VerificationMeta('streamUrl');
  @override
  late final GeneratedColumn<String> streamUrl = GeneratedColumn<String>(
      'stream_url', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _imageUrlMeta =
      const VerificationMeta('imageUrl');
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
      'image_url', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _podcastTitleMeta =
      const VerificationMeta('podcastTitle');
  @override
  late final GeneratedColumn<String> podcastTitle = GeneratedColumn<String>(
      'podcast_title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _podcastPublisherMeta =
      const VerificationMeta('podcastPublisher');
  @override
  late final GeneratedColumn<String> podcastPublisher = GeneratedColumn<String>(
      'podcast_publisher', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _pubDateMeta =
      const VerificationMeta('pubDate');
  @override
  late final GeneratedColumn<DateTime> pubDate = GeneratedColumn<DateTime>(
      'pub_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _durationMsMeta =
      const VerificationMeta('durationMs');
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
      'duration_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _downloadedAtMeta =
      const VerificationMeta('downloadedAt');
  @override
  late final GeneratedColumn<DateTime> downloadedAt = GeneratedColumn<DateTime>(
      'downloaded_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        guid,
        feedId,
        title,
        description,
        streamUrl,
        imageUrl,
        podcastTitle,
        podcastPublisher,
        pubDate,
        durationMs,
        downloadedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'downloaded_episodes';
  @override
  VerificationContext validateIntegrity(Insertable<DownloadedEpisode> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('guid')) {
      context.handle(
          _guidMeta, guid.isAcceptableOrUnknown(data['guid']!, _guidMeta));
    } else if (isInserting) {
      context.missing(_guidMeta);
    }
    if (data.containsKey('feed_id')) {
      context.handle(_feedIdMeta,
          feedId.isAcceptableOrUnknown(data['feed_id']!, _feedIdMeta));
    } else if (isInserting) {
      context.missing(_feedIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('stream_url')) {
      context.handle(_streamUrlMeta,
          streamUrl.isAcceptableOrUnknown(data['stream_url']!, _streamUrlMeta));
    } else if (isInserting) {
      context.missing(_streamUrlMeta);
    }
    if (data.containsKey('image_url')) {
      context.handle(_imageUrlMeta,
          imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta));
    } else if (isInserting) {
      context.missing(_imageUrlMeta);
    }
    if (data.containsKey('podcast_title')) {
      context.handle(
          _podcastTitleMeta,
          podcastTitle.isAcceptableOrUnknown(
              data['podcast_title']!, _podcastTitleMeta));
    } else if (isInserting) {
      context.missing(_podcastTitleMeta);
    }
    if (data.containsKey('podcast_publisher')) {
      context.handle(
          _podcastPublisherMeta,
          podcastPublisher.isAcceptableOrUnknown(
              data['podcast_publisher']!, _podcastPublisherMeta));
    } else if (isInserting) {
      context.missing(_podcastPublisherMeta);
    }
    if (data.containsKey('pub_date')) {
      context.handle(_pubDateMeta,
          pubDate.isAcceptableOrUnknown(data['pub_date']!, _pubDateMeta));
    } else if (isInserting) {
      context.missing(_pubDateMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
          _durationMsMeta,
          durationMs.isAcceptableOrUnknown(
              data['duration_ms']!, _durationMsMeta));
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('downloaded_at')) {
      context.handle(
          _downloadedAtMeta,
          downloadedAt.isAcceptableOrUnknown(
              data['downloaded_at']!, _downloadedAtMeta));
    } else if (isInserting) {
      context.missing(_downloadedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DownloadedEpisode map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadedEpisode(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      guid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}guid'])!,
      feedId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}feed_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      streamUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stream_url'])!,
      imageUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}image_url'])!,
      podcastTitle: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}podcast_title'])!,
      podcastPublisher: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}podcast_publisher'])!,
      pubDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}pub_date'])!,
      durationMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_ms'])!,
      downloadedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}downloaded_at'])!,
    );
  }

  @override
  $DownloadedEpisodesTable createAlias(String alias) {
    return $DownloadedEpisodesTable(attachedDatabase, alias);
  }
}

class DownloadedEpisode extends DataClass
    implements Insertable<DownloadedEpisode> {
  final int id;
  final String guid;
  final String feedId;
  final String title;
  final String description;
  final String streamUrl;
  final String imageUrl;
  final String podcastTitle;
  final String podcastPublisher;
  final DateTime pubDate;
  final int durationMs;
  final DateTime downloadedAt;
  const DownloadedEpisode(
      {required this.id,
      required this.guid,
      required this.feedId,
      required this.title,
      required this.description,
      required this.streamUrl,
      required this.imageUrl,
      required this.podcastTitle,
      required this.podcastPublisher,
      required this.pubDate,
      required this.durationMs,
      required this.downloadedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['guid'] = Variable<String>(guid);
    map['feed_id'] = Variable<String>(feedId);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['stream_url'] = Variable<String>(streamUrl);
    map['image_url'] = Variable<String>(imageUrl);
    map['podcast_title'] = Variable<String>(podcastTitle);
    map['podcast_publisher'] = Variable<String>(podcastPublisher);
    map['pub_date'] = Variable<DateTime>(pubDate);
    map['duration_ms'] = Variable<int>(durationMs);
    map['downloaded_at'] = Variable<DateTime>(downloadedAt);
    return map;
  }

  DownloadedEpisodesCompanion toCompanion(bool nullToAbsent) {
    return DownloadedEpisodesCompanion(
      id: Value(id),
      guid: Value(guid),
      feedId: Value(feedId),
      title: Value(title),
      description: Value(description),
      streamUrl: Value(streamUrl),
      imageUrl: Value(imageUrl),
      podcastTitle: Value(podcastTitle),
      podcastPublisher: Value(podcastPublisher),
      pubDate: Value(pubDate),
      durationMs: Value(durationMs),
      downloadedAt: Value(downloadedAt),
    );
  }

  factory DownloadedEpisode.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadedEpisode(
      id: serializer.fromJson<int>(json['id']),
      guid: serializer.fromJson<String>(json['guid']),
      feedId: serializer.fromJson<String>(json['feedId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      streamUrl: serializer.fromJson<String>(json['streamUrl']),
      imageUrl: serializer.fromJson<String>(json['imageUrl']),
      podcastTitle: serializer.fromJson<String>(json['podcastTitle']),
      podcastPublisher: serializer.fromJson<String>(json['podcastPublisher']),
      pubDate: serializer.fromJson<DateTime>(json['pubDate']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      downloadedAt: serializer.fromJson<DateTime>(json['downloadedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'guid': serializer.toJson<String>(guid),
      'feedId': serializer.toJson<String>(feedId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'streamUrl': serializer.toJson<String>(streamUrl),
      'imageUrl': serializer.toJson<String>(imageUrl),
      'podcastTitle': serializer.toJson<String>(podcastTitle),
      'podcastPublisher': serializer.toJson<String>(podcastPublisher),
      'pubDate': serializer.toJson<DateTime>(pubDate),
      'durationMs': serializer.toJson<int>(durationMs),
      'downloadedAt': serializer.toJson<DateTime>(downloadedAt),
    };
  }

  DownloadedEpisode copyWith(
          {int? id,
          String? guid,
          String? feedId,
          String? title,
          String? description,
          String? streamUrl,
          String? imageUrl,
          String? podcastTitle,
          String? podcastPublisher,
          DateTime? pubDate,
          int? durationMs,
          DateTime? downloadedAt}) =>
      DownloadedEpisode(
        id: id ?? this.id,
        guid: guid ?? this.guid,
        feedId: feedId ?? this.feedId,
        title: title ?? this.title,
        description: description ?? this.description,
        streamUrl: streamUrl ?? this.streamUrl,
        imageUrl: imageUrl ?? this.imageUrl,
        podcastTitle: podcastTitle ?? this.podcastTitle,
        podcastPublisher: podcastPublisher ?? this.podcastPublisher,
        pubDate: pubDate ?? this.pubDate,
        durationMs: durationMs ?? this.durationMs,
        downloadedAt: downloadedAt ?? this.downloadedAt,
      );
  DownloadedEpisode copyWithCompanion(DownloadedEpisodesCompanion data) {
    return DownloadedEpisode(
      id: data.id.present ? data.id.value : this.id,
      guid: data.guid.present ? data.guid.value : this.guid,
      feedId: data.feedId.present ? data.feedId.value : this.feedId,
      title: data.title.present ? data.title.value : this.title,
      description:
          data.description.present ? data.description.value : this.description,
      streamUrl: data.streamUrl.present ? data.streamUrl.value : this.streamUrl,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      podcastTitle: data.podcastTitle.present
          ? data.podcastTitle.value
          : this.podcastTitle,
      podcastPublisher: data.podcastPublisher.present
          ? data.podcastPublisher.value
          : this.podcastPublisher,
      pubDate: data.pubDate.present ? data.pubDate.value : this.pubDate,
      durationMs:
          data.durationMs.present ? data.durationMs.value : this.durationMs,
      downloadedAt: data.downloadedAt.present
          ? data.downloadedAt.value
          : this.downloadedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadedEpisode(')
          ..write('id: $id, ')
          ..write('guid: $guid, ')
          ..write('feedId: $feedId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('streamUrl: $streamUrl, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('podcastTitle: $podcastTitle, ')
          ..write('podcastPublisher: $podcastPublisher, ')
          ..write('pubDate: $pubDate, ')
          ..write('durationMs: $durationMs, ')
          ..write('downloadedAt: $downloadedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      guid,
      feedId,
      title,
      description,
      streamUrl,
      imageUrl,
      podcastTitle,
      podcastPublisher,
      pubDate,
      durationMs,
      downloadedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadedEpisode &&
          other.id == this.id &&
          other.guid == this.guid &&
          other.feedId == this.feedId &&
          other.title == this.title &&
          other.description == this.description &&
          other.streamUrl == this.streamUrl &&
          other.imageUrl == this.imageUrl &&
          other.podcastTitle == this.podcastTitle &&
          other.podcastPublisher == this.podcastPublisher &&
          other.pubDate == this.pubDate &&
          other.durationMs == this.durationMs &&
          other.downloadedAt == this.downloadedAt);
}

class DownloadedEpisodesCompanion extends UpdateCompanion<DownloadedEpisode> {
  final Value<int> id;
  final Value<String> guid;
  final Value<String> feedId;
  final Value<String> title;
  final Value<String> description;
  final Value<String> streamUrl;
  final Value<String> imageUrl;
  final Value<String> podcastTitle;
  final Value<String> podcastPublisher;
  final Value<DateTime> pubDate;
  final Value<int> durationMs;
  final Value<DateTime> downloadedAt;
  const DownloadedEpisodesCompanion({
    this.id = const Value.absent(),
    this.guid = const Value.absent(),
    this.feedId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.streamUrl = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.podcastTitle = const Value.absent(),
    this.podcastPublisher = const Value.absent(),
    this.pubDate = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.downloadedAt = const Value.absent(),
  });
  DownloadedEpisodesCompanion.insert({
    this.id = const Value.absent(),
    required String guid,
    required String feedId,
    required String title,
    required String description,
    required String streamUrl,
    required String imageUrl,
    required String podcastTitle,
    required String podcastPublisher,
    required DateTime pubDate,
    required int durationMs,
    required DateTime downloadedAt,
  })  : guid = Value(guid),
        feedId = Value(feedId),
        title = Value(title),
        description = Value(description),
        streamUrl = Value(streamUrl),
        imageUrl = Value(imageUrl),
        podcastTitle = Value(podcastTitle),
        podcastPublisher = Value(podcastPublisher),
        pubDate = Value(pubDate),
        durationMs = Value(durationMs),
        downloadedAt = Value(downloadedAt);
  static Insertable<DownloadedEpisode> custom({
    Expression<int>? id,
    Expression<String>? guid,
    Expression<String>? feedId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? streamUrl,
    Expression<String>? imageUrl,
    Expression<String>? podcastTitle,
    Expression<String>? podcastPublisher,
    Expression<DateTime>? pubDate,
    Expression<int>? durationMs,
    Expression<DateTime>? downloadedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (guid != null) 'guid': guid,
      if (feedId != null) 'feed_id': feedId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (streamUrl != null) 'stream_url': streamUrl,
      if (imageUrl != null) 'image_url': imageUrl,
      if (podcastTitle != null) 'podcast_title': podcastTitle,
      if (podcastPublisher != null) 'podcast_publisher': podcastPublisher,
      if (pubDate != null) 'pub_date': pubDate,
      if (durationMs != null) 'duration_ms': durationMs,
      if (downloadedAt != null) 'downloaded_at': downloadedAt,
    });
  }

  DownloadedEpisodesCompanion copyWith(
      {Value<int>? id,
      Value<String>? guid,
      Value<String>? feedId,
      Value<String>? title,
      Value<String>? description,
      Value<String>? streamUrl,
      Value<String>? imageUrl,
      Value<String>? podcastTitle,
      Value<String>? podcastPublisher,
      Value<DateTime>? pubDate,
      Value<int>? durationMs,
      Value<DateTime>? downloadedAt}) {
    return DownloadedEpisodesCompanion(
      id: id ?? this.id,
      guid: guid ?? this.guid,
      feedId: feedId ?? this.feedId,
      title: title ?? this.title,
      description: description ?? this.description,
      streamUrl: streamUrl ?? this.streamUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      podcastTitle: podcastTitle ?? this.podcastTitle,
      podcastPublisher: podcastPublisher ?? this.podcastPublisher,
      pubDate: pubDate ?? this.pubDate,
      durationMs: durationMs ?? this.durationMs,
      downloadedAt: downloadedAt ?? this.downloadedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (guid.present) {
      map['guid'] = Variable<String>(guid.value);
    }
    if (feedId.present) {
      map['feed_id'] = Variable<String>(feedId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (streamUrl.present) {
      map['stream_url'] = Variable<String>(streamUrl.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (podcastTitle.present) {
      map['podcast_title'] = Variable<String>(podcastTitle.value);
    }
    if (podcastPublisher.present) {
      map['podcast_publisher'] = Variable<String>(podcastPublisher.value);
    }
    if (pubDate.present) {
      map['pub_date'] = Variable<DateTime>(pubDate.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (downloadedAt.present) {
      map['downloaded_at'] = Variable<DateTime>(downloadedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadedEpisodesCompanion(')
          ..write('id: $id, ')
          ..write('guid: $guid, ')
          ..write('feedId: $feedId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('streamUrl: $streamUrl, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('podcastTitle: $podcastTitle, ')
          ..write('podcastPublisher: $podcastPublisher, ')
          ..write('pubDate: $pubDate, ')
          ..write('durationMs: $durationMs, ')
          ..write('downloadedAt: $downloadedAt')
          ..write(')'))
        .toString();
  }
}

class $PlaysTable extends Plays with TableInfo<$PlaysTable, Play> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _jellyfinIdMeta =
      const VerificationMeta('jellyfinId');
  @override
  late final GeneratedColumn<String> jellyfinId = GeneratedColumn<String>(
      'jellyfin_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _playedAtMeta =
      const VerificationMeta('playedAt');
  @override
  late final GeneratedColumn<DateTime> playedAt = GeneratedColumn<DateTime>(
      'played_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _skippedMeta =
      const VerificationMeta('skipped');
  @override
  late final GeneratedColumn<bool> skipped = GeneratedColumn<bool>(
      'skipped', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("skipped" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [id, jellyfinId, playedAt, skipped];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plays';
  @override
  VerificationContext validateIntegrity(Insertable<Play> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jellyfin_id')) {
      context.handle(
          _jellyfinIdMeta,
          jellyfinId.isAcceptableOrUnknown(
              data['jellyfin_id']!, _jellyfinIdMeta));
    } else if (isInserting) {
      context.missing(_jellyfinIdMeta);
    }
    if (data.containsKey('played_at')) {
      context.handle(_playedAtMeta,
          playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta));
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('skipped')) {
      context.handle(_skippedMeta,
          skipped.isAcceptableOrUnknown(data['skipped']!, _skippedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {jellyfinId, playedAt},
      ];
  @override
  Play map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Play(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      jellyfinId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}jellyfin_id'])!,
      playedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}played_at'])!,
      skipped: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}skipped'])!,
    );
  }

  @override
  $PlaysTable createAlias(String alias) {
    return $PlaysTable(attachedDatabase, alias);
  }
}

class Play extends DataClass implements Insertable<Play> {
  final int id;
  final String jellyfinId;
  final DateTime playedAt;

  /// Played long enough to count, then skipped before the end.
  final bool skipped;
  const Play(
      {required this.id,
      required this.jellyfinId,
      required this.playedAt,
      required this.skipped});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jellyfin_id'] = Variable<String>(jellyfinId);
    map['played_at'] = Variable<DateTime>(playedAt);
    map['skipped'] = Variable<bool>(skipped);
    return map;
  }

  PlaysCompanion toCompanion(bool nullToAbsent) {
    return PlaysCompanion(
      id: Value(id),
      jellyfinId: Value(jellyfinId),
      playedAt: Value(playedAt),
      skipped: Value(skipped),
    );
  }

  factory Play.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Play(
      id: serializer.fromJson<int>(json['id']),
      jellyfinId: serializer.fromJson<String>(json['jellyfinId']),
      playedAt: serializer.fromJson<DateTime>(json['playedAt']),
      skipped: serializer.fromJson<bool>(json['skipped']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jellyfinId': serializer.toJson<String>(jellyfinId),
      'playedAt': serializer.toJson<DateTime>(playedAt),
      'skipped': serializer.toJson<bool>(skipped),
    };
  }

  Play copyWith(
          {int? id, String? jellyfinId, DateTime? playedAt, bool? skipped}) =>
      Play(
        id: id ?? this.id,
        jellyfinId: jellyfinId ?? this.jellyfinId,
        playedAt: playedAt ?? this.playedAt,
        skipped: skipped ?? this.skipped,
      );
  Play copyWithCompanion(PlaysCompanion data) {
    return Play(
      id: data.id.present ? data.id.value : this.id,
      jellyfinId:
          data.jellyfinId.present ? data.jellyfinId.value : this.jellyfinId,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      skipped: data.skipped.present ? data.skipped.value : this.skipped,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Play(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('playedAt: $playedAt, ')
          ..write('skipped: $skipped')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, jellyfinId, playedAt, skipped);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Play &&
          other.id == this.id &&
          other.jellyfinId == this.jellyfinId &&
          other.playedAt == this.playedAt &&
          other.skipped == this.skipped);
}

class PlaysCompanion extends UpdateCompanion<Play> {
  final Value<int> id;
  final Value<String> jellyfinId;
  final Value<DateTime> playedAt;
  final Value<bool> skipped;
  const PlaysCompanion({
    this.id = const Value.absent(),
    this.jellyfinId = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.skipped = const Value.absent(),
  });
  PlaysCompanion.insert({
    this.id = const Value.absent(),
    required String jellyfinId,
    required DateTime playedAt,
    this.skipped = const Value.absent(),
  })  : jellyfinId = Value(jellyfinId),
        playedAt = Value(playedAt);
  static Insertable<Play> custom({
    Expression<int>? id,
    Expression<String>? jellyfinId,
    Expression<DateTime>? playedAt,
    Expression<bool>? skipped,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jellyfinId != null) 'jellyfin_id': jellyfinId,
      if (playedAt != null) 'played_at': playedAt,
      if (skipped != null) 'skipped': skipped,
    });
  }

  PlaysCompanion copyWith(
      {Value<int>? id,
      Value<String>? jellyfinId,
      Value<DateTime>? playedAt,
      Value<bool>? skipped}) {
    return PlaysCompanion(
      id: id ?? this.id,
      jellyfinId: jellyfinId ?? this.jellyfinId,
      playedAt: playedAt ?? this.playedAt,
      skipped: skipped ?? this.skipped,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jellyfinId.present) {
      map['jellyfin_id'] = Variable<String>(jellyfinId.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<DateTime>(playedAt.value);
    }
    if (skipped.present) {
      map['skipped'] = Variable<bool>(skipped.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaysCompanion(')
          ..write('id: $id, ')
          ..write('jellyfinId: $jellyfinId, ')
          ..write('playedAt: $playedAt, ')
          ..write('skipped: $skipped')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedTracksTable cachedTracks = $CachedTracksTable(this);
  late final $PlaybackRecordsTable playbackRecords =
      $PlaybackRecordsTable(this);
  late final $LocalPlaylistsTable localPlaylists = $LocalPlaylistsTable(this);
  late final $ServerConfigsTable serverConfigs = $ServerConfigsTable(this);
  late final $LocalTracksTable localTracks = $LocalTracksTable(this);
  late final $PendingChangesTable pendingChanges = $PendingChangesTable(this);
  late final $DownloadedEpisodesTable downloadedEpisodes =
      $DownloadedEpisodesTable(this);
  late final $PlaysTable plays = $PlaysTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        cachedTracks,
        playbackRecords,
        localPlaylists,
        serverConfigs,
        localTracks,
        pendingChanges,
        downloadedEpisodes,
        plays
      ];
}

typedef $$CachedTracksTableCreateCompanionBuilder = CachedTracksCompanion
    Function({
  Value<int> id,
  required String jellyfinId,
  required String localPath,
  required int sizeBytes,
  required DateTime cachedAt,
});
typedef $$CachedTracksTableUpdateCompanionBuilder = CachedTracksCompanion
    Function({
  Value<int> id,
  Value<String> jellyfinId,
  Value<String> localPath,
  Value<int> sizeBytes,
  Value<DateTime> cachedAt,
});

class $$CachedTracksTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTracksTable> {
  $$CachedTracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localPath => $composableBuilder(
      column: $table.localPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sizeBytes => $composableBuilder(
      column: $table.sizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
      column: $table.cachedAt, builder: (column) => ColumnFilters(column));
}

class $$CachedTracksTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTracksTable> {
  $$CachedTracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localPath => $composableBuilder(
      column: $table.localPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
      column: $table.sizeBytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
      column: $table.cachedAt, builder: (column) => ColumnOrderings(column));
}

class $$CachedTracksTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTracksTable> {
  $$CachedTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => column);

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedTracksTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CachedTracksTable,
    CachedTrack,
    $$CachedTracksTableFilterComposer,
    $$CachedTracksTableOrderingComposer,
    $$CachedTracksTableAnnotationComposer,
    $$CachedTracksTableCreateCompanionBuilder,
    $$CachedTracksTableUpdateCompanionBuilder,
    (
      CachedTrack,
      BaseReferences<_$AppDatabase, $CachedTracksTable, CachedTrack>
    ),
    CachedTrack,
    PrefetchHooks Function()> {
  $$CachedTracksTableTableManager(_$AppDatabase db, $CachedTracksTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> jellyfinId = const Value.absent(),
            Value<String> localPath = const Value.absent(),
            Value<int> sizeBytes = const Value.absent(),
            Value<DateTime> cachedAt = const Value.absent(),
          }) =>
              CachedTracksCompanion(
            id: id,
            jellyfinId: jellyfinId,
            localPath: localPath,
            sizeBytes: sizeBytes,
            cachedAt: cachedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String jellyfinId,
            required String localPath,
            required int sizeBytes,
            required DateTime cachedAt,
          }) =>
              CachedTracksCompanion.insert(
            id: id,
            jellyfinId: jellyfinId,
            localPath: localPath,
            sizeBytes: sizeBytes,
            cachedAt: cachedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CachedTracksTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CachedTracksTable,
    CachedTrack,
    $$CachedTracksTableFilterComposer,
    $$CachedTracksTableOrderingComposer,
    $$CachedTracksTableAnnotationComposer,
    $$CachedTracksTableCreateCompanionBuilder,
    $$CachedTracksTableUpdateCompanionBuilder,
    (
      CachedTrack,
      BaseReferences<_$AppDatabase, $CachedTracksTable, CachedTrack>
    ),
    CachedTrack,
    PrefetchHooks Function()>;
typedef $$PlaybackRecordsTableCreateCompanionBuilder = PlaybackRecordsCompanion
    Function({
  Value<int> id,
  required String jellyfinId,
  Value<int> playCount,
  Value<int> skipCount,
  required DateTime lastPlayedAt,
});
typedef $$PlaybackRecordsTableUpdateCompanionBuilder = PlaybackRecordsCompanion
    Function({
  Value<int> id,
  Value<String> jellyfinId,
  Value<int> playCount,
  Value<int> skipCount,
  Value<DateTime> lastPlayedAt,
});

class $$PlaybackRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackRecordsTable> {
  $$PlaybackRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get playCount => $composableBuilder(
      column: $table.playCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get skipCount => $composableBuilder(
      column: $table.skipCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastPlayedAt => $composableBuilder(
      column: $table.lastPlayedAt, builder: (column) => ColumnFilters(column));
}

class $$PlaybackRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackRecordsTable> {
  $$PlaybackRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get playCount => $composableBuilder(
      column: $table.playCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get skipCount => $composableBuilder(
      column: $table.skipCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastPlayedAt => $composableBuilder(
      column: $table.lastPlayedAt,
      builder: (column) => ColumnOrderings(column));
}

class $$PlaybackRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackRecordsTable> {
  $$PlaybackRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => column);

  GeneratedColumn<int> get playCount =>
      $composableBuilder(column: $table.playCount, builder: (column) => column);

  GeneratedColumn<int> get skipCount =>
      $composableBuilder(column: $table.skipCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayedAt => $composableBuilder(
      column: $table.lastPlayedAt, builder: (column) => column);
}

class $$PlaybackRecordsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaybackRecordsTable,
    PlaybackRecord,
    $$PlaybackRecordsTableFilterComposer,
    $$PlaybackRecordsTableOrderingComposer,
    $$PlaybackRecordsTableAnnotationComposer,
    $$PlaybackRecordsTableCreateCompanionBuilder,
    $$PlaybackRecordsTableUpdateCompanionBuilder,
    (
      PlaybackRecord,
      BaseReferences<_$AppDatabase, $PlaybackRecordsTable, PlaybackRecord>
    ),
    PlaybackRecord,
    PrefetchHooks Function()> {
  $$PlaybackRecordsTableTableManager(
      _$AppDatabase db, $PlaybackRecordsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> jellyfinId = const Value.absent(),
            Value<int> playCount = const Value.absent(),
            Value<int> skipCount = const Value.absent(),
            Value<DateTime> lastPlayedAt = const Value.absent(),
          }) =>
              PlaybackRecordsCompanion(
            id: id,
            jellyfinId: jellyfinId,
            playCount: playCount,
            skipCount: skipCount,
            lastPlayedAt: lastPlayedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String jellyfinId,
            Value<int> playCount = const Value.absent(),
            Value<int> skipCount = const Value.absent(),
            required DateTime lastPlayedAt,
          }) =>
              PlaybackRecordsCompanion.insert(
            id: id,
            jellyfinId: jellyfinId,
            playCount: playCount,
            skipCount: skipCount,
            lastPlayedAt: lastPlayedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PlaybackRecordsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlaybackRecordsTable,
    PlaybackRecord,
    $$PlaybackRecordsTableFilterComposer,
    $$PlaybackRecordsTableOrderingComposer,
    $$PlaybackRecordsTableAnnotationComposer,
    $$PlaybackRecordsTableCreateCompanionBuilder,
    $$PlaybackRecordsTableUpdateCompanionBuilder,
    (
      PlaybackRecord,
      BaseReferences<_$AppDatabase, $PlaybackRecordsTable, PlaybackRecord>
    ),
    PlaybackRecord,
    PrefetchHooks Function()>;
typedef $$LocalPlaylistsTableCreateCompanionBuilder = LocalPlaylistsCompanion
    Function({
  Value<int> id,
  required String jellyfinId,
  required String name,
  required String trackIdsJson,
  required DateTime lastSyncedAt,
});
typedef $$LocalPlaylistsTableUpdateCompanionBuilder = LocalPlaylistsCompanion
    Function({
  Value<int> id,
  Value<String> jellyfinId,
  Value<String> name,
  Value<String> trackIdsJson,
  Value<DateTime> lastSyncedAt,
});

class $$LocalPlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPlaylistsTable> {
  $$LocalPlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get trackIdsJson => $composableBuilder(
      column: $table.trackIdsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalPlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPlaylistsTable> {
  $$LocalPlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get trackIdsJson => $composableBuilder(
      column: $table.trackIdsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt,
      builder: (column) => ColumnOrderings(column));
}

class $$LocalPlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPlaylistsTable> {
  $$LocalPlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get trackIdsJson => $composableBuilder(
      column: $table.trackIdsJson, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt, builder: (column) => column);
}

class $$LocalPlaylistsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalPlaylistsTable,
    LocalPlaylist,
    $$LocalPlaylistsTableFilterComposer,
    $$LocalPlaylistsTableOrderingComposer,
    $$LocalPlaylistsTableAnnotationComposer,
    $$LocalPlaylistsTableCreateCompanionBuilder,
    $$LocalPlaylistsTableUpdateCompanionBuilder,
    (
      LocalPlaylist,
      BaseReferences<_$AppDatabase, $LocalPlaylistsTable, LocalPlaylist>
    ),
    LocalPlaylist,
    PrefetchHooks Function()> {
  $$LocalPlaylistsTableTableManager(
      _$AppDatabase db, $LocalPlaylistsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> jellyfinId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> trackIdsJson = const Value.absent(),
            Value<DateTime> lastSyncedAt = const Value.absent(),
          }) =>
              LocalPlaylistsCompanion(
            id: id,
            jellyfinId: jellyfinId,
            name: name,
            trackIdsJson: trackIdsJson,
            lastSyncedAt: lastSyncedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String jellyfinId,
            required String name,
            required String trackIdsJson,
            required DateTime lastSyncedAt,
          }) =>
              LocalPlaylistsCompanion.insert(
            id: id,
            jellyfinId: jellyfinId,
            name: name,
            trackIdsJson: trackIdsJson,
            lastSyncedAt: lastSyncedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalPlaylistsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LocalPlaylistsTable,
    LocalPlaylist,
    $$LocalPlaylistsTableFilterComposer,
    $$LocalPlaylistsTableOrderingComposer,
    $$LocalPlaylistsTableAnnotationComposer,
    $$LocalPlaylistsTableCreateCompanionBuilder,
    $$LocalPlaylistsTableUpdateCompanionBuilder,
    (
      LocalPlaylist,
      BaseReferences<_$AppDatabase, $LocalPlaylistsTable, LocalPlaylist>
    ),
    LocalPlaylist,
    PrefetchHooks Function()>;
typedef $$ServerConfigsTableCreateCompanionBuilder = ServerConfigsCompanion
    Function({
  Value<int> id,
  required String serverUrl,
  required String userId,
  required String username,
  required String accessToken,
  Value<String> serverType,
});
typedef $$ServerConfigsTableUpdateCompanionBuilder = ServerConfigsCompanion
    Function({
  Value<int> id,
  Value<String> serverUrl,
  Value<String> userId,
  Value<String> username,
  Value<String> accessToken,
  Value<String> serverType,
});

class $$ServerConfigsTableFilterComposer
    extends Composer<_$AppDatabase, $ServerConfigsTable> {
  $$ServerConfigsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverUrl => $composableBuilder(
      column: $table.serverUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get username => $composableBuilder(
      column: $table.username, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accessToken => $composableBuilder(
      column: $table.accessToken, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverType => $composableBuilder(
      column: $table.serverType, builder: (column) => ColumnFilters(column));
}

class $$ServerConfigsTableOrderingComposer
    extends Composer<_$AppDatabase, $ServerConfigsTable> {
  $$ServerConfigsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverUrl => $composableBuilder(
      column: $table.serverUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get username => $composableBuilder(
      column: $table.username, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accessToken => $composableBuilder(
      column: $table.accessToken, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverType => $composableBuilder(
      column: $table.serverType, builder: (column) => ColumnOrderings(column));
}

class $$ServerConfigsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ServerConfigsTable> {
  $$ServerConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serverUrl =>
      $composableBuilder(column: $table.serverUrl, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get accessToken => $composableBuilder(
      column: $table.accessToken, builder: (column) => column);

  GeneratedColumn<String> get serverType => $composableBuilder(
      column: $table.serverType, builder: (column) => column);
}

class $$ServerConfigsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ServerConfigsTable,
    ServerConfig,
    $$ServerConfigsTableFilterComposer,
    $$ServerConfigsTableOrderingComposer,
    $$ServerConfigsTableAnnotationComposer,
    $$ServerConfigsTableCreateCompanionBuilder,
    $$ServerConfigsTableUpdateCompanionBuilder,
    (
      ServerConfig,
      BaseReferences<_$AppDatabase, $ServerConfigsTable, ServerConfig>
    ),
    ServerConfig,
    PrefetchHooks Function()> {
  $$ServerConfigsTableTableManager(_$AppDatabase db, $ServerConfigsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServerConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServerConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServerConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> serverUrl = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> username = const Value.absent(),
            Value<String> accessToken = const Value.absent(),
            Value<String> serverType = const Value.absent(),
          }) =>
              ServerConfigsCompanion(
            id: id,
            serverUrl: serverUrl,
            userId: userId,
            username: username,
            accessToken: accessToken,
            serverType: serverType,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String serverUrl,
            required String userId,
            required String username,
            required String accessToken,
            Value<String> serverType = const Value.absent(),
          }) =>
              ServerConfigsCompanion.insert(
            id: id,
            serverUrl: serverUrl,
            userId: userId,
            username: username,
            accessToken: accessToken,
            serverType: serverType,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ServerConfigsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ServerConfigsTable,
    ServerConfig,
    $$ServerConfigsTableFilterComposer,
    $$ServerConfigsTableOrderingComposer,
    $$ServerConfigsTableAnnotationComposer,
    $$ServerConfigsTableCreateCompanionBuilder,
    $$ServerConfigsTableUpdateCompanionBuilder,
    (
      ServerConfig,
      BaseReferences<_$AppDatabase, $ServerConfigsTable, ServerConfig>
    ),
    ServerConfig,
    PrefetchHooks Function()>;
typedef $$LocalTracksTableCreateCompanionBuilder = LocalTracksCompanion
    Function({
  Value<int> id,
  required String jellyfinId,
  required String name,
  required String artistsJson,
  required String albumArtist,
  required String albumId,
  required String albumName,
  required String genresJson,
  required int durationMs,
  required String serverId,
  Value<String?> imageTag,
  Value<DateTime?> dateCreated,
});
typedef $$LocalTracksTableUpdateCompanionBuilder = LocalTracksCompanion
    Function({
  Value<int> id,
  Value<String> jellyfinId,
  Value<String> name,
  Value<String> artistsJson,
  Value<String> albumArtist,
  Value<String> albumId,
  Value<String> albumName,
  Value<String> genresJson,
  Value<int> durationMs,
  Value<String> serverId,
  Value<String?> imageTag,
  Value<DateTime?> dateCreated,
});

class $$LocalTracksTableFilterComposer
    extends Composer<_$AppDatabase, $LocalTracksTable> {
  $$LocalTracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get artistsJson => $composableBuilder(
      column: $table.artistsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get albumArtist => $composableBuilder(
      column: $table.albumArtist, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get albumId => $composableBuilder(
      column: $table.albumId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get albumName => $composableBuilder(
      column: $table.albumName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get genresJson => $composableBuilder(
      column: $table.genresJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverId => $composableBuilder(
      column: $table.serverId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imageTag => $composableBuilder(
      column: $table.imageTag, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dateCreated => $composableBuilder(
      column: $table.dateCreated, builder: (column) => ColumnFilters(column));
}

class $$LocalTracksTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalTracksTable> {
  $$LocalTracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get artistsJson => $composableBuilder(
      column: $table.artistsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get albumArtist => $composableBuilder(
      column: $table.albumArtist, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get albumId => $composableBuilder(
      column: $table.albumId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get albumName => $composableBuilder(
      column: $table.albumName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get genresJson => $composableBuilder(
      column: $table.genresJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverId => $composableBuilder(
      column: $table.serverId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imageTag => $composableBuilder(
      column: $table.imageTag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dateCreated => $composableBuilder(
      column: $table.dateCreated, builder: (column) => ColumnOrderings(column));
}

class $$LocalTracksTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalTracksTable> {
  $$LocalTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get artistsJson => $composableBuilder(
      column: $table.artistsJson, builder: (column) => column);

  GeneratedColumn<String> get albumArtist => $composableBuilder(
      column: $table.albumArtist, builder: (column) => column);

  GeneratedColumn<String> get albumId =>
      $composableBuilder(column: $table.albumId, builder: (column) => column);

  GeneratedColumn<String> get albumName =>
      $composableBuilder(column: $table.albumName, builder: (column) => column);

  GeneratedColumn<String> get genresJson => $composableBuilder(
      column: $table.genresJson, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get imageTag =>
      $composableBuilder(column: $table.imageTag, builder: (column) => column);

  GeneratedColumn<DateTime> get dateCreated => $composableBuilder(
      column: $table.dateCreated, builder: (column) => column);
}

class $$LocalTracksTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalTracksTable,
    LocalTrack,
    $$LocalTracksTableFilterComposer,
    $$LocalTracksTableOrderingComposer,
    $$LocalTracksTableAnnotationComposer,
    $$LocalTracksTableCreateCompanionBuilder,
    $$LocalTracksTableUpdateCompanionBuilder,
    (LocalTrack, BaseReferences<_$AppDatabase, $LocalTracksTable, LocalTrack>),
    LocalTrack,
    PrefetchHooks Function()> {
  $$LocalTracksTableTableManager(_$AppDatabase db, $LocalTracksTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> jellyfinId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> artistsJson = const Value.absent(),
            Value<String> albumArtist = const Value.absent(),
            Value<String> albumId = const Value.absent(),
            Value<String> albumName = const Value.absent(),
            Value<String> genresJson = const Value.absent(),
            Value<int> durationMs = const Value.absent(),
            Value<String> serverId = const Value.absent(),
            Value<String?> imageTag = const Value.absent(),
            Value<DateTime?> dateCreated = const Value.absent(),
          }) =>
              LocalTracksCompanion(
            id: id,
            jellyfinId: jellyfinId,
            name: name,
            artistsJson: artistsJson,
            albumArtist: albumArtist,
            albumId: albumId,
            albumName: albumName,
            genresJson: genresJson,
            durationMs: durationMs,
            serverId: serverId,
            imageTag: imageTag,
            dateCreated: dateCreated,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String jellyfinId,
            required String name,
            required String artistsJson,
            required String albumArtist,
            required String albumId,
            required String albumName,
            required String genresJson,
            required int durationMs,
            required String serverId,
            Value<String?> imageTag = const Value.absent(),
            Value<DateTime?> dateCreated = const Value.absent(),
          }) =>
              LocalTracksCompanion.insert(
            id: id,
            jellyfinId: jellyfinId,
            name: name,
            artistsJson: artistsJson,
            albumArtist: albumArtist,
            albumId: albumId,
            albumName: albumName,
            genresJson: genresJson,
            durationMs: durationMs,
            serverId: serverId,
            imageTag: imageTag,
            dateCreated: dateCreated,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalTracksTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LocalTracksTable,
    LocalTrack,
    $$LocalTracksTableFilterComposer,
    $$LocalTracksTableOrderingComposer,
    $$LocalTracksTableAnnotationComposer,
    $$LocalTracksTableCreateCompanionBuilder,
    $$LocalTracksTableUpdateCompanionBuilder,
    (LocalTrack, BaseReferences<_$AppDatabase, $LocalTracksTable, LocalTrack>),
    LocalTrack,
    PrefetchHooks Function()>;
typedef $$PendingChangesTableCreateCompanionBuilder = PendingChangesCompanion
    Function({
  Value<int> id,
  required String kind,
  required String payloadJson,
  required String owner,
  required DateTime createdAt,
});
typedef $$PendingChangesTableUpdateCompanionBuilder = PendingChangesCompanion
    Function({
  Value<int> id,
  Value<String> kind,
  Value<String> payloadJson,
  Value<String> owner,
  Value<DateTime> createdAt,
});

class $$PendingChangesTableFilterComposer
    extends Composer<_$AppDatabase, $PendingChangesTable> {
  $$PendingChangesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get owner => $composableBuilder(
      column: $table.owner, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$PendingChangesTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingChangesTable> {
  $$PendingChangesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get owner => $composableBuilder(
      column: $table.owner, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$PendingChangesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingChangesTable> {
  $$PendingChangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<String> get owner =>
      $composableBuilder(column: $table.owner, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PendingChangesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PendingChangesTable,
    PendingChange,
    $$PendingChangesTableFilterComposer,
    $$PendingChangesTableOrderingComposer,
    $$PendingChangesTableAnnotationComposer,
    $$PendingChangesTableCreateCompanionBuilder,
    $$PendingChangesTableUpdateCompanionBuilder,
    (
      PendingChange,
      BaseReferences<_$AppDatabase, $PendingChangesTable, PendingChange>
    ),
    PendingChange,
    PrefetchHooks Function()> {
  $$PendingChangesTableTableManager(
      _$AppDatabase db, $PendingChangesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingChangesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingChangesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingChangesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<String> owner = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              PendingChangesCompanion(
            id: id,
            kind: kind,
            payloadJson: payloadJson,
            owner: owner,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String kind,
            required String payloadJson,
            required String owner,
            required DateTime createdAt,
          }) =>
              PendingChangesCompanion.insert(
            id: id,
            kind: kind,
            payloadJson: payloadJson,
            owner: owner,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PendingChangesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PendingChangesTable,
    PendingChange,
    $$PendingChangesTableFilterComposer,
    $$PendingChangesTableOrderingComposer,
    $$PendingChangesTableAnnotationComposer,
    $$PendingChangesTableCreateCompanionBuilder,
    $$PendingChangesTableUpdateCompanionBuilder,
    (
      PendingChange,
      BaseReferences<_$AppDatabase, $PendingChangesTable, PendingChange>
    ),
    PendingChange,
    PrefetchHooks Function()>;
typedef $$DownloadedEpisodesTableCreateCompanionBuilder
    = DownloadedEpisodesCompanion Function({
  Value<int> id,
  required String guid,
  required String feedId,
  required String title,
  required String description,
  required String streamUrl,
  required String imageUrl,
  required String podcastTitle,
  required String podcastPublisher,
  required DateTime pubDate,
  required int durationMs,
  required DateTime downloadedAt,
});
typedef $$DownloadedEpisodesTableUpdateCompanionBuilder
    = DownloadedEpisodesCompanion Function({
  Value<int> id,
  Value<String> guid,
  Value<String> feedId,
  Value<String> title,
  Value<String> description,
  Value<String> streamUrl,
  Value<String> imageUrl,
  Value<String> podcastTitle,
  Value<String> podcastPublisher,
  Value<DateTime> pubDate,
  Value<int> durationMs,
  Value<DateTime> downloadedAt,
});

class $$DownloadedEpisodesTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadedEpisodesTable> {
  $$DownloadedEpisodesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get guid => $composableBuilder(
      column: $table.guid, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get feedId => $composableBuilder(
      column: $table.feedId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get streamUrl => $composableBuilder(
      column: $table.streamUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imageUrl => $composableBuilder(
      column: $table.imageUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get podcastTitle => $composableBuilder(
      column: $table.podcastTitle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get podcastPublisher => $composableBuilder(
      column: $table.podcastPublisher,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get pubDate => $composableBuilder(
      column: $table.pubDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get downloadedAt => $composableBuilder(
      column: $table.downloadedAt, builder: (column) => ColumnFilters(column));
}

class $$DownloadedEpisodesTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadedEpisodesTable> {
  $$DownloadedEpisodesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get guid => $composableBuilder(
      column: $table.guid, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get feedId => $composableBuilder(
      column: $table.feedId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get streamUrl => $composableBuilder(
      column: $table.streamUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imageUrl => $composableBuilder(
      column: $table.imageUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get podcastTitle => $composableBuilder(
      column: $table.podcastTitle,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get podcastPublisher => $composableBuilder(
      column: $table.podcastPublisher,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get pubDate => $composableBuilder(
      column: $table.pubDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get downloadedAt => $composableBuilder(
      column: $table.downloadedAt,
      builder: (column) => ColumnOrderings(column));
}

class $$DownloadedEpisodesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadedEpisodesTable> {
  $$DownloadedEpisodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get guid =>
      $composableBuilder(column: $table.guid, builder: (column) => column);

  GeneratedColumn<String> get feedId =>
      $composableBuilder(column: $table.feedId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get streamUrl =>
      $composableBuilder(column: $table.streamUrl, builder: (column) => column);

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<String> get podcastTitle => $composableBuilder(
      column: $table.podcastTitle, builder: (column) => column);

  GeneratedColumn<String> get podcastPublisher => $composableBuilder(
      column: $table.podcastPublisher, builder: (column) => column);

  GeneratedColumn<DateTime> get pubDate =>
      $composableBuilder(column: $table.pubDate, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => column);

  GeneratedColumn<DateTime> get downloadedAt => $composableBuilder(
      column: $table.downloadedAt, builder: (column) => column);
}

class $$DownloadedEpisodesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DownloadedEpisodesTable,
    DownloadedEpisode,
    $$DownloadedEpisodesTableFilterComposer,
    $$DownloadedEpisodesTableOrderingComposer,
    $$DownloadedEpisodesTableAnnotationComposer,
    $$DownloadedEpisodesTableCreateCompanionBuilder,
    $$DownloadedEpisodesTableUpdateCompanionBuilder,
    (
      DownloadedEpisode,
      BaseReferences<_$AppDatabase, $DownloadedEpisodesTable, DownloadedEpisode>
    ),
    DownloadedEpisode,
    PrefetchHooks Function()> {
  $$DownloadedEpisodesTableTableManager(
      _$AppDatabase db, $DownloadedEpisodesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadedEpisodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadedEpisodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadedEpisodesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> guid = const Value.absent(),
            Value<String> feedId = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String> streamUrl = const Value.absent(),
            Value<String> imageUrl = const Value.absent(),
            Value<String> podcastTitle = const Value.absent(),
            Value<String> podcastPublisher = const Value.absent(),
            Value<DateTime> pubDate = const Value.absent(),
            Value<int> durationMs = const Value.absent(),
            Value<DateTime> downloadedAt = const Value.absent(),
          }) =>
              DownloadedEpisodesCompanion(
            id: id,
            guid: guid,
            feedId: feedId,
            title: title,
            description: description,
            streamUrl: streamUrl,
            imageUrl: imageUrl,
            podcastTitle: podcastTitle,
            podcastPublisher: podcastPublisher,
            pubDate: pubDate,
            durationMs: durationMs,
            downloadedAt: downloadedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String guid,
            required String feedId,
            required String title,
            required String description,
            required String streamUrl,
            required String imageUrl,
            required String podcastTitle,
            required String podcastPublisher,
            required DateTime pubDate,
            required int durationMs,
            required DateTime downloadedAt,
          }) =>
              DownloadedEpisodesCompanion.insert(
            id: id,
            guid: guid,
            feedId: feedId,
            title: title,
            description: description,
            streamUrl: streamUrl,
            imageUrl: imageUrl,
            podcastTitle: podcastTitle,
            podcastPublisher: podcastPublisher,
            pubDate: pubDate,
            durationMs: durationMs,
            downloadedAt: downloadedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$DownloadedEpisodesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DownloadedEpisodesTable,
    DownloadedEpisode,
    $$DownloadedEpisodesTableFilterComposer,
    $$DownloadedEpisodesTableOrderingComposer,
    $$DownloadedEpisodesTableAnnotationComposer,
    $$DownloadedEpisodesTableCreateCompanionBuilder,
    $$DownloadedEpisodesTableUpdateCompanionBuilder,
    (
      DownloadedEpisode,
      BaseReferences<_$AppDatabase, $DownloadedEpisodesTable, DownloadedEpisode>
    ),
    DownloadedEpisode,
    PrefetchHooks Function()>;
typedef $$PlaysTableCreateCompanionBuilder = PlaysCompanion Function({
  Value<int> id,
  required String jellyfinId,
  required DateTime playedAt,
  Value<bool> skipped,
});
typedef $$PlaysTableUpdateCompanionBuilder = PlaysCompanion Function({
  Value<int> id,
  Value<String> jellyfinId,
  Value<DateTime> playedAt,
  Value<bool> skipped,
});

class $$PlaysTableFilterComposer extends Composer<_$AppDatabase, $PlaysTable> {
  $$PlaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get playedAt => $composableBuilder(
      column: $table.playedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get skipped => $composableBuilder(
      column: $table.skipped, builder: (column) => ColumnFilters(column));
}

class $$PlaysTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaysTable> {
  $$PlaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get playedAt => $composableBuilder(
      column: $table.playedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get skipped => $composableBuilder(
      column: $table.skipped, builder: (column) => ColumnOrderings(column));
}

class $$PlaysTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaysTable> {
  $$PlaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jellyfinId => $composableBuilder(
      column: $table.jellyfinId, builder: (column) => column);

  GeneratedColumn<DateTime> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<bool> get skipped =>
      $composableBuilder(column: $table.skipped, builder: (column) => column);
}

class $$PlaysTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlaysTable,
    Play,
    $$PlaysTableFilterComposer,
    $$PlaysTableOrderingComposer,
    $$PlaysTableAnnotationComposer,
    $$PlaysTableCreateCompanionBuilder,
    $$PlaysTableUpdateCompanionBuilder,
    (Play, BaseReferences<_$AppDatabase, $PlaysTable, Play>),
    Play,
    PrefetchHooks Function()> {
  $$PlaysTableTableManager(_$AppDatabase db, $PlaysTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> jellyfinId = const Value.absent(),
            Value<DateTime> playedAt = const Value.absent(),
            Value<bool> skipped = const Value.absent(),
          }) =>
              PlaysCompanion(
            id: id,
            jellyfinId: jellyfinId,
            playedAt: playedAt,
            skipped: skipped,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String jellyfinId,
            required DateTime playedAt,
            Value<bool> skipped = const Value.absent(),
          }) =>
              PlaysCompanion.insert(
            id: id,
            jellyfinId: jellyfinId,
            playedAt: playedAt,
            skipped: skipped,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PlaysTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlaysTable,
    Play,
    $$PlaysTableFilterComposer,
    $$PlaysTableOrderingComposer,
    $$PlaysTableAnnotationComposer,
    $$PlaysTableCreateCompanionBuilder,
    $$PlaysTableUpdateCompanionBuilder,
    (Play, BaseReferences<_$AppDatabase, $PlaysTable, Play>),
    Play,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedTracksTableTableManager get cachedTracks =>
      $$CachedTracksTableTableManager(_db, _db.cachedTracks);
  $$PlaybackRecordsTableTableManager get playbackRecords =>
      $$PlaybackRecordsTableTableManager(_db, _db.playbackRecords);
  $$LocalPlaylistsTableTableManager get localPlaylists =>
      $$LocalPlaylistsTableTableManager(_db, _db.localPlaylists);
  $$ServerConfigsTableTableManager get serverConfigs =>
      $$ServerConfigsTableTableManager(_db, _db.serverConfigs);
  $$LocalTracksTableTableManager get localTracks =>
      $$LocalTracksTableTableManager(_db, _db.localTracks);
  $$PendingChangesTableTableManager get pendingChanges =>
      $$PendingChangesTableTableManager(_db, _db.pendingChanges);
  $$DownloadedEpisodesTableTableManager get downloadedEpisodes =>
      $$DownloadedEpisodesTableTableManager(_db, _db.downloadedEpisodes);
  $$PlaysTableTableManager get plays =>
      $$PlaysTableTableManager(_db, _db.plays);
}
