// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $RoundsTable extends Rounds with TableInfo<$RoundsTable, RoundRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoundsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _courseNameMeta = const VerificationMeta(
    'courseName',
  );
  @override
  late final GeneratedColumn<String> courseName = GeneratedColumn<String>(
    'course_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedMeta = const VerificationMeta(
    'finished',
  );
  @override
  late final GeneratedColumn<bool> finished = GeneratedColumn<bool>(
    'finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("finished" IN (0, 1))',
    ),
  );
  static const VerificationMeta _currentHoleMeta = const VerificationMeta(
    'currentHole',
  );
  @override
  late final GeneratedColumn<int> currentHole = GeneratedColumn<int>(
    'current_hole',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _courseKeyMeta = const VerificationMeta(
    'courseKey',
  );
  @override
  late final GeneratedColumn<String> courseKey = GeneratedColumn<String>(
    'course_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _layoutNameMeta = const VerificationMeta(
    'layoutName',
  );
  @override
  late final GeneratedColumn<String> layoutName = GeneratedColumn<String>(
    'layout_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fromTrackerMeta = const VerificationMeta(
    'fromTracker',
  );
  @override
  late final GeneratedColumn<bool> fromTracker = GeneratedColumn<bool>(
    'from_tracker',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("from_tracker" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    courseName,
    date,
    finished,
    currentHole,
    courseKey,
    layoutName,
    fromTracker,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rounds';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoundRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('course_name')) {
      context.handle(
        _courseNameMeta,
        courseName.isAcceptableOrUnknown(data['course_name']!, _courseNameMeta),
      );
    } else if (isInserting) {
      context.missing(_courseNameMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('finished')) {
      context.handle(
        _finishedMeta,
        finished.isAcceptableOrUnknown(data['finished']!, _finishedMeta),
      );
    } else if (isInserting) {
      context.missing(_finishedMeta);
    }
    if (data.containsKey('current_hole')) {
      context.handle(
        _currentHoleMeta,
        currentHole.isAcceptableOrUnknown(
          data['current_hole']!,
          _currentHoleMeta,
        ),
      );
    }
    if (data.containsKey('course_key')) {
      context.handle(
        _courseKeyMeta,
        courseKey.isAcceptableOrUnknown(data['course_key']!, _courseKeyMeta),
      );
    }
    if (data.containsKey('layout_name')) {
      context.handle(
        _layoutNameMeta,
        layoutName.isAcceptableOrUnknown(data['layout_name']!, _layoutNameMeta),
      );
    }
    if (data.containsKey('from_tracker')) {
      context.handle(
        _fromTrackerMeta,
        fromTracker.isAcceptableOrUnknown(
          data['from_tracker']!,
          _fromTrackerMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RoundRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoundRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      courseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}course_name'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      finished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}finished'],
      )!,
      currentHole: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_hole'],
      )!,
      courseKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}course_key'],
      ),
      layoutName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}layout_name'],
      ),
      fromTracker: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}from_tracker'],
      )!,
    );
  }

  @override
  $RoundsTable createAlias(String alias) {
    return $RoundsTable(attachedDatabase, alias);
  }
}

class RoundRow extends DataClass implements Insertable<RoundRow> {
  final int id;
  final String courseName;
  final DateTime date;
  final bool finished;

  /// Aktuelles Loch (ab 0), nur für pausierte Runden wichtig.
  final int currentHole;

  /// Auf welcher OSM-Anlage und welchem Platz gespielt wurde.
  /// null bei älteren Runden auf dem Demo-Platz.
  final String? courseKey;
  final String? layoutName;

  /// Auf dem ESP-Tracker gespielt und per Bluetooth übernommen.
  final bool fromTracker;
  const RoundRow({
    required this.id,
    required this.courseName,
    required this.date,
    required this.finished,
    required this.currentHole,
    this.courseKey,
    this.layoutName,
    required this.fromTracker,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['course_name'] = Variable<String>(courseName);
    map['date'] = Variable<DateTime>(date);
    map['finished'] = Variable<bool>(finished);
    map['current_hole'] = Variable<int>(currentHole);
    if (!nullToAbsent || courseKey != null) {
      map['course_key'] = Variable<String>(courseKey);
    }
    if (!nullToAbsent || layoutName != null) {
      map['layout_name'] = Variable<String>(layoutName);
    }
    map['from_tracker'] = Variable<bool>(fromTracker);
    return map;
  }

  RoundsCompanion toCompanion(bool nullToAbsent) {
    return RoundsCompanion(
      id: Value(id),
      courseName: Value(courseName),
      date: Value(date),
      finished: Value(finished),
      currentHole: Value(currentHole),
      courseKey: courseKey == null && nullToAbsent
          ? const Value.absent()
          : Value(courseKey),
      layoutName: layoutName == null && nullToAbsent
          ? const Value.absent()
          : Value(layoutName),
      fromTracker: Value(fromTracker),
    );
  }

  factory RoundRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoundRow(
      id: serializer.fromJson<int>(json['id']),
      courseName: serializer.fromJson<String>(json['courseName']),
      date: serializer.fromJson<DateTime>(json['date']),
      finished: serializer.fromJson<bool>(json['finished']),
      currentHole: serializer.fromJson<int>(json['currentHole']),
      courseKey: serializer.fromJson<String?>(json['courseKey']),
      layoutName: serializer.fromJson<String?>(json['layoutName']),
      fromTracker: serializer.fromJson<bool>(json['fromTracker']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'courseName': serializer.toJson<String>(courseName),
      'date': serializer.toJson<DateTime>(date),
      'finished': serializer.toJson<bool>(finished),
      'currentHole': serializer.toJson<int>(currentHole),
      'courseKey': serializer.toJson<String?>(courseKey),
      'layoutName': serializer.toJson<String?>(layoutName),
      'fromTracker': serializer.toJson<bool>(fromTracker),
    };
  }

  RoundRow copyWith({
    int? id,
    String? courseName,
    DateTime? date,
    bool? finished,
    int? currentHole,
    Value<String?> courseKey = const Value.absent(),
    Value<String?> layoutName = const Value.absent(),
    bool? fromTracker,
  }) => RoundRow(
    id: id ?? this.id,
    courseName: courseName ?? this.courseName,
    date: date ?? this.date,
    finished: finished ?? this.finished,
    currentHole: currentHole ?? this.currentHole,
    courseKey: courseKey.present ? courseKey.value : this.courseKey,
    layoutName: layoutName.present ? layoutName.value : this.layoutName,
    fromTracker: fromTracker ?? this.fromTracker,
  );
  RoundRow copyWithCompanion(RoundsCompanion data) {
    return RoundRow(
      id: data.id.present ? data.id.value : this.id,
      courseName: data.courseName.present
          ? data.courseName.value
          : this.courseName,
      date: data.date.present ? data.date.value : this.date,
      finished: data.finished.present ? data.finished.value : this.finished,
      currentHole: data.currentHole.present
          ? data.currentHole.value
          : this.currentHole,
      courseKey: data.courseKey.present ? data.courseKey.value : this.courseKey,
      layoutName: data.layoutName.present
          ? data.layoutName.value
          : this.layoutName,
      fromTracker: data.fromTracker.present
          ? data.fromTracker.value
          : this.fromTracker,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoundRow(')
          ..write('id: $id, ')
          ..write('courseName: $courseName, ')
          ..write('date: $date, ')
          ..write('finished: $finished, ')
          ..write('currentHole: $currentHole, ')
          ..write('courseKey: $courseKey, ')
          ..write('layoutName: $layoutName, ')
          ..write('fromTracker: $fromTracker')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    courseName,
    date,
    finished,
    currentHole,
    courseKey,
    layoutName,
    fromTracker,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoundRow &&
          other.id == this.id &&
          other.courseName == this.courseName &&
          other.date == this.date &&
          other.finished == this.finished &&
          other.currentHole == this.currentHole &&
          other.courseKey == this.courseKey &&
          other.layoutName == this.layoutName &&
          other.fromTracker == this.fromTracker);
}

class RoundsCompanion extends UpdateCompanion<RoundRow> {
  final Value<int> id;
  final Value<String> courseName;
  final Value<DateTime> date;
  final Value<bool> finished;
  final Value<int> currentHole;
  final Value<String?> courseKey;
  final Value<String?> layoutName;
  final Value<bool> fromTracker;
  const RoundsCompanion({
    this.id = const Value.absent(),
    this.courseName = const Value.absent(),
    this.date = const Value.absent(),
    this.finished = const Value.absent(),
    this.currentHole = const Value.absent(),
    this.courseKey = const Value.absent(),
    this.layoutName = const Value.absent(),
    this.fromTracker = const Value.absent(),
  });
  RoundsCompanion.insert({
    this.id = const Value.absent(),
    required String courseName,
    required DateTime date,
    required bool finished,
    this.currentHole = const Value.absent(),
    this.courseKey = const Value.absent(),
    this.layoutName = const Value.absent(),
    this.fromTracker = const Value.absent(),
  }) : courseName = Value(courseName),
       date = Value(date),
       finished = Value(finished);
  static Insertable<RoundRow> custom({
    Expression<int>? id,
    Expression<String>? courseName,
    Expression<DateTime>? date,
    Expression<bool>? finished,
    Expression<int>? currentHole,
    Expression<String>? courseKey,
    Expression<String>? layoutName,
    Expression<bool>? fromTracker,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (courseName != null) 'course_name': courseName,
      if (date != null) 'date': date,
      if (finished != null) 'finished': finished,
      if (currentHole != null) 'current_hole': currentHole,
      if (courseKey != null) 'course_key': courseKey,
      if (layoutName != null) 'layout_name': layoutName,
      if (fromTracker != null) 'from_tracker': fromTracker,
    });
  }

  RoundsCompanion copyWith({
    Value<int>? id,
    Value<String>? courseName,
    Value<DateTime>? date,
    Value<bool>? finished,
    Value<int>? currentHole,
    Value<String?>? courseKey,
    Value<String?>? layoutName,
    Value<bool>? fromTracker,
  }) {
    return RoundsCompanion(
      id: id ?? this.id,
      courseName: courseName ?? this.courseName,
      date: date ?? this.date,
      finished: finished ?? this.finished,
      currentHole: currentHole ?? this.currentHole,
      courseKey: courseKey ?? this.courseKey,
      layoutName: layoutName ?? this.layoutName,
      fromTracker: fromTracker ?? this.fromTracker,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (courseName.present) {
      map['course_name'] = Variable<String>(courseName.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (finished.present) {
      map['finished'] = Variable<bool>(finished.value);
    }
    if (currentHole.present) {
      map['current_hole'] = Variable<int>(currentHole.value);
    }
    if (courseKey.present) {
      map['course_key'] = Variable<String>(courseKey.value);
    }
    if (layoutName.present) {
      map['layout_name'] = Variable<String>(layoutName.value);
    }
    if (fromTracker.present) {
      map['from_tracker'] = Variable<bool>(fromTracker.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoundsCompanion(')
          ..write('id: $id, ')
          ..write('courseName: $courseName, ')
          ..write('date: $date, ')
          ..write('finished: $finished, ')
          ..write('currentHole: $currentHole, ')
          ..write('courseKey: $courseKey, ')
          ..write('layoutName: $layoutName, ')
          ..write('fromTracker: $fromTracker')
          ..write(')'))
        .toString();
  }
}

class $HolesTable extends Holes with TableInfo<$HolesTable, HoleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HolesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _roundIdMeta = const VerificationMeta(
    'roundId',
  );
  @override
  late final GeneratedColumn<int> roundId = GeneratedColumn<int>(
    'round_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES rounds (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parMeta = const VerificationMeta('par');
  @override
  late final GeneratedColumn<int> par = GeneratedColumn<int>(
    'par',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lengthMetersMeta = const VerificationMeta(
    'lengthMeters',
  );
  @override
  late final GeneratedColumn<int> lengthMeters = GeneratedColumn<int>(
    'length_meters',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _strokesMeta = const VerificationMeta(
    'strokes',
  );
  @override
  late final GeneratedColumn<int> strokes = GeneratedColumn<int>(
    'strokes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _puttsMeta = const VerificationMeta('putts');
  @override
  late final GeneratedColumn<int> putts = GeneratedColumn<int>(
    'putts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Fairway?, String> fairway =
      GeneratedColumn<String>(
        'fairway',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Fairway?>($HolesTable.$converterfairwayn);
  static const VerificationMeta _pickedUpMeta = const VerificationMeta(
    'pickedUp',
  );
  @override
  late final GeneratedColumn<bool> pickedUp = GeneratedColumn<bool>(
    'picked_up',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("picked_up" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _holedOutMeta = const VerificationMeta(
    'holedOut',
  );
  @override
  late final GeneratedColumn<bool> holedOut = GeneratedColumn<bool>(
    'holed_out',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("holed_out" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _manualStrokesMeta = const VerificationMeta(
    'manualStrokes',
  );
  @override
  late final GeneratedColumn<int> manualStrokes = GeneratedColumn<int>(
    'manual_strokes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    roundId,
    number,
    par,
    lengthMeters,
    strokes,
    putts,
    fairway,
    pickedUp,
    holedOut,
    manualStrokes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'holes';
  @override
  VerificationContext validateIntegrity(
    Insertable<HoleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('round_id')) {
      context.handle(
        _roundIdMeta,
        roundId.isAcceptableOrUnknown(data['round_id']!, _roundIdMeta),
      );
    } else if (isInserting) {
      context.missing(_roundIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('par')) {
      context.handle(
        _parMeta,
        par.isAcceptableOrUnknown(data['par']!, _parMeta),
      );
    } else if (isInserting) {
      context.missing(_parMeta);
    }
    if (data.containsKey('length_meters')) {
      context.handle(
        _lengthMetersMeta,
        lengthMeters.isAcceptableOrUnknown(
          data['length_meters']!,
          _lengthMetersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lengthMetersMeta);
    }
    if (data.containsKey('strokes')) {
      context.handle(
        _strokesMeta,
        strokes.isAcceptableOrUnknown(data['strokes']!, _strokesMeta),
      );
    } else if (isInserting) {
      context.missing(_strokesMeta);
    }
    if (data.containsKey('putts')) {
      context.handle(
        _puttsMeta,
        putts.isAcceptableOrUnknown(data['putts']!, _puttsMeta),
      );
    } else if (isInserting) {
      context.missing(_puttsMeta);
    }
    if (data.containsKey('picked_up')) {
      context.handle(
        _pickedUpMeta,
        pickedUp.isAcceptableOrUnknown(data['picked_up']!, _pickedUpMeta),
      );
    }
    if (data.containsKey('holed_out')) {
      context.handle(
        _holedOutMeta,
        holedOut.isAcceptableOrUnknown(data['holed_out']!, _holedOutMeta),
      );
    }
    if (data.containsKey('manual_strokes')) {
      context.handle(
        _manualStrokesMeta,
        manualStrokes.isAcceptableOrUnknown(
          data['manual_strokes']!,
          _manualStrokesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HoleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HoleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      roundId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}round_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      par: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}par'],
      )!,
      lengthMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}length_meters'],
      )!,
      strokes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}strokes'],
      )!,
      putts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}putts'],
      )!,
      fairway: $HolesTable.$converterfairwayn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}fairway'],
        ),
      ),
      pickedUp: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}picked_up'],
      )!,
      holedOut: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}holed_out'],
      )!,
      manualStrokes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}manual_strokes'],
      ),
    );
  }

  @override
  $HolesTable createAlias(String alias) {
    return $HolesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Fairway, String, String> $converterfairway =
      const EnumNameConverter<Fairway>(Fairway.values);
  static JsonTypeConverter2<Fairway?, String?, String?> $converterfairwayn =
      JsonTypeConverter2.asNullable($converterfairway);
}

class HoleRow extends DataClass implements Insertable<HoleRow> {
  final int id;

  /// Verweis auf die Runde. `cascade`: Wird die Runde gelöscht,
  /// verschwinden ihre Löcher automatisch mit.
  final int roundId;
  final int number;
  final int par;
  final int lengthMeters;
  final int strokes;
  final int putts;

  /// Als Text gespeichert ("left", "hit", "right"). Text statt Zahl, damit
  /// ein späteres Umsortieren des Enums keine alten Daten verfälscht.
  final Fairway? fairway;

  /// Seit Version 12: aufgehoben, eingelocht ohne Kartenschlag aufs Grün,
  /// Schläge der Scorecard vor dem ersten Kartenschlag (siehe HoleScore).
  final bool pickedUp;
  final bool holedOut;
  final int? manualStrokes;
  const HoleRow({
    required this.id,
    required this.roundId,
    required this.number,
    required this.par,
    required this.lengthMeters,
    required this.strokes,
    required this.putts,
    this.fairway,
    required this.pickedUp,
    required this.holedOut,
    this.manualStrokes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['round_id'] = Variable<int>(roundId);
    map['number'] = Variable<int>(number);
    map['par'] = Variable<int>(par);
    map['length_meters'] = Variable<int>(lengthMeters);
    map['strokes'] = Variable<int>(strokes);
    map['putts'] = Variable<int>(putts);
    if (!nullToAbsent || fairway != null) {
      map['fairway'] = Variable<String>(
        $HolesTable.$converterfairwayn.toSql(fairway),
      );
    }
    map['picked_up'] = Variable<bool>(pickedUp);
    map['holed_out'] = Variable<bool>(holedOut);
    if (!nullToAbsent || manualStrokes != null) {
      map['manual_strokes'] = Variable<int>(manualStrokes);
    }
    return map;
  }

  HolesCompanion toCompanion(bool nullToAbsent) {
    return HolesCompanion(
      id: Value(id),
      roundId: Value(roundId),
      number: Value(number),
      par: Value(par),
      lengthMeters: Value(lengthMeters),
      strokes: Value(strokes),
      putts: Value(putts),
      fairway: fairway == null && nullToAbsent
          ? const Value.absent()
          : Value(fairway),
      pickedUp: Value(pickedUp),
      holedOut: Value(holedOut),
      manualStrokes: manualStrokes == null && nullToAbsent
          ? const Value.absent()
          : Value(manualStrokes),
    );
  }

  factory HoleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HoleRow(
      id: serializer.fromJson<int>(json['id']),
      roundId: serializer.fromJson<int>(json['roundId']),
      number: serializer.fromJson<int>(json['number']),
      par: serializer.fromJson<int>(json['par']),
      lengthMeters: serializer.fromJson<int>(json['lengthMeters']),
      strokes: serializer.fromJson<int>(json['strokes']),
      putts: serializer.fromJson<int>(json['putts']),
      fairway: $HolesTable.$converterfairwayn.fromJson(
        serializer.fromJson<String?>(json['fairway']),
      ),
      pickedUp: serializer.fromJson<bool>(json['pickedUp']),
      holedOut: serializer.fromJson<bool>(json['holedOut']),
      manualStrokes: serializer.fromJson<int?>(json['manualStrokes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'roundId': serializer.toJson<int>(roundId),
      'number': serializer.toJson<int>(number),
      'par': serializer.toJson<int>(par),
      'lengthMeters': serializer.toJson<int>(lengthMeters),
      'strokes': serializer.toJson<int>(strokes),
      'putts': serializer.toJson<int>(putts),
      'fairway': serializer.toJson<String?>(
        $HolesTable.$converterfairwayn.toJson(fairway),
      ),
      'pickedUp': serializer.toJson<bool>(pickedUp),
      'holedOut': serializer.toJson<bool>(holedOut),
      'manualStrokes': serializer.toJson<int?>(manualStrokes),
    };
  }

  HoleRow copyWith({
    int? id,
    int? roundId,
    int? number,
    int? par,
    int? lengthMeters,
    int? strokes,
    int? putts,
    Value<Fairway?> fairway = const Value.absent(),
    bool? pickedUp,
    bool? holedOut,
    Value<int?> manualStrokes = const Value.absent(),
  }) => HoleRow(
    id: id ?? this.id,
    roundId: roundId ?? this.roundId,
    number: number ?? this.number,
    par: par ?? this.par,
    lengthMeters: lengthMeters ?? this.lengthMeters,
    strokes: strokes ?? this.strokes,
    putts: putts ?? this.putts,
    fairway: fairway.present ? fairway.value : this.fairway,
    pickedUp: pickedUp ?? this.pickedUp,
    holedOut: holedOut ?? this.holedOut,
    manualStrokes: manualStrokes.present
        ? manualStrokes.value
        : this.manualStrokes,
  );
  HoleRow copyWithCompanion(HolesCompanion data) {
    return HoleRow(
      id: data.id.present ? data.id.value : this.id,
      roundId: data.roundId.present ? data.roundId.value : this.roundId,
      number: data.number.present ? data.number.value : this.number,
      par: data.par.present ? data.par.value : this.par,
      lengthMeters: data.lengthMeters.present
          ? data.lengthMeters.value
          : this.lengthMeters,
      strokes: data.strokes.present ? data.strokes.value : this.strokes,
      putts: data.putts.present ? data.putts.value : this.putts,
      fairway: data.fairway.present ? data.fairway.value : this.fairway,
      pickedUp: data.pickedUp.present ? data.pickedUp.value : this.pickedUp,
      holedOut: data.holedOut.present ? data.holedOut.value : this.holedOut,
      manualStrokes: data.manualStrokes.present
          ? data.manualStrokes.value
          : this.manualStrokes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HoleRow(')
          ..write('id: $id, ')
          ..write('roundId: $roundId, ')
          ..write('number: $number, ')
          ..write('par: $par, ')
          ..write('lengthMeters: $lengthMeters, ')
          ..write('strokes: $strokes, ')
          ..write('putts: $putts, ')
          ..write('fairway: $fairway, ')
          ..write('pickedUp: $pickedUp, ')
          ..write('holedOut: $holedOut, ')
          ..write('manualStrokes: $manualStrokes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    roundId,
    number,
    par,
    lengthMeters,
    strokes,
    putts,
    fairway,
    pickedUp,
    holedOut,
    manualStrokes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HoleRow &&
          other.id == this.id &&
          other.roundId == this.roundId &&
          other.number == this.number &&
          other.par == this.par &&
          other.lengthMeters == this.lengthMeters &&
          other.strokes == this.strokes &&
          other.putts == this.putts &&
          other.fairway == this.fairway &&
          other.pickedUp == this.pickedUp &&
          other.holedOut == this.holedOut &&
          other.manualStrokes == this.manualStrokes);
}

class HolesCompanion extends UpdateCompanion<HoleRow> {
  final Value<int> id;
  final Value<int> roundId;
  final Value<int> number;
  final Value<int> par;
  final Value<int> lengthMeters;
  final Value<int> strokes;
  final Value<int> putts;
  final Value<Fairway?> fairway;
  final Value<bool> pickedUp;
  final Value<bool> holedOut;
  final Value<int?> manualStrokes;
  const HolesCompanion({
    this.id = const Value.absent(),
    this.roundId = const Value.absent(),
    this.number = const Value.absent(),
    this.par = const Value.absent(),
    this.lengthMeters = const Value.absent(),
    this.strokes = const Value.absent(),
    this.putts = const Value.absent(),
    this.fairway = const Value.absent(),
    this.pickedUp = const Value.absent(),
    this.holedOut = const Value.absent(),
    this.manualStrokes = const Value.absent(),
  });
  HolesCompanion.insert({
    this.id = const Value.absent(),
    required int roundId,
    required int number,
    required int par,
    required int lengthMeters,
    required int strokes,
    required int putts,
    this.fairway = const Value.absent(),
    this.pickedUp = const Value.absent(),
    this.holedOut = const Value.absent(),
    this.manualStrokes = const Value.absent(),
  }) : roundId = Value(roundId),
       number = Value(number),
       par = Value(par),
       lengthMeters = Value(lengthMeters),
       strokes = Value(strokes),
       putts = Value(putts);
  static Insertable<HoleRow> custom({
    Expression<int>? id,
    Expression<int>? roundId,
    Expression<int>? number,
    Expression<int>? par,
    Expression<int>? lengthMeters,
    Expression<int>? strokes,
    Expression<int>? putts,
    Expression<String>? fairway,
    Expression<bool>? pickedUp,
    Expression<bool>? holedOut,
    Expression<int>? manualStrokes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (roundId != null) 'round_id': roundId,
      if (number != null) 'number': number,
      if (par != null) 'par': par,
      if (lengthMeters != null) 'length_meters': lengthMeters,
      if (strokes != null) 'strokes': strokes,
      if (putts != null) 'putts': putts,
      if (fairway != null) 'fairway': fairway,
      if (pickedUp != null) 'picked_up': pickedUp,
      if (holedOut != null) 'holed_out': holedOut,
      if (manualStrokes != null) 'manual_strokes': manualStrokes,
    });
  }

  HolesCompanion copyWith({
    Value<int>? id,
    Value<int>? roundId,
    Value<int>? number,
    Value<int>? par,
    Value<int>? lengthMeters,
    Value<int>? strokes,
    Value<int>? putts,
    Value<Fairway?>? fairway,
    Value<bool>? pickedUp,
    Value<bool>? holedOut,
    Value<int?>? manualStrokes,
  }) {
    return HolesCompanion(
      id: id ?? this.id,
      roundId: roundId ?? this.roundId,
      number: number ?? this.number,
      par: par ?? this.par,
      lengthMeters: lengthMeters ?? this.lengthMeters,
      strokes: strokes ?? this.strokes,
      putts: putts ?? this.putts,
      fairway: fairway ?? this.fairway,
      pickedUp: pickedUp ?? this.pickedUp,
      holedOut: holedOut ?? this.holedOut,
      manualStrokes: manualStrokes ?? this.manualStrokes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (roundId.present) {
      map['round_id'] = Variable<int>(roundId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (par.present) {
      map['par'] = Variable<int>(par.value);
    }
    if (lengthMeters.present) {
      map['length_meters'] = Variable<int>(lengthMeters.value);
    }
    if (strokes.present) {
      map['strokes'] = Variable<int>(strokes.value);
    }
    if (putts.present) {
      map['putts'] = Variable<int>(putts.value);
    }
    if (fairway.present) {
      map['fairway'] = Variable<String>(
        $HolesTable.$converterfairwayn.toSql(fairway.value),
      );
    }
    if (pickedUp.present) {
      map['picked_up'] = Variable<bool>(pickedUp.value);
    }
    if (holedOut.present) {
      map['holed_out'] = Variable<bool>(holedOut.value);
    }
    if (manualStrokes.present) {
      map['manual_strokes'] = Variable<int>(manualStrokes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HolesCompanion(')
          ..write('id: $id, ')
          ..write('roundId: $roundId, ')
          ..write('number: $number, ')
          ..write('par: $par, ')
          ..write('lengthMeters: $lengthMeters, ')
          ..write('strokes: $strokes, ')
          ..write('putts: $putts, ')
          ..write('fairway: $fairway, ')
          ..write('pickedUp: $pickedUp, ')
          ..write('holedOut: $holedOut, ')
          ..write('manualStrokes: $manualStrokes')
          ..write(')'))
        .toString();
  }
}

class $PenaltiesTable extends Penalties
    with TableInfo<$PenaltiesTable, Penalty> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PenaltiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _holeIdMeta = const VerificationMeta('holeId');
  @override
  late final GeneratedColumn<int> holeId = GeneratedColumn<int>(
    'hole_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES holes (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<PenaltyType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PenaltyType>($PenaltiesTable.$convertertype);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, holeId, type, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'penalties';
  @override
  VerificationContext validateIntegrity(
    Insertable<Penalty> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('hole_id')) {
      context.handle(
        _holeIdMeta,
        holeId.isAcceptableOrUnknown(data['hole_id']!, _holeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_holeIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Penalty map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Penalty(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      holeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hole_id'],
      )!,
      type: $PenaltiesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $PenaltiesTable createAlias(String alias) {
    return $PenaltiesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PenaltyType, String, String> $convertertype =
      const EnumNameConverter<PenaltyType>(PenaltyType.values);
}

class Penalty extends DataClass implements Insertable<Penalty> {
  final int id;
  final int holeId;
  final PenaltyType type;

  /// Reihenfolge der Strafschläge auf dem Loch.
  final int position;
  const Penalty({
    required this.id,
    required this.holeId,
    required this.type,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['hole_id'] = Variable<int>(holeId);
    {
      map['type'] = Variable<String>(
        $PenaltiesTable.$convertertype.toSql(type),
      );
    }
    map['position'] = Variable<int>(position);
    return map;
  }

  PenaltiesCompanion toCompanion(bool nullToAbsent) {
    return PenaltiesCompanion(
      id: Value(id),
      holeId: Value(holeId),
      type: Value(type),
      position: Value(position),
    );
  }

  factory Penalty.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Penalty(
      id: serializer.fromJson<int>(json['id']),
      holeId: serializer.fromJson<int>(json['holeId']),
      type: $PenaltiesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'holeId': serializer.toJson<int>(holeId),
      'type': serializer.toJson<String>(
        $PenaltiesTable.$convertertype.toJson(type),
      ),
      'position': serializer.toJson<int>(position),
    };
  }

  Penalty copyWith({int? id, int? holeId, PenaltyType? type, int? position}) =>
      Penalty(
        id: id ?? this.id,
        holeId: holeId ?? this.holeId,
        type: type ?? this.type,
        position: position ?? this.position,
      );
  Penalty copyWithCompanion(PenaltiesCompanion data) {
    return Penalty(
      id: data.id.present ? data.id.value : this.id,
      holeId: data.holeId.present ? data.holeId.value : this.holeId,
      type: data.type.present ? data.type.value : this.type,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Penalty(')
          ..write('id: $id, ')
          ..write('holeId: $holeId, ')
          ..write('type: $type, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, holeId, type, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Penalty &&
          other.id == this.id &&
          other.holeId == this.holeId &&
          other.type == this.type &&
          other.position == this.position);
}

class PenaltiesCompanion extends UpdateCompanion<Penalty> {
  final Value<int> id;
  final Value<int> holeId;
  final Value<PenaltyType> type;
  final Value<int> position;
  const PenaltiesCompanion({
    this.id = const Value.absent(),
    this.holeId = const Value.absent(),
    this.type = const Value.absent(),
    this.position = const Value.absent(),
  });
  PenaltiesCompanion.insert({
    this.id = const Value.absent(),
    required int holeId,
    required PenaltyType type,
    required int position,
  }) : holeId = Value(holeId),
       type = Value(type),
       position = Value(position);
  static Insertable<Penalty> custom({
    Expression<int>? id,
    Expression<int>? holeId,
    Expression<String>? type,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (holeId != null) 'hole_id': holeId,
      if (type != null) 'type': type,
      if (position != null) 'position': position,
    });
  }

  PenaltiesCompanion copyWith({
    Value<int>? id,
    Value<int>? holeId,
    Value<PenaltyType>? type,
    Value<int>? position,
  }) {
    return PenaltiesCompanion(
      id: id ?? this.id,
      holeId: holeId ?? this.holeId,
      type: type ?? this.type,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (holeId.present) {
      map['hole_id'] = Variable<int>(holeId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $PenaltiesTable.$convertertype.toSql(type.value),
      );
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PenaltiesCompanion(')
          ..write('id: $id, ')
          ..write('holeId: $holeId, ')
          ..write('type: $type, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $ShotsTable extends Shots with TableInfo<$ShotsTable, PenaltyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _holeIdMeta = const VerificationMeta('holeId');
  @override
  late final GeneratedColumn<int> holeId = GeneratedColumn<int>(
    'hole_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES holes (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromLatMeta = const VerificationMeta(
    'fromLat',
  );
  @override
  late final GeneratedColumn<double> fromLat = GeneratedColumn<double>(
    'from_lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromLonMeta = const VerificationMeta(
    'fromLon',
  );
  @override
  late final GeneratedColumn<double> fromLon = GeneratedColumn<double>(
    'from_lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toLatMeta = const VerificationMeta('toLat');
  @override
  late final GeneratedColumn<double> toLat = GeneratedColumn<double>(
    'to_lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toLonMeta = const VerificationMeta('toLon');
  @override
  late final GeneratedColumn<double> toLon = GeneratedColumn<double>(
    'to_lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clubMeta = const VerificationMeta('club');
  @override
  late final GeneratedColumn<String> club = GeneratedColumn<String>(
    'club',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onGreenMeta = const VerificationMeta(
    'onGreen',
  );
  @override
  late final GeneratedColumn<bool> onGreen = GeneratedColumn<bool>(
    'on_green',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("on_green" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<PenaltyType?, String> dropFor =
      GeneratedColumn<String>(
        'drop_for',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<PenaltyType?>($ShotsTable.$converterdropForn);
  static const VerificationMeta _dropBackMeta = const VerificationMeta(
    'dropBack',
  );
  @override
  late final GeneratedColumn<bool> dropBack = GeneratedColumn<bool>(
    'drop_back',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("drop_back" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    holeId,
    position,
    fromLat,
    fromLon,
    toLat,
    toLon,
    club,
    onGreen,
    dropFor,
    dropBack,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shots';
  @override
  VerificationContext validateIntegrity(
    Insertable<PenaltyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('hole_id')) {
      context.handle(
        _holeIdMeta,
        holeId.isAcceptableOrUnknown(data['hole_id']!, _holeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_holeIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('from_lat')) {
      context.handle(
        _fromLatMeta,
        fromLat.isAcceptableOrUnknown(data['from_lat']!, _fromLatMeta),
      );
    } else if (isInserting) {
      context.missing(_fromLatMeta);
    }
    if (data.containsKey('from_lon')) {
      context.handle(
        _fromLonMeta,
        fromLon.isAcceptableOrUnknown(data['from_lon']!, _fromLonMeta),
      );
    } else if (isInserting) {
      context.missing(_fromLonMeta);
    }
    if (data.containsKey('to_lat')) {
      context.handle(
        _toLatMeta,
        toLat.isAcceptableOrUnknown(data['to_lat']!, _toLatMeta),
      );
    } else if (isInserting) {
      context.missing(_toLatMeta);
    }
    if (data.containsKey('to_lon')) {
      context.handle(
        _toLonMeta,
        toLon.isAcceptableOrUnknown(data['to_lon']!, _toLonMeta),
      );
    } else if (isInserting) {
      context.missing(_toLonMeta);
    }
    if (data.containsKey('club')) {
      context.handle(
        _clubMeta,
        club.isAcceptableOrUnknown(data['club']!, _clubMeta),
      );
    }
    if (data.containsKey('on_green')) {
      context.handle(
        _onGreenMeta,
        onGreen.isAcceptableOrUnknown(data['on_green']!, _onGreenMeta),
      );
    } else if (isInserting) {
      context.missing(_onGreenMeta);
    }
    if (data.containsKey('drop_back')) {
      context.handle(
        _dropBackMeta,
        dropBack.isAcceptableOrUnknown(data['drop_back']!, _dropBackMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PenaltyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PenaltyRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      holeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hole_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      fromLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}from_lat'],
      )!,
      fromLon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}from_lon'],
      )!,
      toLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}to_lat'],
      )!,
      toLon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}to_lon'],
      )!,
      club: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club'],
      ),
      onGreen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}on_green'],
      )!,
      dropFor: $ShotsTable.$converterdropForn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}drop_for'],
        ),
      ),
      dropBack: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}drop_back'],
      )!,
    );
  }

  @override
  $ShotsTable createAlias(String alias) {
    return $ShotsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PenaltyType, String, String> $converterdropFor =
      const EnumNameConverter<PenaltyType>(PenaltyType.values);
  static JsonTypeConverter2<PenaltyType?, String?, String?> $converterdropForn =
      JsonTypeConverter2.asNullable($converterdropFor);
}

class PenaltyRow extends DataClass implements Insertable<PenaltyRow> {
  final int id;
  final int holeId;
  final int position;
  final double fromLat;
  final double fromLon;
  final double toLat;
  final double toLon;

  /// Schlüssel des Schlägers ([Club.key]), z. B. "iron7" oder "custom:3".
  /// Früher textEnum; in SQLite ist beides einfach TEXT.
  final String? club;
  final bool onGreen;

  /// Drop statt Schlag: Art der Strafe (seit Version 10). "drop" allein
  /// geht nicht als Name, DROP ist ein SQL-Befehl.
  final PenaltyType? dropFor;

  /// Drop an der alten Stelle (seit Version 10).
  final bool dropBack;
  const PenaltyRow({
    required this.id,
    required this.holeId,
    required this.position,
    required this.fromLat,
    required this.fromLon,
    required this.toLat,
    required this.toLon,
    this.club,
    required this.onGreen,
    this.dropFor,
    required this.dropBack,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['hole_id'] = Variable<int>(holeId);
    map['position'] = Variable<int>(position);
    map['from_lat'] = Variable<double>(fromLat);
    map['from_lon'] = Variable<double>(fromLon);
    map['to_lat'] = Variable<double>(toLat);
    map['to_lon'] = Variable<double>(toLon);
    if (!nullToAbsent || club != null) {
      map['club'] = Variable<String>(club);
    }
    map['on_green'] = Variable<bool>(onGreen);
    if (!nullToAbsent || dropFor != null) {
      map['drop_for'] = Variable<String>(
        $ShotsTable.$converterdropForn.toSql(dropFor),
      );
    }
    map['drop_back'] = Variable<bool>(dropBack);
    return map;
  }

  ShotsCompanion toCompanion(bool nullToAbsent) {
    return ShotsCompanion(
      id: Value(id),
      holeId: Value(holeId),
      position: Value(position),
      fromLat: Value(fromLat),
      fromLon: Value(fromLon),
      toLat: Value(toLat),
      toLon: Value(toLon),
      club: club == null && nullToAbsent ? const Value.absent() : Value(club),
      onGreen: Value(onGreen),
      dropFor: dropFor == null && nullToAbsent
          ? const Value.absent()
          : Value(dropFor),
      dropBack: Value(dropBack),
    );
  }

  factory PenaltyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PenaltyRow(
      id: serializer.fromJson<int>(json['id']),
      holeId: serializer.fromJson<int>(json['holeId']),
      position: serializer.fromJson<int>(json['position']),
      fromLat: serializer.fromJson<double>(json['fromLat']),
      fromLon: serializer.fromJson<double>(json['fromLon']),
      toLat: serializer.fromJson<double>(json['toLat']),
      toLon: serializer.fromJson<double>(json['toLon']),
      club: serializer.fromJson<String?>(json['club']),
      onGreen: serializer.fromJson<bool>(json['onGreen']),
      dropFor: $ShotsTable.$converterdropForn.fromJson(
        serializer.fromJson<String?>(json['dropFor']),
      ),
      dropBack: serializer.fromJson<bool>(json['dropBack']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'holeId': serializer.toJson<int>(holeId),
      'position': serializer.toJson<int>(position),
      'fromLat': serializer.toJson<double>(fromLat),
      'fromLon': serializer.toJson<double>(fromLon),
      'toLat': serializer.toJson<double>(toLat),
      'toLon': serializer.toJson<double>(toLon),
      'club': serializer.toJson<String?>(club),
      'onGreen': serializer.toJson<bool>(onGreen),
      'dropFor': serializer.toJson<String?>(
        $ShotsTable.$converterdropForn.toJson(dropFor),
      ),
      'dropBack': serializer.toJson<bool>(dropBack),
    };
  }

  PenaltyRow copyWith({
    int? id,
    int? holeId,
    int? position,
    double? fromLat,
    double? fromLon,
    double? toLat,
    double? toLon,
    Value<String?> club = const Value.absent(),
    bool? onGreen,
    Value<PenaltyType?> dropFor = const Value.absent(),
    bool? dropBack,
  }) => PenaltyRow(
    id: id ?? this.id,
    holeId: holeId ?? this.holeId,
    position: position ?? this.position,
    fromLat: fromLat ?? this.fromLat,
    fromLon: fromLon ?? this.fromLon,
    toLat: toLat ?? this.toLat,
    toLon: toLon ?? this.toLon,
    club: club.present ? club.value : this.club,
    onGreen: onGreen ?? this.onGreen,
    dropFor: dropFor.present ? dropFor.value : this.dropFor,
    dropBack: dropBack ?? this.dropBack,
  );
  PenaltyRow copyWithCompanion(ShotsCompanion data) {
    return PenaltyRow(
      id: data.id.present ? data.id.value : this.id,
      holeId: data.holeId.present ? data.holeId.value : this.holeId,
      position: data.position.present ? data.position.value : this.position,
      fromLat: data.fromLat.present ? data.fromLat.value : this.fromLat,
      fromLon: data.fromLon.present ? data.fromLon.value : this.fromLon,
      toLat: data.toLat.present ? data.toLat.value : this.toLat,
      toLon: data.toLon.present ? data.toLon.value : this.toLon,
      club: data.club.present ? data.club.value : this.club,
      onGreen: data.onGreen.present ? data.onGreen.value : this.onGreen,
      dropFor: data.dropFor.present ? data.dropFor.value : this.dropFor,
      dropBack: data.dropBack.present ? data.dropBack.value : this.dropBack,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PenaltyRow(')
          ..write('id: $id, ')
          ..write('holeId: $holeId, ')
          ..write('position: $position, ')
          ..write('fromLat: $fromLat, ')
          ..write('fromLon: $fromLon, ')
          ..write('toLat: $toLat, ')
          ..write('toLon: $toLon, ')
          ..write('club: $club, ')
          ..write('onGreen: $onGreen, ')
          ..write('dropFor: $dropFor, ')
          ..write('dropBack: $dropBack')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    holeId,
    position,
    fromLat,
    fromLon,
    toLat,
    toLon,
    club,
    onGreen,
    dropFor,
    dropBack,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PenaltyRow &&
          other.id == this.id &&
          other.holeId == this.holeId &&
          other.position == this.position &&
          other.fromLat == this.fromLat &&
          other.fromLon == this.fromLon &&
          other.toLat == this.toLat &&
          other.toLon == this.toLon &&
          other.club == this.club &&
          other.onGreen == this.onGreen &&
          other.dropFor == this.dropFor &&
          other.dropBack == this.dropBack);
}

class ShotsCompanion extends UpdateCompanion<PenaltyRow> {
  final Value<int> id;
  final Value<int> holeId;
  final Value<int> position;
  final Value<double> fromLat;
  final Value<double> fromLon;
  final Value<double> toLat;
  final Value<double> toLon;
  final Value<String?> club;
  final Value<bool> onGreen;
  final Value<PenaltyType?> dropFor;
  final Value<bool> dropBack;
  const ShotsCompanion({
    this.id = const Value.absent(),
    this.holeId = const Value.absent(),
    this.position = const Value.absent(),
    this.fromLat = const Value.absent(),
    this.fromLon = const Value.absent(),
    this.toLat = const Value.absent(),
    this.toLon = const Value.absent(),
    this.club = const Value.absent(),
    this.onGreen = const Value.absent(),
    this.dropFor = const Value.absent(),
    this.dropBack = const Value.absent(),
  });
  ShotsCompanion.insert({
    this.id = const Value.absent(),
    required int holeId,
    required int position,
    required double fromLat,
    required double fromLon,
    required double toLat,
    required double toLon,
    this.club = const Value.absent(),
    required bool onGreen,
    this.dropFor = const Value.absent(),
    this.dropBack = const Value.absent(),
  }) : holeId = Value(holeId),
       position = Value(position),
       fromLat = Value(fromLat),
       fromLon = Value(fromLon),
       toLat = Value(toLat),
       toLon = Value(toLon),
       onGreen = Value(onGreen);
  static Insertable<PenaltyRow> custom({
    Expression<int>? id,
    Expression<int>? holeId,
    Expression<int>? position,
    Expression<double>? fromLat,
    Expression<double>? fromLon,
    Expression<double>? toLat,
    Expression<double>? toLon,
    Expression<String>? club,
    Expression<bool>? onGreen,
    Expression<String>? dropFor,
    Expression<bool>? dropBack,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (holeId != null) 'hole_id': holeId,
      if (position != null) 'position': position,
      if (fromLat != null) 'from_lat': fromLat,
      if (fromLon != null) 'from_lon': fromLon,
      if (toLat != null) 'to_lat': toLat,
      if (toLon != null) 'to_lon': toLon,
      if (club != null) 'club': club,
      if (onGreen != null) 'on_green': onGreen,
      if (dropFor != null) 'drop_for': dropFor,
      if (dropBack != null) 'drop_back': dropBack,
    });
  }

  ShotsCompanion copyWith({
    Value<int>? id,
    Value<int>? holeId,
    Value<int>? position,
    Value<double>? fromLat,
    Value<double>? fromLon,
    Value<double>? toLat,
    Value<double>? toLon,
    Value<String?>? club,
    Value<bool>? onGreen,
    Value<PenaltyType?>? dropFor,
    Value<bool>? dropBack,
  }) {
    return ShotsCompanion(
      id: id ?? this.id,
      holeId: holeId ?? this.holeId,
      position: position ?? this.position,
      fromLat: fromLat ?? this.fromLat,
      fromLon: fromLon ?? this.fromLon,
      toLat: toLat ?? this.toLat,
      toLon: toLon ?? this.toLon,
      club: club ?? this.club,
      onGreen: onGreen ?? this.onGreen,
      dropFor: dropFor ?? this.dropFor,
      dropBack: dropBack ?? this.dropBack,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (holeId.present) {
      map['hole_id'] = Variable<int>(holeId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (fromLat.present) {
      map['from_lat'] = Variable<double>(fromLat.value);
    }
    if (fromLon.present) {
      map['from_lon'] = Variable<double>(fromLon.value);
    }
    if (toLat.present) {
      map['to_lat'] = Variable<double>(toLat.value);
    }
    if (toLon.present) {
      map['to_lon'] = Variable<double>(toLon.value);
    }
    if (club.present) {
      map['club'] = Variable<String>(club.value);
    }
    if (onGreen.present) {
      map['on_green'] = Variable<bool>(onGreen.value);
    }
    if (dropFor.present) {
      map['drop_for'] = Variable<String>(
        $ShotsTable.$converterdropForn.toSql(dropFor.value),
      );
    }
    if (dropBack.present) {
      map['drop_back'] = Variable<bool>(dropBack.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShotsCompanion(')
          ..write('id: $id, ')
          ..write('holeId: $holeId, ')
          ..write('position: $position, ')
          ..write('fromLat: $fromLat, ')
          ..write('fromLon: $fromLon, ')
          ..write('toLat: $toLat, ')
          ..write('toLon: $toLon, ')
          ..write('club: $club, ')
          ..write('onGreen: $onGreen, ')
          ..write('dropFor: $dropFor, ')
          ..write('dropBack: $dropBack')
          ..write(')'))
        .toString();
  }
}

class $ProfilesTable extends Profiles
    with TableInfo<$ProfilesTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _handicapMeta = const VerificationMeta(
    'handicap',
  );
  @override
  late final GeneratedColumn<double> handicap = GeneratedColumn<double>(
    'handicap',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, handicap];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('handicap')) {
      context.handle(
        _handicapMeta,
        handicap.isAcceptableOrUnknown(data['handicap']!, _handicapMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      handicap: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}handicap'],
      ),
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final int id;
  final String name;

  /// null = noch kein Handicap.
  final double? handicap;
  const ProfileRow({required this.id, required this.name, this.handicap});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || handicap != null) {
      map['handicap'] = Variable<double>(handicap);
    }
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      name: Value(name),
      handicap: handicap == null && nullToAbsent
          ? const Value.absent()
          : Value(handicap),
    );
  }

  factory ProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      handicap: serializer.fromJson<double?>(json['handicap']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'handicap': serializer.toJson<double?>(handicap),
    };
  }

  ProfileRow copyWith({
    int? id,
    String? name,
    Value<double?> handicap = const Value.absent(),
  }) => ProfileRow(
    id: id ?? this.id,
    name: name ?? this.name,
    handicap: handicap.present ? handicap.value : this.handicap,
  );
  ProfileRow copyWithCompanion(ProfilesCompanion data) {
    return ProfileRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      handicap: data.handicap.present ? data.handicap.value : this.handicap,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('handicap: $handicap')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, handicap);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.handicap == this.handicap);
}

class ProfilesCompanion extends UpdateCompanion<ProfileRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<double?> handicap;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.handicap = const Value.absent(),
  });
  ProfilesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.handicap = const Value.absent(),
  }) : name = Value(name);
  static Insertable<ProfileRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<double>? handicap,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (handicap != null) 'handicap': handicap,
    });
  }

  ProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<double?>? handicap,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      handicap: handicap ?? this.handicap,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (handicap.present) {
      map['handicap'] = Variable<double>(handicap.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('handicap: $handicap')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, SettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DistanceUnit, String>
  distanceUnit = GeneratedColumn<String>(
    'distance_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<DistanceUnit>($AppSettingsTable.$converterdistanceUnit);
  static const VerificationMeta _startWithMapMeta = const VerificationMeta(
    'startWithMap',
  );
  @override
  late final GeneratedColumn<bool> startWithMap = GeneratedColumn<bool>(
    'start_with_map',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("start_with_map" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _aerialMeta = const VerificationMeta('aerial');
  @override
  late final GeneratedColumn<bool> aerial = GeneratedColumn<bool>(
    'aerial',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("aerial" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nineHolesMeta = const VerificationMeta(
    'nineHoles',
  );
  @override
  late final GeneratedColumn<bool> nineHoles = GeneratedColumn<bool>(
    'nine_holes',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("nine_holes" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _animationsMeta = const VerificationMeta(
    'animations',
  );
  @override
  late final GeneratedColumn<bool> animations = GeneratedColumn<bool>(
    'animations',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("animations" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    distanceUnit,
    startWithMap,
    aerial,
    nineHoles,
    animations,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('start_with_map')) {
      context.handle(
        _startWithMapMeta,
        startWithMap.isAcceptableOrUnknown(
          data['start_with_map']!,
          _startWithMapMeta,
        ),
      );
    }
    if (data.containsKey('aerial')) {
      context.handle(
        _aerialMeta,
        aerial.isAcceptableOrUnknown(data['aerial']!, _aerialMeta),
      );
    }
    if (data.containsKey('nine_holes')) {
      context.handle(
        _nineHolesMeta,
        nineHoles.isAcceptableOrUnknown(data['nine_holes']!, _nineHolesMeta),
      );
    }
    if (data.containsKey('animations')) {
      context.handle(
        _animationsMeta,
        animations.isAcceptableOrUnknown(data['animations']!, _animationsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      distanceUnit: $AppSettingsTable.$converterdistanceUnit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}distance_unit'],
        )!,
      ),
      startWithMap: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}start_with_map'],
      )!,
      aerial: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}aerial'],
      )!,
      nineHoles: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}nine_holes'],
      )!,
      animations: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}animations'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DistanceUnit, String, String>
  $converterdistanceUnit = const EnumNameConverter<DistanceUnit>(
    DistanceUnit.values,
  );
}

class SettingsRow extends DataClass implements Insertable<SettingsRow> {
  final int id;

  /// "meters" oder "yards".
  final DistanceUnit distanceUnit;

  /// Runde mit der Karte öffnen (seit Version 8).
  final bool startWithMap;

  /// Luftbild statt gezeichneter Karte (seit Version 9).
  final bool aerial;

  /// 9 Löcher vorwählen (seit Version 11).
  final bool nineHoles;

  /// Animationen an (seit Version 11).
  final bool animations;
  const SettingsRow({
    required this.id,
    required this.distanceUnit,
    required this.startWithMap,
    required this.aerial,
    required this.nineHoles,
    required this.animations,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['distance_unit'] = Variable<String>(
        $AppSettingsTable.$converterdistanceUnit.toSql(distanceUnit),
      );
    }
    map['start_with_map'] = Variable<bool>(startWithMap);
    map['aerial'] = Variable<bool>(aerial);
    map['nine_holes'] = Variable<bool>(nineHoles);
    map['animations'] = Variable<bool>(animations);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      distanceUnit: Value(distanceUnit),
      startWithMap: Value(startWithMap),
      aerial: Value(aerial),
      nineHoles: Value(nineHoles),
      animations: Value(animations),
    );
  }

  factory SettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsRow(
      id: serializer.fromJson<int>(json['id']),
      distanceUnit: $AppSettingsTable.$converterdistanceUnit.fromJson(
        serializer.fromJson<String>(json['distanceUnit']),
      ),
      startWithMap: serializer.fromJson<bool>(json['startWithMap']),
      aerial: serializer.fromJson<bool>(json['aerial']),
      nineHoles: serializer.fromJson<bool>(json['nineHoles']),
      animations: serializer.fromJson<bool>(json['animations']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'distanceUnit': serializer.toJson<String>(
        $AppSettingsTable.$converterdistanceUnit.toJson(distanceUnit),
      ),
      'startWithMap': serializer.toJson<bool>(startWithMap),
      'aerial': serializer.toJson<bool>(aerial),
      'nineHoles': serializer.toJson<bool>(nineHoles),
      'animations': serializer.toJson<bool>(animations),
    };
  }

  SettingsRow copyWith({
    int? id,
    DistanceUnit? distanceUnit,
    bool? startWithMap,
    bool? aerial,
    bool? nineHoles,
    bool? animations,
  }) => SettingsRow(
    id: id ?? this.id,
    distanceUnit: distanceUnit ?? this.distanceUnit,
    startWithMap: startWithMap ?? this.startWithMap,
    aerial: aerial ?? this.aerial,
    nineHoles: nineHoles ?? this.nineHoles,
    animations: animations ?? this.animations,
  );
  SettingsRow copyWithCompanion(AppSettingsCompanion data) {
    return SettingsRow(
      id: data.id.present ? data.id.value : this.id,
      distanceUnit: data.distanceUnit.present
          ? data.distanceUnit.value
          : this.distanceUnit,
      startWithMap: data.startWithMap.present
          ? data.startWithMap.value
          : this.startWithMap,
      aerial: data.aerial.present ? data.aerial.value : this.aerial,
      nineHoles: data.nineHoles.present ? data.nineHoles.value : this.nineHoles,
      animations: data.animations.present
          ? data.animations.value
          : this.animations,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsRow(')
          ..write('id: $id, ')
          ..write('distanceUnit: $distanceUnit, ')
          ..write('startWithMap: $startWithMap, ')
          ..write('aerial: $aerial, ')
          ..write('nineHoles: $nineHoles, ')
          ..write('animations: $animations')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    distanceUnit,
    startWithMap,
    aerial,
    nineHoles,
    animations,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsRow &&
          other.id == this.id &&
          other.distanceUnit == this.distanceUnit &&
          other.startWithMap == this.startWithMap &&
          other.aerial == this.aerial &&
          other.nineHoles == this.nineHoles &&
          other.animations == this.animations);
}

class AppSettingsCompanion extends UpdateCompanion<SettingsRow> {
  final Value<int> id;
  final Value<DistanceUnit> distanceUnit;
  final Value<bool> startWithMap;
  final Value<bool> aerial;
  final Value<bool> nineHoles;
  final Value<bool> animations;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.distanceUnit = const Value.absent(),
    this.startWithMap = const Value.absent(),
    this.aerial = const Value.absent(),
    this.nineHoles = const Value.absent(),
    this.animations = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    required DistanceUnit distanceUnit,
    this.startWithMap = const Value.absent(),
    this.aerial = const Value.absent(),
    this.nineHoles = const Value.absent(),
    this.animations = const Value.absent(),
  }) : distanceUnit = Value(distanceUnit);
  static Insertable<SettingsRow> custom({
    Expression<int>? id,
    Expression<String>? distanceUnit,
    Expression<bool>? startWithMap,
    Expression<bool>? aerial,
    Expression<bool>? nineHoles,
    Expression<bool>? animations,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (distanceUnit != null) 'distance_unit': distanceUnit,
      if (startWithMap != null) 'start_with_map': startWithMap,
      if (aerial != null) 'aerial': aerial,
      if (nineHoles != null) 'nine_holes': nineHoles,
      if (animations != null) 'animations': animations,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<DistanceUnit>? distanceUnit,
    Value<bool>? startWithMap,
    Value<bool>? aerial,
    Value<bool>? nineHoles,
    Value<bool>? animations,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      distanceUnit: distanceUnit ?? this.distanceUnit,
      startWithMap: startWithMap ?? this.startWithMap,
      aerial: aerial ?? this.aerial,
      nineHoles: nineHoles ?? this.nineHoles,
      animations: animations ?? this.animations,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (distanceUnit.present) {
      map['distance_unit'] = Variable<String>(
        $AppSettingsTable.$converterdistanceUnit.toSql(distanceUnit.value),
      );
    }
    if (startWithMap.present) {
      map['start_with_map'] = Variable<bool>(startWithMap.value);
    }
    if (aerial.present) {
      map['aerial'] = Variable<bool>(aerial.value);
    }
    if (nineHoles.present) {
      map['nine_holes'] = Variable<bool>(nineHoles.value);
    }
    if (animations.present) {
      map['animations'] = Variable<bool>(animations.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('distanceUnit: $distanceUnit, ')
          ..write('startWithMap: $startWithMap, ')
          ..write('aerial: $aerial, ')
          ..write('nineHoles: $nineHoles, ')
          ..write('animations: $animations')
          ..write(')'))
        .toString();
  }
}

class $CoursesTable extends Courses with TableInfo<$CoursesTable, CourseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CoursesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _osmKeyMeta = const VerificationMeta('osmKey');
  @override
  late final GeneratedColumn<String> osmKey = GeneratedColumn<String>(
    'osm_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, osmKey, name, data, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'courses';
  @override
  VerificationContext validateIntegrity(
    Insertable<CourseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('osm_key')) {
      context.handle(
        _osmKeyMeta,
        osmKey.isAcceptableOrUnknown(data['osm_key']!, _osmKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_osmKeyMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CourseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CourseRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      osmKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}osm_key'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $CoursesTable createAlias(String alias) {
    return $CoursesTable(attachedDatabase, alias);
  }
}

class CourseRow extends DataClass implements Insertable<CourseRow> {
  final int id;

  /// OSM-Umrisse, z. B. "way/164019638,way/335066640". Eindeutig:
  /// Jede Anlage gibt es nur einmal.
  final String osmKey;
  final String name;

  /// Alle Details als JSON-Text (Löcher, Formen, Bäume …).
  ///
  /// Ein Textfeld statt vieler Tabellen: Die Kartendaten werden immer als
  /// Ganzes gelesen und nie einzeln durchsucht. So bleibt es einfach.
  final String data;
  final DateTime fetchedAt;
  const CourseRow({
    required this.id,
    required this.osmKey,
    required this.name,
    required this.data,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['osm_key'] = Variable<String>(osmKey);
    map['name'] = Variable<String>(name);
    map['data'] = Variable<String>(data);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  CoursesCompanion toCompanion(bool nullToAbsent) {
    return CoursesCompanion(
      id: Value(id),
      osmKey: Value(osmKey),
      name: Value(name),
      data: Value(data),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory CourseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CourseRow(
      id: serializer.fromJson<int>(json['id']),
      osmKey: serializer.fromJson<String>(json['osmKey']),
      name: serializer.fromJson<String>(json['name']),
      data: serializer.fromJson<String>(json['data']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'osmKey': serializer.toJson<String>(osmKey),
      'name': serializer.toJson<String>(name),
      'data': serializer.toJson<String>(data),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  CourseRow copyWith({
    int? id,
    String? osmKey,
    String? name,
    String? data,
    DateTime? fetchedAt,
  }) => CourseRow(
    id: id ?? this.id,
    osmKey: osmKey ?? this.osmKey,
    name: name ?? this.name,
    data: data ?? this.data,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  CourseRow copyWithCompanion(CoursesCompanion data) {
    return CourseRow(
      id: data.id.present ? data.id.value : this.id,
      osmKey: data.osmKey.present ? data.osmKey.value : this.osmKey,
      name: data.name.present ? data.name.value : this.name,
      data: data.data.present ? data.data.value : this.data,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CourseRow(')
          ..write('id: $id, ')
          ..write('osmKey: $osmKey, ')
          ..write('name: $name, ')
          ..write('data: $data, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, osmKey, name, data, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CourseRow &&
          other.id == this.id &&
          other.osmKey == this.osmKey &&
          other.name == this.name &&
          other.data == this.data &&
          other.fetchedAt == this.fetchedAt);
}

class CoursesCompanion extends UpdateCompanion<CourseRow> {
  final Value<int> id;
  final Value<String> osmKey;
  final Value<String> name;
  final Value<String> data;
  final Value<DateTime> fetchedAt;
  const CoursesCompanion({
    this.id = const Value.absent(),
    this.osmKey = const Value.absent(),
    this.name = const Value.absent(),
    this.data = const Value.absent(),
    this.fetchedAt = const Value.absent(),
  });
  CoursesCompanion.insert({
    this.id = const Value.absent(),
    required String osmKey,
    required String name,
    required String data,
    required DateTime fetchedAt,
  }) : osmKey = Value(osmKey),
       name = Value(name),
       data = Value(data),
       fetchedAt = Value(fetchedAt);
  static Insertable<CourseRow> custom({
    Expression<int>? id,
    Expression<String>? osmKey,
    Expression<String>? name,
    Expression<String>? data,
    Expression<DateTime>? fetchedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (osmKey != null) 'osm_key': osmKey,
      if (name != null) 'name': name,
      if (data != null) 'data': data,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
    });
  }

  CoursesCompanion copyWith({
    Value<int>? id,
    Value<String>? osmKey,
    Value<String>? name,
    Value<String>? data,
    Value<DateTime>? fetchedAt,
  }) {
    return CoursesCompanion(
      id: id ?? this.id,
      osmKey: osmKey ?? this.osmKey,
      name: name ?? this.name,
      data: data ?? this.data,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (osmKey.present) {
      map['osm_key'] = Variable<String>(osmKey.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoursesCompanion(')
          ..write('id: $id, ')
          ..write('osmKey: $osmKey, ')
          ..write('name: $name, ')
          ..write('data: $data, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }
}

class $CustomClubsTable extends CustomClubs
    with TableInfo<$CustomClubsTable, CustomClub> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomClubsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metersMeta = const VerificationMeta('meters');
  @override
  late final GeneratedColumn<int> meters = GeneratedColumn<int>(
    'meters',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, meters];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_clubs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomClub> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('meters')) {
      context.handle(
        _metersMeta,
        meters.isAcceptableOrUnknown(data['meters']!, _metersMeta),
      );
    } else if (isInserting) {
      context.missing(_metersMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomClub map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomClub(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      meters: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}meters'],
      )!,
    );
  }

  @override
  $CustomClubsTable createAlias(String alias) {
    return $CustomClubsTable(attachedDatabase, alias);
  }
}

class CustomClub extends DataClass implements Insertable<CustomClub> {
  final int id;
  final String name;
  final int meters;
  const CustomClub({
    required this.id,
    required this.name,
    required this.meters,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['meters'] = Variable<int>(meters);
    return map;
  }

  CustomClubsCompanion toCompanion(bool nullToAbsent) {
    return CustomClubsCompanion(
      id: Value(id),
      name: Value(name),
      meters: Value(meters),
    );
  }

  factory CustomClub.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomClub(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      meters: serializer.fromJson<int>(json['meters']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'meters': serializer.toJson<int>(meters),
    };
  }

  CustomClub copyWith({int? id, String? name, int? meters}) => CustomClub(
    id: id ?? this.id,
    name: name ?? this.name,
    meters: meters ?? this.meters,
  );
  CustomClub copyWithCompanion(CustomClubsCompanion data) {
    return CustomClub(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      meters: data.meters.present ? data.meters.value : this.meters,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomClub(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('meters: $meters')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, meters);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomClub &&
          other.id == this.id &&
          other.name == this.name &&
          other.meters == this.meters);
}

class CustomClubsCompanion extends UpdateCompanion<CustomClub> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> meters;
  const CustomClubsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.meters = const Value.absent(),
  });
  CustomClubsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int meters,
  }) : name = Value(name),
       meters = Value(meters);
  static Insertable<CustomClub> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? meters,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (meters != null) 'meters': meters,
    });
  }

  CustomClubsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? meters,
  }) {
    return CustomClubsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      meters: meters ?? this.meters,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (meters.present) {
      map['meters'] = Variable<int>(meters.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomClubsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('meters: $meters')
          ..write(')'))
        .toString();
  }
}

class $BagClubsTable extends BagClubs with TableInfo<$BagClubsTable, BagClub> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BagClubsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clubKeyMeta = const VerificationMeta(
    'clubKey',
  );
  @override
  late final GeneratedColumn<String> clubKey = GeneratedColumn<String>(
    'club_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [clubKey, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bag_clubs';
  @override
  VerificationContext validateIntegrity(
    Insertable<BagClub> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('club_key')) {
      context.handle(
        _clubKeyMeta,
        clubKey.isAcceptableOrUnknown(data['club_key']!, _clubKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_clubKeyMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clubKey};
  @override
  BagClub map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BagClub(
      clubKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_key'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $BagClubsTable createAlias(String alias) {
    return $BagClubsTable(attachedDatabase, alias);
  }
}

class BagClub extends DataClass implements Insertable<BagClub> {
  final String clubKey;
  final int position;
  const BagClub({required this.clubKey, required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['club_key'] = Variable<String>(clubKey);
    map['position'] = Variable<int>(position);
    return map;
  }

  BagClubsCompanion toCompanion(bool nullToAbsent) {
    return BagClubsCompanion(
      clubKey: Value(clubKey),
      position: Value(position),
    );
  }

  factory BagClub.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BagClub(
      clubKey: serializer.fromJson<String>(json['clubKey']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clubKey': serializer.toJson<String>(clubKey),
      'position': serializer.toJson<int>(position),
    };
  }

  BagClub copyWith({String? clubKey, int? position}) => BagClub(
    clubKey: clubKey ?? this.clubKey,
    position: position ?? this.position,
  );
  BagClub copyWithCompanion(BagClubsCompanion data) {
    return BagClub(
      clubKey: data.clubKey.present ? data.clubKey.value : this.clubKey,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BagClub(')
          ..write('clubKey: $clubKey, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(clubKey, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BagClub &&
          other.clubKey == this.clubKey &&
          other.position == this.position);
}

class BagClubsCompanion extends UpdateCompanion<BagClub> {
  final Value<String> clubKey;
  final Value<int> position;
  final Value<int> rowid;
  const BagClubsCompanion({
    this.clubKey = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BagClubsCompanion.insert({
    required String clubKey,
    required int position,
    this.rowid = const Value.absent(),
  }) : clubKey = Value(clubKey),
       position = Value(position);
  static Insertable<BagClub> custom({
    Expression<String>? clubKey,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clubKey != null) 'club_key': clubKey,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BagClubsCompanion copyWith({
    Value<String>? clubKey,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return BagClubsCompanion(
      clubKey: clubKey ?? this.clubKey,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clubKey.present) {
      map['club_key'] = Variable<String>(clubKey.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BagClubsCompanion(')
          ..write('clubKey: $clubKey, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RoundsTable rounds = $RoundsTable(this);
  late final $HolesTable holes = $HolesTable(this);
  late final $PenaltiesTable penalties = $PenaltiesTable(this);
  late final $ShotsTable shots = $ShotsTable(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $CoursesTable courses = $CoursesTable(this);
  late final $CustomClubsTable customClubs = $CustomClubsTable(this);
  late final $BagClubsTable bagClubs = $BagClubsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    rounds,
    holes,
    penalties,
    shots,
    profiles,
    appSettings,
    courses,
    customClubs,
    bagClubs,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'rounds',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('holes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'holes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('penalties', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'holes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('shots', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$RoundsTableCreateCompanionBuilder = RoundsCompanion Function({
  Value<int> id,
  required String courseName,
  required DateTime date,
  required bool finished,
  Value<int> currentHole,
  Value<String?> courseKey,
  Value<String?> layoutName,
  Value<bool> fromTracker,
});
typedef $$RoundsTableUpdateCompanionBuilder = RoundsCompanion Function({
  Value<int> id,
  Value<String> courseName,
  Value<DateTime> date,
  Value<bool> finished,
  Value<int> currentHole,
  Value<String?> courseKey,
  Value<String?> layoutName,
  Value<bool> fromTracker,
});

final class $$RoundsTableReferences
    extends BaseReferences<_$AppDatabase, $RoundsTable, RoundRow> {
  $$RoundsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$HolesTable, List<HoleRow>> _holesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.holes,
    aliasName: 'rounds__id__holes__round_id',
  );

  $$HolesTableProcessedTableManager get holesRefs {
    final manager = $$HolesTableTableManager(
      $_db,
      $_db.holes,
    ).filter((f) => f.roundId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_holesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RoundsTableFilterComposer
    extends Composer<_$AppDatabase, $RoundsTable> {
  $$RoundsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get finished => $composableBuilder(
    column: $table.finished,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentHole => $composableBuilder(
    column: $table.currentHole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get courseKey => $composableBuilder(
    column: $table.courseKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get layoutName => $composableBuilder(
    column: $table.layoutName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fromTracker => $composableBuilder(
    column: $table.fromTracker,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> holesRefs(
    Expression<bool> Function($$HolesTableFilterComposer f) f,
  ) {
    final $$HolesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.roundId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableFilterComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RoundsTableOrderingComposer
    extends Composer<_$AppDatabase, $RoundsTable> {
  $$RoundsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get finished => $composableBuilder(
    column: $table.finished,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentHole => $composableBuilder(
    column: $table.currentHole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get courseKey => $composableBuilder(
    column: $table.courseKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get layoutName => $composableBuilder(
    column: $table.layoutName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fromTracker => $composableBuilder(
    column: $table.fromTracker,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RoundsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoundsTable> {
  $$RoundsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => column);

  GeneratedColumn<int> get currentHole => $composableBuilder(
    column: $table.currentHole,
    builder: (column) => column,
  );

  GeneratedColumn<String> get courseKey =>
      $composableBuilder(column: $table.courseKey, builder: (column) => column);

  GeneratedColumn<String> get layoutName => $composableBuilder(
    column: $table.layoutName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get fromTracker => $composableBuilder(
    column: $table.fromTracker,
    builder: (column) => column,
  );

  Expression<T> holesRefs<T extends Object>(
    Expression<T> Function($$HolesTableAnnotationComposer a) f,
  ) {
    final $$HolesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.roundId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableAnnotationComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RoundsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RoundsTable,
          RoundRow,
          $$RoundsTableFilterComposer,
          $$RoundsTableOrderingComposer,
          $$RoundsTableAnnotationComposer,
          $$RoundsTableCreateCompanionBuilder,
          $$RoundsTableUpdateCompanionBuilder,
          (RoundRow, $$RoundsTableReferences),
          RoundRow,
          PrefetchHooks Function({bool holesRefs})
        > {
  $$RoundsTableTableManager(_$AppDatabase db, $RoundsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoundsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoundsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoundsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> courseName = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                Value<int> currentHole = const Value.absent(),
                Value<String?> courseKey = const Value.absent(),
                Value<String?> layoutName = const Value.absent(),
                Value<bool> fromTracker = const Value.absent(),
              }) => RoundsCompanion(
                id: id,
                courseName: courseName,
                date: date,
                finished: finished,
                currentHole: currentHole,
                courseKey: courseKey,
                layoutName: layoutName,
                fromTracker: fromTracker,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String courseName,
                required DateTime date,
                required bool finished,
                Value<int> currentHole = const Value.absent(),
                Value<String?> courseKey = const Value.absent(),
                Value<String?> layoutName = const Value.absent(),
                Value<bool> fromTracker = const Value.absent(),
              }) => RoundsCompanion.insert(
                id: id,
                courseName: courseName,
                date: date,
                finished: finished,
                currentHole: currentHole,
                courseKey: courseKey,
                layoutName: layoutName,
                fromTracker: fromTracker,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RoundsTable, RoundRow>(table),
                  $$RoundsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({holesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (holesRefs) db.holes],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (holesRefs)
                    await $_getPrefetchedDataByColumns<
                      RoundRow,
                      $RoundsTable,
                      HoleRow,
                      $HolesTable
                    >(
                      currentTable: table,
                      referencedTable: $$RoundsTableReferences._holesRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$RoundsTableReferences(db, table, p0).holesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'round_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$RoundsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RoundsTable,
      RoundRow,
      $$RoundsTableFilterComposer,
      $$RoundsTableOrderingComposer,
      $$RoundsTableAnnotationComposer,
      $$RoundsTableCreateCompanionBuilder,
      $$RoundsTableUpdateCompanionBuilder,
      (RoundRow, $$RoundsTableReferences),
      RoundRow,
      PrefetchHooks Function({bool holesRefs})
    >;
typedef $$HolesTableCreateCompanionBuilder = HolesCompanion Function({
  Value<int> id,
  required int roundId,
  required int number,
  required int par,
  required int lengthMeters,
  required int strokes,
  required int putts,
  Value<Fairway?> fairway,
  Value<bool> pickedUp,
  Value<bool> holedOut,
  Value<int?> manualStrokes,
});
typedef $$HolesTableUpdateCompanionBuilder = HolesCompanion Function({
  Value<int> id,
  Value<int> roundId,
  Value<int> number,
  Value<int> par,
  Value<int> lengthMeters,
  Value<int> strokes,
  Value<int> putts,
  Value<Fairway?> fairway,
  Value<bool> pickedUp,
  Value<bool> holedOut,
  Value<int?> manualStrokes,
});

final class $$HolesTableReferences
    extends BaseReferences<_$AppDatabase, $HolesTable, HoleRow> {
  $$HolesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RoundsTable _roundIdTable(_$AppDatabase db) =>
      db.rounds.createAlias('holes__round_id__rounds__id');

  $$RoundsTableProcessedTableManager get roundId {
    final $_column = $_itemColumn<int>('round_id')!;

    final manager = $$RoundsTableTableManager(
      $_db,
      $_db.rounds,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_roundIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PenaltiesTable, List<Penalty>>
  _penaltiesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.penalties,
    aliasName: 'holes__id__penalties__hole_id',
  );

  $$PenaltiesTableProcessedTableManager get penaltiesRefs {
    final manager = $$PenaltiesTableTableManager(
      $_db,
      $_db.penalties,
    ).filter((f) => f.holeId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_penaltiesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ShotsTable, List<PenaltyRow>> _shotsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.shots,
    aliasName: 'holes__id__shots__hole_id',
  );

  $$ShotsTableProcessedTableManager get shotsRefs {
    final manager = $$ShotsTableTableManager(
      $_db,
      $_db.shots,
    ).filter((f) => f.holeId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_shotsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$HolesTableFilterComposer extends Composer<_$AppDatabase, $HolesTable> {
  $$HolesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get par => $composableBuilder(
    column: $table.par,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lengthMeters => $composableBuilder(
    column: $table.lengthMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get strokes => $composableBuilder(
    column: $table.strokes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get putts => $composableBuilder(
    column: $table.putts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Fairway?, Fairway, String> get fairway =>
      $composableBuilder(
        column: $table.fairway,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get pickedUp => $composableBuilder(
    column: $table.pickedUp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get holedOut => $composableBuilder(
    column: $table.holedOut,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get manualStrokes => $composableBuilder(
    column: $table.manualStrokes,
    builder: (column) => ColumnFilters(column),
  );

  $$RoundsTableFilterComposer get roundId {
    final $$RoundsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roundId,
      referencedTable: $db.rounds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoundsTableFilterComposer(
            $db: $db,
            $table: $db.rounds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> penaltiesRefs(
    Expression<bool> Function($$PenaltiesTableFilterComposer f) f,
  ) {
    final $$PenaltiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.penalties,
      getReferencedColumn: (t) => t.holeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PenaltiesTableFilterComposer(
            $db: $db,
            $table: $db.penalties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> shotsRefs(
    Expression<bool> Function($$ShotsTableFilterComposer f) f,
  ) {
    final $$ShotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shots,
      getReferencedColumn: (t) => t.holeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShotsTableFilterComposer(
            $db: $db,
            $table: $db.shots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HolesTableOrderingComposer
    extends Composer<_$AppDatabase, $HolesTable> {
  $$HolesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get par => $composableBuilder(
    column: $table.par,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lengthMeters => $composableBuilder(
    column: $table.lengthMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get strokes => $composableBuilder(
    column: $table.strokes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get putts => $composableBuilder(
    column: $table.putts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fairway => $composableBuilder(
    column: $table.fairway,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pickedUp => $composableBuilder(
    column: $table.pickedUp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get holedOut => $composableBuilder(
    column: $table.holedOut,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get manualStrokes => $composableBuilder(
    column: $table.manualStrokes,
    builder: (column) => ColumnOrderings(column),
  );

  $$RoundsTableOrderingComposer get roundId {
    final $$RoundsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roundId,
      referencedTable: $db.rounds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoundsTableOrderingComposer(
            $db: $db,
            $table: $db.rounds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HolesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HolesTable> {
  $$HolesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<int> get par =>
      $composableBuilder(column: $table.par, builder: (column) => column);

  GeneratedColumn<int> get lengthMeters => $composableBuilder(
    column: $table.lengthMeters,
    builder: (column) => column,
  );

  GeneratedColumn<int> get strokes =>
      $composableBuilder(column: $table.strokes, builder: (column) => column);

  GeneratedColumn<int> get putts =>
      $composableBuilder(column: $table.putts, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Fairway?, String> get fairway =>
      $composableBuilder(column: $table.fairway, builder: (column) => column);

  GeneratedColumn<bool> get pickedUp =>
      $composableBuilder(column: $table.pickedUp, builder: (column) => column);

  GeneratedColumn<bool> get holedOut =>
      $composableBuilder(column: $table.holedOut, builder: (column) => column);

  GeneratedColumn<int> get manualStrokes => $composableBuilder(
    column: $table.manualStrokes,
    builder: (column) => column,
  );

  $$RoundsTableAnnotationComposer get roundId {
    final $$RoundsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roundId,
      referencedTable: $db.rounds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoundsTableAnnotationComposer(
            $db: $db,
            $table: $db.rounds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> penaltiesRefs<T extends Object>(
    Expression<T> Function($$PenaltiesTableAnnotationComposer a) f,
  ) {
    final $$PenaltiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.penalties,
      getReferencedColumn: (t) => t.holeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PenaltiesTableAnnotationComposer(
            $db: $db,
            $table: $db.penalties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> shotsRefs<T extends Object>(
    Expression<T> Function($$ShotsTableAnnotationComposer a) f,
  ) {
    final $$ShotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shots,
      getReferencedColumn: (t) => t.holeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShotsTableAnnotationComposer(
            $db: $db,
            $table: $db.shots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HolesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HolesTable,
          HoleRow,
          $$HolesTableFilterComposer,
          $$HolesTableOrderingComposer,
          $$HolesTableAnnotationComposer,
          $$HolesTableCreateCompanionBuilder,
          $$HolesTableUpdateCompanionBuilder,
          (HoleRow, $$HolesTableReferences),
          HoleRow,
          PrefetchHooks Function({
            bool roundId,
            bool penaltiesRefs,
            bool shotsRefs,
          })
        > {
  $$HolesTableTableManager(_$AppDatabase db, $HolesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HolesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HolesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HolesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> roundId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<int> par = const Value.absent(),
                Value<int> lengthMeters = const Value.absent(),
                Value<int> strokes = const Value.absent(),
                Value<int> putts = const Value.absent(),
                Value<Fairway?> fairway = const Value.absent(),
                Value<bool> pickedUp = const Value.absent(),
                Value<bool> holedOut = const Value.absent(),
                Value<int?> manualStrokes = const Value.absent(),
              }) => HolesCompanion(
                id: id,
                roundId: roundId,
                number: number,
                par: par,
                lengthMeters: lengthMeters,
                strokes: strokes,
                putts: putts,
                fairway: fairway,
                pickedUp: pickedUp,
                holedOut: holedOut,
                manualStrokes: manualStrokes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int roundId,
                required int number,
                required int par,
                required int lengthMeters,
                required int strokes,
                required int putts,
                Value<Fairway?> fairway = const Value.absent(),
                Value<bool> pickedUp = const Value.absent(),
                Value<bool> holedOut = const Value.absent(),
                Value<int?> manualStrokes = const Value.absent(),
              }) => HolesCompanion.insert(
                id: id,
                roundId: roundId,
                number: number,
                par: par,
                lengthMeters: lengthMeters,
                strokes: strokes,
                putts: putts,
                fairway: fairway,
                pickedUp: pickedUp,
                holedOut: holedOut,
                manualStrokes: manualStrokes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HolesTable, HoleRow>(table),
                  $$HolesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({roundId = false, penaltiesRefs = false, shotsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (penaltiesRefs) db.penalties,
                    if (shotsRefs) db.shots,
                  ],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (roundId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.roundId,
                            referencedTable: $$HolesTableReferences
                                ._roundIdTable(db),
                            referencedColumn: $$HolesTableReferences
                                ._roundIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (penaltiesRefs)
                        await $_getPrefetchedDataByColumns<
                          HoleRow,
                          $HolesTable,
                          Penalty,
                          $PenaltiesTable
                        >(
                          currentTable: table,
                          referencedTable: $$HolesTableReferences
                              ._penaltiesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HolesTableReferences(
                                db,
                                table,
                                p0,
                              ).penaltiesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'hole_id',
                          typedResults: items,
                        ),
                      if (shotsRefs)
                        await $_getPrefetchedDataByColumns<
                          HoleRow,
                          $HolesTable,
                          PenaltyRow,
                          $ShotsTable
                        >(
                          currentTable: table,
                          referencedTable: $$HolesTableReferences
                              ._shotsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$HolesTableReferences(db, table, p0).shotsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'hole_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$HolesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HolesTable,
      HoleRow,
      $$HolesTableFilterComposer,
      $$HolesTableOrderingComposer,
      $$HolesTableAnnotationComposer,
      $$HolesTableCreateCompanionBuilder,
      $$HolesTableUpdateCompanionBuilder,
      (HoleRow, $$HolesTableReferences),
      HoleRow,
      PrefetchHooks Function({bool roundId, bool penaltiesRefs, bool shotsRefs})
    >;
typedef $$PenaltiesTableCreateCompanionBuilder = PenaltiesCompanion Function({
  Value<int> id,
  required int holeId,
  required PenaltyType type,
  required int position,
});
typedef $$PenaltiesTableUpdateCompanionBuilder = PenaltiesCompanion Function({
  Value<int> id,
  Value<int> holeId,
  Value<PenaltyType> type,
  Value<int> position,
});

final class $$PenaltiesTableReferences
    extends BaseReferences<_$AppDatabase, $PenaltiesTable, Penalty> {
  $$PenaltiesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $HolesTable _holeIdTable(_$AppDatabase db) =>
      db.holes.createAlias('penalties__hole_id__holes__id');

  $$HolesTableProcessedTableManager get holeId {
    final $_column = $_itemColumn<int>('hole_id')!;

    final manager = $$HolesTableTableManager(
      $_db,
      $_db.holes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_holeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PenaltiesTableFilterComposer
    extends Composer<_$AppDatabase, $PenaltiesTable> {
  $$PenaltiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PenaltyType, PenaltyType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $$HolesTableFilterComposer get holeId {
    final $$HolesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.holeId,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableFilterComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PenaltiesTableOrderingComposer
    extends Composer<_$AppDatabase, $PenaltiesTable> {
  $$PenaltiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $$HolesTableOrderingComposer get holeId {
    final $$HolesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.holeId,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableOrderingComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PenaltiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PenaltiesTable> {
  $$PenaltiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PenaltyType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$HolesTableAnnotationComposer get holeId {
    final $$HolesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.holeId,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableAnnotationComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PenaltiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PenaltiesTable,
          Penalty,
          $$PenaltiesTableFilterComposer,
          $$PenaltiesTableOrderingComposer,
          $$PenaltiesTableAnnotationComposer,
          $$PenaltiesTableCreateCompanionBuilder,
          $$PenaltiesTableUpdateCompanionBuilder,
          (Penalty, $$PenaltiesTableReferences),
          Penalty,
          PrefetchHooks Function({bool holeId})
        > {
  $$PenaltiesTableTableManager(_$AppDatabase db, $PenaltiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PenaltiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PenaltiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PenaltiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> holeId = const Value.absent(),
                Value<PenaltyType> type = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => PenaltiesCompanion(
                id: id,
                holeId: holeId,
                type: type,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int holeId,
                required PenaltyType type,
                required int position,
              }) => PenaltiesCompanion.insert(
                id: id,
                holeId: holeId,
                type: type,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PenaltiesTable, Penalty>(table),
                  $$PenaltiesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({holeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (holeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.holeId,
                        referencedTable: $$PenaltiesTableReferences
                            ._holeIdTable(db),
                        referencedColumn: $$PenaltiesTableReferences
                            ._holeIdTable(db)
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
        ),
      );
}

typedef $$PenaltiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PenaltiesTable,
      Penalty,
      $$PenaltiesTableFilterComposer,
      $$PenaltiesTableOrderingComposer,
      $$PenaltiesTableAnnotationComposer,
      $$PenaltiesTableCreateCompanionBuilder,
      $$PenaltiesTableUpdateCompanionBuilder,
      (Penalty, $$PenaltiesTableReferences),
      Penalty,
      PrefetchHooks Function({bool holeId})
    >;
typedef $$ShotsTableCreateCompanionBuilder = ShotsCompanion Function({
  Value<int> id,
  required int holeId,
  required int position,
  required double fromLat,
  required double fromLon,
  required double toLat,
  required double toLon,
  Value<String?> club,
  required bool onGreen,
  Value<PenaltyType?> dropFor,
  Value<bool> dropBack,
});
typedef $$ShotsTableUpdateCompanionBuilder = ShotsCompanion Function({
  Value<int> id,
  Value<int> holeId,
  Value<int> position,
  Value<double> fromLat,
  Value<double> fromLon,
  Value<double> toLat,
  Value<double> toLon,
  Value<String?> club,
  Value<bool> onGreen,
  Value<PenaltyType?> dropFor,
  Value<bool> dropBack,
});

final class $$ShotsTableReferences
    extends BaseReferences<_$AppDatabase, $ShotsTable, PenaltyRow> {
  $$ShotsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $HolesTable _holeIdTable(_$AppDatabase db) =>
      db.holes.createAlias('shots__hole_id__holes__id');

  $$HolesTableProcessedTableManager get holeId {
    final $_column = $_itemColumn<int>('hole_id')!;

    final manager = $$HolesTableTableManager(
      $_db,
      $_db.holes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_holeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ShotsTableFilterComposer extends Composer<_$AppDatabase, $ShotsTable> {
  $$ShotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fromLat => $composableBuilder(
    column: $table.fromLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fromLon => $composableBuilder(
    column: $table.fromLon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get toLat => $composableBuilder(
    column: $table.toLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get toLon => $composableBuilder(
    column: $table.toLon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get club => $composableBuilder(
    column: $table.club,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onGreen => $composableBuilder(
    column: $table.onGreen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PenaltyType?, PenaltyType, String>
  get dropFor => $composableBuilder(
    column: $table.dropFor,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get dropBack => $composableBuilder(
    column: $table.dropBack,
    builder: (column) => ColumnFilters(column),
  );

  $$HolesTableFilterComposer get holeId {
    final $$HolesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.holeId,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableFilterComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShotsTableOrderingComposer
    extends Composer<_$AppDatabase, $ShotsTable> {
  $$ShotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fromLat => $composableBuilder(
    column: $table.fromLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fromLon => $composableBuilder(
    column: $table.fromLon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get toLat => $composableBuilder(
    column: $table.toLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get toLon => $composableBuilder(
    column: $table.toLon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get club => $composableBuilder(
    column: $table.club,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onGreen => $composableBuilder(
    column: $table.onGreen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dropFor => $composableBuilder(
    column: $table.dropFor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dropBack => $composableBuilder(
    column: $table.dropBack,
    builder: (column) => ColumnOrderings(column),
  );

  $$HolesTableOrderingComposer get holeId {
    final $$HolesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.holeId,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableOrderingComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShotsTable> {
  $$ShotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<double> get fromLat =>
      $composableBuilder(column: $table.fromLat, builder: (column) => column);

  GeneratedColumn<double> get fromLon =>
      $composableBuilder(column: $table.fromLon, builder: (column) => column);

  GeneratedColumn<double> get toLat =>
      $composableBuilder(column: $table.toLat, builder: (column) => column);

  GeneratedColumn<double> get toLon =>
      $composableBuilder(column: $table.toLon, builder: (column) => column);

  GeneratedColumn<String> get club =>
      $composableBuilder(column: $table.club, builder: (column) => column);

  GeneratedColumn<bool> get onGreen =>
      $composableBuilder(column: $table.onGreen, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PenaltyType?, String> get dropFor =>
      $composableBuilder(column: $table.dropFor, builder: (column) => column);

  GeneratedColumn<bool> get dropBack =>
      $composableBuilder(column: $table.dropBack, builder: (column) => column);

  $$HolesTableAnnotationComposer get holeId {
    final $$HolesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.holeId,
      referencedTable: $db.holes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HolesTableAnnotationComposer(
            $db: $db,
            $table: $db.holes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShotsTable,
          PenaltyRow,
          $$ShotsTableFilterComposer,
          $$ShotsTableOrderingComposer,
          $$ShotsTableAnnotationComposer,
          $$ShotsTableCreateCompanionBuilder,
          $$ShotsTableUpdateCompanionBuilder,
          (PenaltyRow, $$ShotsTableReferences),
          PenaltyRow,
          PrefetchHooks Function({bool holeId})
        > {
  $$ShotsTableTableManager(_$AppDatabase db, $ShotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> holeId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<double> fromLat = const Value.absent(),
                Value<double> fromLon = const Value.absent(),
                Value<double> toLat = const Value.absent(),
                Value<double> toLon = const Value.absent(),
                Value<String?> club = const Value.absent(),
                Value<bool> onGreen = const Value.absent(),
                Value<PenaltyType?> dropFor = const Value.absent(),
                Value<bool> dropBack = const Value.absent(),
              }) => ShotsCompanion(
                id: id,
                holeId: holeId,
                position: position,
                fromLat: fromLat,
                fromLon: fromLon,
                toLat: toLat,
                toLon: toLon,
                club: club,
                onGreen: onGreen,
                dropFor: dropFor,
                dropBack: dropBack,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int holeId,
                required int position,
                required double fromLat,
                required double fromLon,
                required double toLat,
                required double toLon,
                Value<String?> club = const Value.absent(),
                required bool onGreen,
                Value<PenaltyType?> dropFor = const Value.absent(),
                Value<bool> dropBack = const Value.absent(),
              }) => ShotsCompanion.insert(
                id: id,
                holeId: holeId,
                position: position,
                fromLat: fromLat,
                fromLon: fromLon,
                toLat: toLat,
                toLon: toLon,
                club: club,
                onGreen: onGreen,
                dropFor: dropFor,
                dropBack: dropBack,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ShotsTable, PenaltyRow>(table),
                  $$ShotsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({holeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (holeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.holeId,
                        referencedTable: $$ShotsTableReferences._holeIdTable(
                          db,
                        ),
                        referencedColumn: $$ShotsTableReferences
                            ._holeIdTable(db)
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
        ),
      );
}

typedef $$ShotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShotsTable,
      PenaltyRow,
      $$ShotsTableFilterComposer,
      $$ShotsTableOrderingComposer,
      $$ShotsTableAnnotationComposer,
      $$ShotsTableCreateCompanionBuilder,
      $$ShotsTableUpdateCompanionBuilder,
      (PenaltyRow, $$ShotsTableReferences),
      PenaltyRow,
      PrefetchHooks Function({bool holeId})
    >;
typedef $$ProfilesTableCreateCompanionBuilder = ProfilesCompanion Function({
  Value<int> id,
  required String name,
  Value<double?> handicap,
});
typedef $$ProfilesTableUpdateCompanionBuilder = ProfilesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<double?> handicap,
});

class $$ProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get handicap => $composableBuilder(
    column: $table.handicap,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get handicap => $composableBuilder(
    column: $table.handicap,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get handicap =>
      $composableBuilder(column: $table.handicap, builder: (column) => column);
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfilesTable,
          ProfileRow,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (
            ProfileRow,
            BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>,
          ),
          ProfileRow,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$AppDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<double?> handicap = const Value.absent(),
          }) => ProfilesCompanion(id: id, name: name, handicap: handicap),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<double?> handicap = const Value.absent(),
              }) => ProfilesCompanion.insert(
                id: id,
                name: name,
                handicap: handicap,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfilesTable, ProfileRow>(table),
                  BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfilesTable,
      ProfileRow,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (ProfileRow, BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>),
      ProfileRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      required DistanceUnit distanceUnit,
      Value<bool> startWithMap,
      Value<bool> aerial,
      Value<bool> nineHoles,
      Value<bool> animations,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<DistanceUnit> distanceUnit,
      Value<bool> startWithMap,
      Value<bool> aerial,
      Value<bool> nineHoles,
      Value<bool> animations,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DistanceUnit, DistanceUnit, String>
  get distanceUnit => $composableBuilder(
    column: $table.distanceUnit,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get startWithMap => $composableBuilder(
    column: $table.startWithMap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aerial => $composableBuilder(
    column: $table.aerial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get nineHoles => $composableBuilder(
    column: $table.nineHoles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get animations => $composableBuilder(
    column: $table.animations,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get distanceUnit => $composableBuilder(
    column: $table.distanceUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get startWithMap => $composableBuilder(
    column: $table.startWithMap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aerial => $composableBuilder(
    column: $table.aerial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get nineHoles => $composableBuilder(
    column: $table.nineHoles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get animations => $composableBuilder(
    column: $table.animations,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DistanceUnit, String> get distanceUnit =>
      $composableBuilder(
        column: $table.distanceUnit,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get startWithMap => $composableBuilder(
    column: $table.startWithMap,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get aerial =>
      $composableBuilder(column: $table.aerial, builder: (column) => column);

  GeneratedColumn<bool> get nineHoles =>
      $composableBuilder(column: $table.nineHoles, builder: (column) => column);

  GeneratedColumn<bool> get animations => $composableBuilder(
    column: $table.animations,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          SettingsRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            SettingsRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, SettingsRow>,
          ),
          SettingsRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DistanceUnit> distanceUnit = const Value.absent(),
                Value<bool> startWithMap = const Value.absent(),
                Value<bool> aerial = const Value.absent(),
                Value<bool> nineHoles = const Value.absent(),
                Value<bool> animations = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                distanceUnit: distanceUnit,
                startWithMap: startWithMap,
                aerial: aerial,
                nineHoles: nineHoles,
                animations: animations,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DistanceUnit distanceUnit,
                Value<bool> startWithMap = const Value.absent(),
                Value<bool> aerial = const Value.absent(),
                Value<bool> nineHoles = const Value.absent(),
                Value<bool> animations = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                distanceUnit: distanceUnit,
                startWithMap: startWithMap,
                aerial: aerial,
                nineHoles: nineHoles,
                animations: animations,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, SettingsRow>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, SettingsRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      SettingsRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        SettingsRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, SettingsRow>,
      ),
      SettingsRow,
      PrefetchHooks Function()
    >;
typedef $$CoursesTableCreateCompanionBuilder = CoursesCompanion Function({
  Value<int> id,
  required String osmKey,
  required String name,
  required String data,
  required DateTime fetchedAt,
});
typedef $$CoursesTableUpdateCompanionBuilder = CoursesCompanion Function({
  Value<int> id,
  Value<String> osmKey,
  Value<String> name,
  Value<String> data,
  Value<DateTime> fetchedAt,
});

class $$CoursesTableFilterComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get osmKey => $composableBuilder(
    column: $table.osmKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CoursesTableOrderingComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get osmKey => $composableBuilder(
    column: $table.osmKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CoursesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get osmKey =>
      $composableBuilder(column: $table.osmKey, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$CoursesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CoursesTable,
          CourseRow,
          $$CoursesTableFilterComposer,
          $$CoursesTableOrderingComposer,
          $$CoursesTableAnnotationComposer,
          $$CoursesTableCreateCompanionBuilder,
          $$CoursesTableUpdateCompanionBuilder,
          (CourseRow, BaseReferences<_$AppDatabase, $CoursesTable, CourseRow>),
          CourseRow,
          PrefetchHooks Function()
        > {
  $$CoursesTableTableManager(_$AppDatabase db, $CoursesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CoursesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CoursesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CoursesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> osmKey = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
              }) => CoursesCompanion(
                id: id,
                osmKey: osmKey,
                name: name,
                data: data,
                fetchedAt: fetchedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String osmKey,
                required String name,
                required String data,
                required DateTime fetchedAt,
              }) => CoursesCompanion.insert(
                id: id,
                osmKey: osmKey,
                name: name,
                data: data,
                fetchedAt: fetchedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CoursesTable, CourseRow>(table),
                  BaseReferences<_$AppDatabase, $CoursesTable, CourseRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CoursesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CoursesTable,
      CourseRow,
      $$CoursesTableFilterComposer,
      $$CoursesTableOrderingComposer,
      $$CoursesTableAnnotationComposer,
      $$CoursesTableCreateCompanionBuilder,
      $$CoursesTableUpdateCompanionBuilder,
      (CourseRow, BaseReferences<_$AppDatabase, $CoursesTable, CourseRow>),
      CourseRow,
      PrefetchHooks Function()
    >;
typedef $$CustomClubsTableCreateCompanionBuilder =
    CustomClubsCompanion Function({
      Value<int> id,
      required String name,
      required int meters,
    });
typedef $$CustomClubsTableUpdateCompanionBuilder =
    CustomClubsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> meters,
    });

class $$CustomClubsTableFilterComposer
    extends Composer<_$AppDatabase, $CustomClubsTable> {
  $$CustomClubsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get meters => $composableBuilder(
    column: $table.meters,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomClubsTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomClubsTable> {
  $$CustomClubsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get meters => $composableBuilder(
    column: $table.meters,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomClubsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomClubsTable> {
  $$CustomClubsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get meters =>
      $composableBuilder(column: $table.meters, builder: (column) => column);
}

class $$CustomClubsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomClubsTable,
          CustomClub,
          $$CustomClubsTableFilterComposer,
          $$CustomClubsTableOrderingComposer,
          $$CustomClubsTableAnnotationComposer,
          $$CustomClubsTableCreateCompanionBuilder,
          $$CustomClubsTableUpdateCompanionBuilder,
          (
            CustomClub,
            BaseReferences<_$AppDatabase, $CustomClubsTable, CustomClub>,
          ),
          CustomClub,
          PrefetchHooks Function()
        > {
  $$CustomClubsTableTableManager(_$AppDatabase db, $CustomClubsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomClubsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomClubsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomClubsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> meters = const Value.absent(),
          }) => CustomClubsCompanion(id: id, name: name, meters: meters),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            required int meters,
          }) => CustomClubsCompanion.insert(id: id, name: name, meters: meters),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomClubsTable, CustomClub>(table),
                  BaseReferences<_$AppDatabase, $CustomClubsTable, CustomClub>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomClubsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomClubsTable,
      CustomClub,
      $$CustomClubsTableFilterComposer,
      $$CustomClubsTableOrderingComposer,
      $$CustomClubsTableAnnotationComposer,
      $$CustomClubsTableCreateCompanionBuilder,
      $$CustomClubsTableUpdateCompanionBuilder,
      (
        CustomClub,
        BaseReferences<_$AppDatabase, $CustomClubsTable, CustomClub>,
      ),
      CustomClub,
      PrefetchHooks Function()
    >;
typedef $$BagClubsTableCreateCompanionBuilder = BagClubsCompanion Function({
  required String clubKey,
  required int position,
  Value<int> rowid,
});
typedef $$BagClubsTableUpdateCompanionBuilder = BagClubsCompanion Function({
  Value<String> clubKey,
  Value<int> position,
  Value<int> rowid,
});

class $$BagClubsTableFilterComposer
    extends Composer<_$AppDatabase, $BagClubsTable> {
  $$BagClubsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clubKey => $composableBuilder(
    column: $table.clubKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BagClubsTableOrderingComposer
    extends Composer<_$AppDatabase, $BagClubsTable> {
  $$BagClubsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clubKey => $composableBuilder(
    column: $table.clubKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BagClubsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BagClubsTable> {
  $$BagClubsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clubKey =>
      $composableBuilder(column: $table.clubKey, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$BagClubsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BagClubsTable,
          BagClub,
          $$BagClubsTableFilterComposer,
          $$BagClubsTableOrderingComposer,
          $$BagClubsTableAnnotationComposer,
          $$BagClubsTableCreateCompanionBuilder,
          $$BagClubsTableUpdateCompanionBuilder,
          (BagClub, BaseReferences<_$AppDatabase, $BagClubsTable, BagClub>),
          BagClub,
          PrefetchHooks Function()
        > {
  $$BagClubsTableTableManager(_$AppDatabase db, $BagClubsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BagClubsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BagClubsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BagClubsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clubKey = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BagClubsCompanion(
                clubKey: clubKey,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clubKey,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => BagClubsCompanion.insert(
                clubKey: clubKey,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BagClubsTable, BagClub>(table),
                  BaseReferences<_$AppDatabase, $BagClubsTable, BagClub>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BagClubsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BagClubsTable,
      BagClub,
      $$BagClubsTableFilterComposer,
      $$BagClubsTableOrderingComposer,
      $$BagClubsTableAnnotationComposer,
      $$BagClubsTableCreateCompanionBuilder,
      $$BagClubsTableUpdateCompanionBuilder,
      (BagClub, BaseReferences<_$AppDatabase, $BagClubsTable, BagClub>),
      BagClub,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RoundsTableTableManager get rounds =>
      $$RoundsTableTableManager(_db, _db.rounds);
  $$HolesTableTableManager get holes =>
      $$HolesTableTableManager(_db, _db.holes);
  $$PenaltiesTableTableManager get penalties =>
      $$PenaltiesTableTableManager(_db, _db.penalties);
  $$ShotsTableTableManager get shots =>
      $$ShotsTableTableManager(_db, _db.shots);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$CoursesTableTableManager get courses =>
      $$CoursesTableTableManager(_db, _db.courses);
  $$CustomClubsTableTableManager get customClubs =>
      $$CustomClubsTableTableManager(_db, _db.customClubs);
  $$BagClubsTableTableManager get bagClubs =>
      $$BagClubsTableTableManager(_db, _db.bagClubs);
}
