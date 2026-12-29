// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ProfilesTable extends Profiles with TableInfo<$ProfilesTable, Profile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightCmMeta = const VerificationMeta('heightCm');
  @override
  late final GeneratedColumn<double> heightCm = GeneratedColumn<double>(
    'height_cm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _birthYearMeta = const VerificationMeta('birthYear');
  @override
  late final GeneratedColumn<int> birthYear = GeneratedColumn<int>(
    'birth_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Sex?, String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Sex?>($ProfilesTable.$convertersexn);
  static const VerificationMeta _targetWeightKgMeta = const VerificationMeta('targetWeightKg');
  @override
  late final GeneratedColumn<double> targetWeightKg = GeneratedColumn<double>(
    'target_weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalKcalMeta = const VerificationMeta('goalKcal');
  @override
  late final GeneratedColumn<double> goalKcal = GeneratedColumn<double>(
    'goal_kcal',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalProteinGMeta = const VerificationMeta('goalProteinG');
  @override
  late final GeneratedColumn<double> goalProteinG = GeneratedColumn<double>(
    'goal_protein_g',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activityFactorMeta = const VerificationMeta('activityFactor');
  @override
  late final GeneratedColumn<double> activityFactor = GeneratedColumn<double>(
    'activity_factor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.375),
  );
  static const VerificationMeta _dayEndHourMeta = const VerificationMeta('dayEndHour');
  @override
  late final GeneratedColumn<int> dayEndHour = GeneratedColumn<int>(
    'day_end_hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(4),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deletedAt,
    heightCm,
    birthYear,
    sex,
    targetWeightKg,
    goalKcal,
    goalProteinG,
    activityFactor,
    dayEndHour,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(Insertable<Profile> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('height_cm')) {
      context.handle(_heightCmMeta, heightCm.isAcceptableOrUnknown(data['height_cm']!, _heightCmMeta));
    }
    if (data.containsKey('birth_year')) {
      context.handle(_birthYearMeta, birthYear.isAcceptableOrUnknown(data['birth_year']!, _birthYearMeta));
    }
    if (data.containsKey('target_weight_kg')) {
      context.handle(
        _targetWeightKgMeta,
        targetWeightKg.isAcceptableOrUnknown(data['target_weight_kg']!, _targetWeightKgMeta),
      );
    }
    if (data.containsKey('goal_kcal')) {
      context.handle(_goalKcalMeta, goalKcal.isAcceptableOrUnknown(data['goal_kcal']!, _goalKcalMeta));
    }
    if (data.containsKey('goal_protein_g')) {
      context.handle(_goalProteinGMeta, goalProteinG.isAcceptableOrUnknown(data['goal_protein_g']!, _goalProteinGMeta));
    }
    if (data.containsKey('activity_factor')) {
      context.handle(
        _activityFactorMeta,
        activityFactor.isAcceptableOrUnknown(data['activity_factor']!, _activityFactorMeta),
      );
    }
    if (data.containsKey('day_end_hour')) {
      context.handle(_dayEndHourMeta, dayEndHour.isAcceptableOrUnknown(data['day_end_hour']!, _dayEndHourMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Profile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Profile(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      heightCm: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}height_cm']),
      birthYear: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}birth_year']),
      sex: $ProfilesTable.$convertersexn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sex']),
      ),
      targetWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_weight_kg'],
      ),
      goalKcal: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}goal_kcal']),
      goalProteinG: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}goal_protein_g']),
      activityFactor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}activity_factor'],
      )!,
      dayEndHour: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}day_end_hour'])!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Sex, String, String> $convertersex = const EnumNameConverter<Sex>(Sex.values);
  static JsonTypeConverter2<Sex?, String?, String?> $convertersexn = JsonTypeConverter2.asNullable($convertersex);
}

class Profile extends DataClass implements Insertable<Profile> {
  final String id;
  final int? deletedAt;
  final double? heightCm;
  final int? birthYear;
  final Sex? sex;
  final double? targetWeightKg;
  final double? goalKcal;
  final double? goalProteinG;
  final double activityFactor;
  final int dayEndHour;
  const Profile({
    required this.id,
    this.deletedAt,
    this.heightCm,
    this.birthYear,
    this.sex,
    this.targetWeightKg,
    this.goalKcal,
    this.goalProteinG,
    required this.activityFactor,
    required this.dayEndHour,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    if (!nullToAbsent || heightCm != null) {
      map['height_cm'] = Variable<double>(heightCm);
    }
    if (!nullToAbsent || birthYear != null) {
      map['birth_year'] = Variable<int>(birthYear);
    }
    if (!nullToAbsent || sex != null) {
      map['sex'] = Variable<String>($ProfilesTable.$convertersexn.toSql(sex));
    }
    if (!nullToAbsent || targetWeightKg != null) {
      map['target_weight_kg'] = Variable<double>(targetWeightKg);
    }
    if (!nullToAbsent || goalKcal != null) {
      map['goal_kcal'] = Variable<double>(goalKcal);
    }
    if (!nullToAbsent || goalProteinG != null) {
      map['goal_protein_g'] = Variable<double>(goalProteinG);
    }
    map['activity_factor'] = Variable<double>(activityFactor);
    map['day_end_hour'] = Variable<int>(dayEndHour);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      heightCm: heightCm == null && nullToAbsent ? const Value.absent() : Value(heightCm),
      birthYear: birthYear == null && nullToAbsent ? const Value.absent() : Value(birthYear),
      sex: sex == null && nullToAbsent ? const Value.absent() : Value(sex),
      targetWeightKg: targetWeightKg == null && nullToAbsent ? const Value.absent() : Value(targetWeightKg),
      goalKcal: goalKcal == null && nullToAbsent ? const Value.absent() : Value(goalKcal),
      goalProteinG: goalProteinG == null && nullToAbsent ? const Value.absent() : Value(goalProteinG),
      activityFactor: Value(activityFactor),
      dayEndHour: Value(dayEndHour),
    );
  }

  factory Profile.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Profile(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      heightCm: serializer.fromJson<double?>(json['heightCm']),
      birthYear: serializer.fromJson<int?>(json['birthYear']),
      sex: $ProfilesTable.$convertersexn.fromJson(serializer.fromJson<String?>(json['sex'])),
      targetWeightKg: serializer.fromJson<double?>(json['targetWeightKg']),
      goalKcal: serializer.fromJson<double?>(json['goalKcal']),
      goalProteinG: serializer.fromJson<double?>(json['goalProteinG']),
      activityFactor: serializer.fromJson<double>(json['activityFactor']),
      dayEndHour: serializer.fromJson<int>(json['dayEndHour']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'heightCm': serializer.toJson<double?>(heightCm),
      'birthYear': serializer.toJson<int?>(birthYear),
      'sex': serializer.toJson<String?>($ProfilesTable.$convertersexn.toJson(sex)),
      'targetWeightKg': serializer.toJson<double?>(targetWeightKg),
      'goalKcal': serializer.toJson<double?>(goalKcal),
      'goalProteinG': serializer.toJson<double?>(goalProteinG),
      'activityFactor': serializer.toJson<double>(activityFactor),
      'dayEndHour': serializer.toJson<int>(dayEndHour),
    };
  }

  Profile copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    Value<double?> heightCm = const Value.absent(),
    Value<int?> birthYear = const Value.absent(),
    Value<Sex?> sex = const Value.absent(),
    Value<double?> targetWeightKg = const Value.absent(),
    Value<double?> goalKcal = const Value.absent(),
    Value<double?> goalProteinG = const Value.absent(),
    double? activityFactor,
    int? dayEndHour,
  }) => Profile(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    heightCm: heightCm.present ? heightCm.value : this.heightCm,
    birthYear: birthYear.present ? birthYear.value : this.birthYear,
    sex: sex.present ? sex.value : this.sex,
    targetWeightKg: targetWeightKg.present ? targetWeightKg.value : this.targetWeightKg,
    goalKcal: goalKcal.present ? goalKcal.value : this.goalKcal,
    goalProteinG: goalProteinG.present ? goalProteinG.value : this.goalProteinG,
    activityFactor: activityFactor ?? this.activityFactor,
    dayEndHour: dayEndHour ?? this.dayEndHour,
  );
  Profile copyWithCompanion(ProfilesCompanion data) {
    return Profile(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      heightCm: data.heightCm.present ? data.heightCm.value : this.heightCm,
      birthYear: data.birthYear.present ? data.birthYear.value : this.birthYear,
      sex: data.sex.present ? data.sex.value : this.sex,
      targetWeightKg: data.targetWeightKg.present ? data.targetWeightKg.value : this.targetWeightKg,
      goalKcal: data.goalKcal.present ? data.goalKcal.value : this.goalKcal,
      goalProteinG: data.goalProteinG.present ? data.goalProteinG.value : this.goalProteinG,
      activityFactor: data.activityFactor.present ? data.activityFactor.value : this.activityFactor,
      dayEndHour: data.dayEndHour.present ? data.dayEndHour.value : this.dayEndHour,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Profile(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('heightCm: $heightCm, ')
          ..write('birthYear: $birthYear, ')
          ..write('sex: $sex, ')
          ..write('targetWeightKg: $targetWeightKg, ')
          ..write('goalKcal: $goalKcal, ')
          ..write('goalProteinG: $goalProteinG, ')
          ..write('activityFactor: $activityFactor, ')
          ..write('dayEndHour: $dayEndHour')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deletedAt,
    heightCm,
    birthYear,
    sex,
    targetWeightKg,
    goalKcal,
    goalProteinG,
    activityFactor,
    dayEndHour,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.heightCm == this.heightCm &&
          other.birthYear == this.birthYear &&
          other.sex == this.sex &&
          other.targetWeightKg == this.targetWeightKg &&
          other.goalKcal == this.goalKcal &&
          other.goalProteinG == this.goalProteinG &&
          other.activityFactor == this.activityFactor &&
          other.dayEndHour == this.dayEndHour);
}

class ProfilesCompanion extends UpdateCompanion<Profile> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<double?> heightCm;
  final Value<int?> birthYear;
  final Value<Sex?> sex;
  final Value<double?> targetWeightKg;
  final Value<double?> goalKcal;
  final Value<double?> goalProteinG;
  final Value<double> activityFactor;
  final Value<int> dayEndHour;
  final Value<int> rowid;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.birthYear = const Value.absent(),
    this.sex = const Value.absent(),
    this.targetWeightKg = const Value.absent(),
    this.goalKcal = const Value.absent(),
    this.goalProteinG = const Value.absent(),
    this.activityFactor = const Value.absent(),
    this.dayEndHour = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilesCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.birthYear = const Value.absent(),
    this.sex = const Value.absent(),
    this.targetWeightKg = const Value.absent(),
    this.goalKcal = const Value.absent(),
    this.goalProteinG = const Value.absent(),
    this.activityFactor = const Value.absent(),
    this.dayEndHour = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  static Insertable<Profile> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<double>? heightCm,
    Expression<int>? birthYear,
    Expression<String>? sex,
    Expression<double>? targetWeightKg,
    Expression<double>? goalKcal,
    Expression<double>? goalProteinG,
    Expression<double>? activityFactor,
    Expression<int>? dayEndHour,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (heightCm != null) 'height_cm': heightCm,
      if (birthYear != null) 'birth_year': birthYear,
      if (sex != null) 'sex': sex,
      if (targetWeightKg != null) 'target_weight_kg': targetWeightKg,
      if (goalKcal != null) 'goal_kcal': goalKcal,
      if (goalProteinG != null) 'goal_protein_g': goalProteinG,
      if (activityFactor != null) 'activity_factor': activityFactor,
      if (dayEndHour != null) 'day_end_hour': dayEndHour,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilesCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<double?>? heightCm,
    Value<int?>? birthYear,
    Value<Sex?>? sex,
    Value<double?>? targetWeightKg,
    Value<double?>? goalKcal,
    Value<double?>? goalProteinG,
    Value<double>? activityFactor,
    Value<int>? dayEndHour,
    Value<int>? rowid,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      heightCm: heightCm ?? this.heightCm,
      birthYear: birthYear ?? this.birthYear,
      sex: sex ?? this.sex,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      goalKcal: goalKcal ?? this.goalKcal,
      goalProteinG: goalProteinG ?? this.goalProteinG,
      activityFactor: activityFactor ?? this.activityFactor,
      dayEndHour: dayEndHour ?? this.dayEndHour,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (heightCm.present) {
      map['height_cm'] = Variable<double>(heightCm.value);
    }
    if (birthYear.present) {
      map['birth_year'] = Variable<int>(birthYear.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>($ProfilesTable.$convertersexn.toSql(sex.value));
    }
    if (targetWeightKg.present) {
      map['target_weight_kg'] = Variable<double>(targetWeightKg.value);
    }
    if (goalKcal.present) {
      map['goal_kcal'] = Variable<double>(goalKcal.value);
    }
    if (goalProteinG.present) {
      map['goal_protein_g'] = Variable<double>(goalProteinG.value);
    }
    if (activityFactor.present) {
      map['activity_factor'] = Variable<double>(activityFactor.value);
    }
    if (dayEndHour.present) {
      map['day_end_hour'] = Variable<int>(dayEndHour.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('heightCm: $heightCm, ')
          ..write('birthYear: $birthYear, ')
          ..write('sex: $sex, ')
          ..write('targetWeightKg: $targetWeightKg, ')
          ..write('goalKcal: $goalKcal, ')
          ..write('goalProteinG: $goalProteinG, ')
          ..write('activityFactor: $activityFactor, ')
          ..write('dayEndHour: $dayEndHour, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FoodsTable extends Foods with TableInfo<$FoodsTable, Food> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoodsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kcalMeta = const VerificationMeta('kcal');
  @override
  late final GeneratedColumn<double> kcal = GeneratedColumn<double>(
    'kcal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinMeta = const VerificationMeta('protein');
  @override
  late final GeneratedColumn<double> protein = GeneratedColumn<double>(
    'protein',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carbsMeta = const VerificationMeta('carbs');
  @override
  late final GeneratedColumn<double> carbs = GeneratedColumn<double>(
    'carbs',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fatMeta = const VerificationMeta('fat');
  @override
  late final GeneratedColumn<double> fat = GeneratedColumn<double>(
    'fat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fiberMeta = const VerificationMeta('fiber');
  @override
  late final GeneratedColumn<double> fiber = GeneratedColumn<double>(
    'fiber',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _alcoholMeta = const VerificationMeta('alcohol');
  @override
  late final GeneratedColumn<double> alcohol = GeneratedColumn<double>(
    'alcohol',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _saltMeta = const VerificationMeta('salt');
  @override
  late final GeneratedColumn<double> salt = GeneratedColumn<double>(
    'salt',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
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
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta('barcode');
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodUnit, String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('g'),
  ).withConverter<FoodUnit>($FoodsTable.$converterunit);
  @override
  late final GeneratedColumnWithTypeConverter<FoodState, String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('asEaten'),
  ).withConverter<FoodState>($FoodsTable.$converterstate);
  @override
  late final GeneratedColumnWithTypeConverter<ValueSource, String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ValueSource>($FoodsTable.$convertersource);
  static const VerificationMeta _packMeta = const VerificationMeta('pack');
  @override
  late final GeneratedColumn<double> pack = GeneratedColumn<double>(
    'pack',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodGroup?, String> foodGroup = GeneratedColumn<String>(
    'food_group',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<FoodGroup?>($FoodsTable.$converterfoodGroupn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deletedAt,
    kcal,
    protein,
    carbs,
    fat,
    fiber,
    alcohol,
    salt,
    name,
    brand,
    barcode,
    unit,
    state,
    source,
    pack,
    foodGroup,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'foods';
  @override
  VerificationContext validateIntegrity(Insertable<Food> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('kcal')) {
      context.handle(_kcalMeta, kcal.isAcceptableOrUnknown(data['kcal']!, _kcalMeta));
    } else if (isInserting) {
      context.missing(_kcalMeta);
    }
    if (data.containsKey('protein')) {
      context.handle(_proteinMeta, protein.isAcceptableOrUnknown(data['protein']!, _proteinMeta));
    } else if (isInserting) {
      context.missing(_proteinMeta);
    }
    if (data.containsKey('carbs')) {
      context.handle(_carbsMeta, carbs.isAcceptableOrUnknown(data['carbs']!, _carbsMeta));
    } else if (isInserting) {
      context.missing(_carbsMeta);
    }
    if (data.containsKey('fat')) {
      context.handle(_fatMeta, fat.isAcceptableOrUnknown(data['fat']!, _fatMeta));
    } else if (isInserting) {
      context.missing(_fatMeta);
    }
    if (data.containsKey('fiber')) {
      context.handle(_fiberMeta, fiber.isAcceptableOrUnknown(data['fiber']!, _fiberMeta));
    }
    if (data.containsKey('alcohol')) {
      context.handle(_alcoholMeta, alcohol.isAcceptableOrUnknown(data['alcohol']!, _alcoholMeta));
    }
    if (data.containsKey('salt')) {
      context.handle(_saltMeta, salt.isAcceptableOrUnknown(data['salt']!, _saltMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(_brandMeta, brand.isAcceptableOrUnknown(data['brand']!, _brandMeta));
    }
    if (data.containsKey('barcode')) {
      context.handle(_barcodeMeta, barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta));
    }
    if (data.containsKey('pack')) {
      context.handle(_packMeta, pack.isAcceptableOrUnknown(data['pack']!, _packMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Food map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Food(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      kcal: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}kcal'])!,
      protein: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}protein'])!,
      carbs: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}carbs'])!,
      fat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}fat'])!,
      fiber: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}fiber'])!,
      alcohol: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}alcohol'])!,
      salt: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}salt']),
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      brand: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}brand']),
      barcode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}barcode']),
      unit: $FoodsTable.$converterunit.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      ),
      state: $FoodsTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state'])!,
      ),
      source: $FoodsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      ),
      pack: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}pack']),
      foodGroup: $FoodsTable.$converterfoodGroupn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}food_group']),
      ),
    );
  }

  @override
  $FoodsTable createAlias(String alias) {
    return $FoodsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FoodUnit, String, String> $converterunit = const EnumNameConverter<FoodUnit>(
    FoodUnit.values,
  );
  static JsonTypeConverter2<FoodState, String, String> $converterstate = const EnumNameConverter<FoodState>(
    FoodState.values,
  );
  static JsonTypeConverter2<ValueSource, String, String> $convertersource = const EnumNameConverter<ValueSource>(
    ValueSource.values,
  );
  static JsonTypeConverter2<FoodGroup, String, String> $converterfoodGroup = const EnumNameConverter<FoodGroup>(
    FoodGroup.values,
  );
  static JsonTypeConverter2<FoodGroup?, String?, String?> $converterfoodGroupn = JsonTypeConverter2.asNullable(
    $converterfoodGroup,
  );
}

class Food extends DataClass implements Insertable<Food> {
  final String id;
  final int? deletedAt;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double alcohol;

  /// Gramy soli, `null` = nevie sa.
  final double? salt;
  final String name;
  final String? brand;
  final String? barcode;
  final FoodUnit unit;
  final FoodState state;
  final ValueSource source;

  /// Obsah celého balenia v [unit].
  final double? pack;

  /// `null` = nevie sa, skúsi sa podľa názvu.
  final FoodGroup? foodGroup;
  const Food({
    required this.id,
    this.deletedAt,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.alcohol,
    this.salt,
    required this.name,
    this.brand,
    this.barcode,
    required this.unit,
    required this.state,
    required this.source,
    this.pack,
    this.foodGroup,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['kcal'] = Variable<double>(kcal);
    map['protein'] = Variable<double>(protein);
    map['carbs'] = Variable<double>(carbs);
    map['fat'] = Variable<double>(fat);
    map['fiber'] = Variable<double>(fiber);
    map['alcohol'] = Variable<double>(alcohol);
    if (!nullToAbsent || salt != null) {
      map['salt'] = Variable<double>(salt);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || brand != null) {
      map['brand'] = Variable<String>(brand);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    {
      map['unit'] = Variable<String>($FoodsTable.$converterunit.toSql(unit));
    }
    {
      map['state'] = Variable<String>($FoodsTable.$converterstate.toSql(state));
    }
    {
      map['source'] = Variable<String>($FoodsTable.$convertersource.toSql(source));
    }
    if (!nullToAbsent || pack != null) {
      map['pack'] = Variable<double>(pack);
    }
    if (!nullToAbsent || foodGroup != null) {
      map['food_group'] = Variable<String>($FoodsTable.$converterfoodGroupn.toSql(foodGroup));
    }
    return map;
  }

  FoodsCompanion toCompanion(bool nullToAbsent) {
    return FoodsCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      kcal: Value(kcal),
      protein: Value(protein),
      carbs: Value(carbs),
      fat: Value(fat),
      fiber: Value(fiber),
      alcohol: Value(alcohol),
      salt: salt == null && nullToAbsent ? const Value.absent() : Value(salt),
      name: Value(name),
      brand: brand == null && nullToAbsent ? const Value.absent() : Value(brand),
      barcode: barcode == null && nullToAbsent ? const Value.absent() : Value(barcode),
      unit: Value(unit),
      state: Value(state),
      source: Value(source),
      pack: pack == null && nullToAbsent ? const Value.absent() : Value(pack),
      foodGroup: foodGroup == null && nullToAbsent ? const Value.absent() : Value(foodGroup),
    );
  }

  factory Food.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Food(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      kcal: serializer.fromJson<double>(json['kcal']),
      protein: serializer.fromJson<double>(json['protein']),
      carbs: serializer.fromJson<double>(json['carbs']),
      fat: serializer.fromJson<double>(json['fat']),
      fiber: serializer.fromJson<double>(json['fiber']),
      alcohol: serializer.fromJson<double>(json['alcohol']),
      salt: serializer.fromJson<double?>(json['salt']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String?>(json['brand']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      unit: $FoodsTable.$converterunit.fromJson(serializer.fromJson<String>(json['unit'])),
      state: $FoodsTable.$converterstate.fromJson(serializer.fromJson<String>(json['state'])),
      source: $FoodsTable.$convertersource.fromJson(serializer.fromJson<String>(json['source'])),
      pack: serializer.fromJson<double?>(json['pack']),
      foodGroup: $FoodsTable.$converterfoodGroupn.fromJson(serializer.fromJson<String?>(json['foodGroup'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'kcal': serializer.toJson<double>(kcal),
      'protein': serializer.toJson<double>(protein),
      'carbs': serializer.toJson<double>(carbs),
      'fat': serializer.toJson<double>(fat),
      'fiber': serializer.toJson<double>(fiber),
      'alcohol': serializer.toJson<double>(alcohol),
      'salt': serializer.toJson<double?>(salt),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String?>(brand),
      'barcode': serializer.toJson<String?>(barcode),
      'unit': serializer.toJson<String>($FoodsTable.$converterunit.toJson(unit)),
      'state': serializer.toJson<String>($FoodsTable.$converterstate.toJson(state)),
      'source': serializer.toJson<String>($FoodsTable.$convertersource.toJson(source)),
      'pack': serializer.toJson<double?>(pack),
      'foodGroup': serializer.toJson<String?>($FoodsTable.$converterfoodGroupn.toJson(foodGroup)),
    };
  }

  Food copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    double? kcal,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    double? alcohol,
    Value<double?> salt = const Value.absent(),
    String? name,
    Value<String?> brand = const Value.absent(),
    Value<String?> barcode = const Value.absent(),
    FoodUnit? unit,
    FoodState? state,
    ValueSource? source,
    Value<double?> pack = const Value.absent(),
    Value<FoodGroup?> foodGroup = const Value.absent(),
  }) => Food(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    kcal: kcal ?? this.kcal,
    protein: protein ?? this.protein,
    carbs: carbs ?? this.carbs,
    fat: fat ?? this.fat,
    fiber: fiber ?? this.fiber,
    alcohol: alcohol ?? this.alcohol,
    salt: salt.present ? salt.value : this.salt,
    name: name ?? this.name,
    brand: brand.present ? brand.value : this.brand,
    barcode: barcode.present ? barcode.value : this.barcode,
    unit: unit ?? this.unit,
    state: state ?? this.state,
    source: source ?? this.source,
    pack: pack.present ? pack.value : this.pack,
    foodGroup: foodGroup.present ? foodGroup.value : this.foodGroup,
  );
  Food copyWithCompanion(FoodsCompanion data) {
    return Food(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      kcal: data.kcal.present ? data.kcal.value : this.kcal,
      protein: data.protein.present ? data.protein.value : this.protein,
      carbs: data.carbs.present ? data.carbs.value : this.carbs,
      fat: data.fat.present ? data.fat.value : this.fat,
      fiber: data.fiber.present ? data.fiber.value : this.fiber,
      alcohol: data.alcohol.present ? data.alcohol.value : this.alcohol,
      salt: data.salt.present ? data.salt.value : this.salt,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      unit: data.unit.present ? data.unit.value : this.unit,
      state: data.state.present ? data.state.value : this.state,
      source: data.source.present ? data.source.value : this.source,
      pack: data.pack.present ? data.pack.value : this.pack,
      foodGroup: data.foodGroup.present ? data.foodGroup.value : this.foodGroup,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Food(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kcal: $kcal, ')
          ..write('protein: $protein, ')
          ..write('carbs: $carbs, ')
          ..write('fat: $fat, ')
          ..write('fiber: $fiber, ')
          ..write('alcohol: $alcohol, ')
          ..write('salt: $salt, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('barcode: $barcode, ')
          ..write('unit: $unit, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('pack: $pack, ')
          ..write('foodGroup: $foodGroup')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deletedAt,
    kcal,
    protein,
    carbs,
    fat,
    fiber,
    alcohol,
    salt,
    name,
    brand,
    barcode,
    unit,
    state,
    source,
    pack,
    foodGroup,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Food &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.kcal == this.kcal &&
          other.protein == this.protein &&
          other.carbs == this.carbs &&
          other.fat == this.fat &&
          other.fiber == this.fiber &&
          other.alcohol == this.alcohol &&
          other.salt == this.salt &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.barcode == this.barcode &&
          other.unit == this.unit &&
          other.state == this.state &&
          other.source == this.source &&
          other.pack == this.pack &&
          other.foodGroup == this.foodGroup);
}

class FoodsCompanion extends UpdateCompanion<Food> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<double> kcal;
  final Value<double> protein;
  final Value<double> carbs;
  final Value<double> fat;
  final Value<double> fiber;
  final Value<double> alcohol;
  final Value<double?> salt;
  final Value<String> name;
  final Value<String?> brand;
  final Value<String?> barcode;
  final Value<FoodUnit> unit;
  final Value<FoodState> state;
  final Value<ValueSource> source;
  final Value<double?> pack;
  final Value<FoodGroup?> foodGroup;
  final Value<int> rowid;
  const FoodsCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.kcal = const Value.absent(),
    this.protein = const Value.absent(),
    this.carbs = const Value.absent(),
    this.fat = const Value.absent(),
    this.fiber = const Value.absent(),
    this.alcohol = const Value.absent(),
    this.salt = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.barcode = const Value.absent(),
    this.unit = const Value.absent(),
    this.state = const Value.absent(),
    this.source = const Value.absent(),
    this.pack = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FoodsCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
    this.fiber = const Value.absent(),
    this.alcohol = const Value.absent(),
    this.salt = const Value.absent(),
    required String name,
    this.brand = const Value.absent(),
    this.barcode = const Value.absent(),
    this.unit = const Value.absent(),
    this.state = const Value.absent(),
    required ValueSource source,
    this.pack = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : kcal = Value(kcal),
       protein = Value(protein),
       carbs = Value(carbs),
       fat = Value(fat),
       name = Value(name),
       source = Value(source);
  static Insertable<Food> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<double>? kcal,
    Expression<double>? protein,
    Expression<double>? carbs,
    Expression<double>? fat,
    Expression<double>? fiber,
    Expression<double>? alcohol,
    Expression<double>? salt,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<String>? barcode,
    Expression<String>? unit,
    Expression<String>? state,
    Expression<String>? source,
    Expression<double>? pack,
    Expression<String>? foodGroup,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (kcal != null) 'kcal': kcal,
      if (protein != null) 'protein': protein,
      if (carbs != null) 'carbs': carbs,
      if (fat != null) 'fat': fat,
      if (fiber != null) 'fiber': fiber,
      if (alcohol != null) 'alcohol': alcohol,
      if (salt != null) 'salt': salt,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (barcode != null) 'barcode': barcode,
      if (unit != null) 'unit': unit,
      if (state != null) 'state': state,
      if (source != null) 'source': source,
      if (pack != null) 'pack': pack,
      if (foodGroup != null) 'food_group': foodGroup,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FoodsCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<double>? kcal,
    Value<double>? protein,
    Value<double>? carbs,
    Value<double>? fat,
    Value<double>? fiber,
    Value<double>? alcohol,
    Value<double?>? salt,
    Value<String>? name,
    Value<String?>? brand,
    Value<String?>? barcode,
    Value<FoodUnit>? unit,
    Value<FoodState>? state,
    Value<ValueSource>? source,
    Value<double?>? pack,
    Value<FoodGroup?>? foodGroup,
    Value<int>? rowid,
  }) {
    return FoodsCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      kcal: kcal ?? this.kcal,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
      alcohol: alcohol ?? this.alcohol,
      salt: salt ?? this.salt,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      barcode: barcode ?? this.barcode,
      unit: unit ?? this.unit,
      state: state ?? this.state,
      source: source ?? this.source,
      pack: pack ?? this.pack,
      foodGroup: foodGroup ?? this.foodGroup,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (kcal.present) {
      map['kcal'] = Variable<double>(kcal.value);
    }
    if (protein.present) {
      map['protein'] = Variable<double>(protein.value);
    }
    if (carbs.present) {
      map['carbs'] = Variable<double>(carbs.value);
    }
    if (fat.present) {
      map['fat'] = Variable<double>(fat.value);
    }
    if (fiber.present) {
      map['fiber'] = Variable<double>(fiber.value);
    }
    if (alcohol.present) {
      map['alcohol'] = Variable<double>(alcohol.value);
    }
    if (salt.present) {
      map['salt'] = Variable<double>(salt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>($FoodsTable.$converterunit.toSql(unit.value));
    }
    if (state.present) {
      map['state'] = Variable<String>($FoodsTable.$converterstate.toSql(state.value));
    }
    if (source.present) {
      map['source'] = Variable<String>($FoodsTable.$convertersource.toSql(source.value));
    }
    if (pack.present) {
      map['pack'] = Variable<double>(pack.value);
    }
    if (foodGroup.present) {
      map['food_group'] = Variable<String>($FoodsTable.$converterfoodGroupn.toSql(foodGroup.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoodsCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kcal: $kcal, ')
          ..write('protein: $protein, ')
          ..write('carbs: $carbs, ')
          ..write('fat: $fat, ')
          ..write('fiber: $fiber, ')
          ..write('alcohol: $alcohol, ')
          ..write('salt: $salt, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('barcode: $barcode, ')
          ..write('unit: $unit, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('pack: $pack, ')
          ..write('foodGroup: $foodGroup, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecipesTable extends Recipes with TableInfo<$RecipesTable, Recipe> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecipesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _cookedGramsMeta = const VerificationMeta('cookedGrams');
  @override
  late final GeneratedColumn<double> cookedGrams = GeneratedColumn<double>(
    'cooked_grams',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, deletedAt, name, cookedGrams];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recipes';
  @override
  VerificationContext validateIntegrity(Insertable<Recipe> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('cooked_grams')) {
      context.handle(_cookedGramsMeta, cookedGrams.isAcceptableOrUnknown(data['cooked_grams']!, _cookedGramsMeta));
    } else if (isInserting) {
      context.missing(_cookedGramsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Recipe map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Recipe(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      cookedGrams: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}cooked_grams'])!,
    );
  }

  @override
  $RecipesTable createAlias(String alias) {
    return $RecipesTable(attachedDatabase, alias);
  }
}

class Recipe extends DataClass implements Insertable<Recipe> {
  final String id;
  final int? deletedAt;
  final String name;
  final double cookedGrams;
  const Recipe({required this.id, this.deletedAt, required this.name, required this.cookedGrams});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    map['cooked_grams'] = Variable<double>(cookedGrams);
    return map;
  }

  RecipesCompanion toCompanion(bool nullToAbsent) {
    return RecipesCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      name: Value(name),
      cookedGrams: Value(cookedGrams),
    );
  }

  factory Recipe.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Recipe(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      cookedGrams: serializer.fromJson<double>(json['cookedGrams']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'cookedGrams': serializer.toJson<double>(cookedGrams),
    };
  }

  Recipe copyWith({String? id, Value<int?> deletedAt = const Value.absent(), String? name, double? cookedGrams}) =>
      Recipe(
        id: id ?? this.id,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        cookedGrams: cookedGrams ?? this.cookedGrams,
      );
  Recipe copyWithCompanion(RecipesCompanion data) {
    return Recipe(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      cookedGrams: data.cookedGrams.present ? data.cookedGrams.value : this.cookedGrams,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Recipe(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('cookedGrams: $cookedGrams')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deletedAt, name, cookedGrams);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Recipe &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.cookedGrams == this.cookedGrams);
}

class RecipesCompanion extends UpdateCompanion<Recipe> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<double> cookedGrams;
  final Value<int> rowid;
  const RecipesCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.cookedGrams = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecipesCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String name,
    required double cookedGrams,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       cookedGrams = Value(cookedGrams);
  static Insertable<Recipe> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<double>? cookedGrams,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (cookedGrams != null) 'cooked_grams': cookedGrams,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecipesCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<String>? name,
    Value<double>? cookedGrams,
    Value<int>? rowid,
  }) {
    return RecipesCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      cookedGrams: cookedGrams ?? this.cookedGrams,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (cookedGrams.present) {
      map['cooked_grams'] = Variable<double>(cookedGrams.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecipesCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('cookedGrams: $cookedGrams, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecipeItemsTable extends RecipeItems with TableInfo<$RecipeItemsTable, RecipeItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecipeItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recipeMeta = const VerificationMeta('recipe');
  @override
  late final GeneratedColumn<String> recipe = GeneratedColumn<String>(
    'recipe',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES recipes (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _foodMeta = const VerificationMeta('food');
  @override
  late final GeneratedColumn<String> food = GeneratedColumn<String>(
    'food',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES foods (id)'),
  );
  static const VerificationMeta _gramsMeta = const VerificationMeta('grams');
  @override
  late final GeneratedColumn<double> grams = GeneratedColumn<double>(
    'grams',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, deletedAt, recipe, food, grams];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recipe_items';
  @override
  VerificationContext validateIntegrity(Insertable<RecipeItem> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('recipe')) {
      context.handle(_recipeMeta, recipe.isAcceptableOrUnknown(data['recipe']!, _recipeMeta));
    } else if (isInserting) {
      context.missing(_recipeMeta);
    }
    if (data.containsKey('food')) {
      context.handle(_foodMeta, food.isAcceptableOrUnknown(data['food']!, _foodMeta));
    } else if (isInserting) {
      context.missing(_foodMeta);
    }
    if (data.containsKey('grams')) {
      context.handle(_gramsMeta, grams.isAcceptableOrUnknown(data['grams']!, _gramsMeta));
    } else if (isInserting) {
      context.missing(_gramsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecipeItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecipeItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      recipe: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}recipe'])!,
      food: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}food'])!,
      grams: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}grams'])!,
    );
  }

  @override
  $RecipeItemsTable createAlias(String alias) {
    return $RecipeItemsTable(attachedDatabase, alias);
  }
}

class RecipeItem extends DataClass implements Insertable<RecipeItem> {
  final String id;
  final int? deletedAt;
  final String recipe;
  final String food;
  final double grams;
  const RecipeItem({required this.id, this.deletedAt, required this.recipe, required this.food, required this.grams});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['recipe'] = Variable<String>(recipe);
    map['food'] = Variable<String>(food);
    map['grams'] = Variable<double>(grams);
    return map;
  }

  RecipeItemsCompanion toCompanion(bool nullToAbsent) {
    return RecipeItemsCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      recipe: Value(recipe),
      food: Value(food),
      grams: Value(grams),
    );
  }

  factory RecipeItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecipeItem(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      recipe: serializer.fromJson<String>(json['recipe']),
      food: serializer.fromJson<String>(json['food']),
      grams: serializer.fromJson<double>(json['grams']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'recipe': serializer.toJson<String>(recipe),
      'food': serializer.toJson<String>(food),
      'grams': serializer.toJson<double>(grams),
    };
  }

  RecipeItem copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    String? recipe,
    String? food,
    double? grams,
  }) => RecipeItem(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    recipe: recipe ?? this.recipe,
    food: food ?? this.food,
    grams: grams ?? this.grams,
  );
  RecipeItem copyWithCompanion(RecipeItemsCompanion data) {
    return RecipeItem(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      recipe: data.recipe.present ? data.recipe.value : this.recipe,
      food: data.food.present ? data.food.value : this.food,
      grams: data.grams.present ? data.grams.value : this.grams,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecipeItem(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('recipe: $recipe, ')
          ..write('food: $food, ')
          ..write('grams: $grams')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deletedAt, recipe, food, grams);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecipeItem &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.recipe == this.recipe &&
          other.food == this.food &&
          other.grams == this.grams);
}

class RecipeItemsCompanion extends UpdateCompanion<RecipeItem> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<String> recipe;
  final Value<String> food;
  final Value<double> grams;
  final Value<int> rowid;
  const RecipeItemsCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.recipe = const Value.absent(),
    this.food = const Value.absent(),
    this.grams = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecipeItemsCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String recipe,
    required String food,
    required double grams,
    this.rowid = const Value.absent(),
  }) : recipe = Value(recipe),
       food = Value(food),
       grams = Value(grams);
  static Insertable<RecipeItem> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<String>? recipe,
    Expression<String>? food,
    Expression<double>? grams,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (recipe != null) 'recipe': recipe,
      if (food != null) 'food': food,
      if (grams != null) 'grams': grams,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecipeItemsCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<String>? recipe,
    Value<String>? food,
    Value<double>? grams,
    Value<int>? rowid,
  }) {
    return RecipeItemsCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      recipe: recipe ?? this.recipe,
      food: food ?? this.food,
      grams: grams ?? this.grams,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (recipe.present) {
      map['recipe'] = Variable<String>(recipe.value);
    }
    if (food.present) {
      map['food'] = Variable<String>(food.value);
    }
    if (grams.present) {
      map['grams'] = Variable<double>(grams.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecipeItemsCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('recipe: $recipe, ')
          ..write('food: $food, ')
          ..write('grams: $grams, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MealsTable extends Meals with TableInfo<$MealsTable, Meal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MealsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _utcOffsetMinMeta = const VerificationMeta('utcOffsetMin');
  @override
  late final GeneratedColumn<int> utcOffsetMin = GeneratedColumn<int>(
    'utc_offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DayPart, String> part = GeneratedColumn<String>(
    'part',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<DayPart>($MealsTable.$converterpart);
  static const VerificationMeta _originalTextMeta = const VerificationMeta('originalText');
  @override
  late final GeneratedColumn<String> originalText = GeneratedColumn<String>(
    'original_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MealStatus, String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<MealStatus>($MealsTable.$converterstatus);
  static const VerificationMeta _questionMeta = const VerificationMeta('question');
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeKnownMeta = const VerificationMeta('timeKnown');
  @override
  late final GeneratedColumn<bool> timeKnown = GeneratedColumn<bool>(
    'time_known',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("time_known" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dayChosenMeta = const VerificationMeta('dayChosen');
  @override
  late final GeneratedColumn<bool> dayChosen = GeneratedColumn<bool>(
    'day_chosen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("day_chosen" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LlmFailure?, String> failure = GeneratedColumn<String>(
    'failure',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<LlmFailure?>($MealsTable.$converterfailuren);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deletedAt,
    at,
    utcOffsetMin,
    day,
    part,
    originalText,
    status,
    question,
    timeKnown,
    dayChosen,
    failure,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meals';
  @override
  VerificationContext validateIntegrity(Insertable<Meal> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('utc_offset_min')) {
      context.handle(_utcOffsetMinMeta, utcOffsetMin.isAcceptableOrUnknown(data['utc_offset_min']!, _utcOffsetMinMeta));
    } else if (isInserting) {
      context.missing(_utcOffsetMinMeta);
    }
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('original_text')) {
      context.handle(_originalTextMeta, originalText.isAcceptableOrUnknown(data['original_text']!, _originalTextMeta));
    }
    if (data.containsKey('question')) {
      context.handle(_questionMeta, question.isAcceptableOrUnknown(data['question']!, _questionMeta));
    }
    if (data.containsKey('time_known')) {
      context.handle(_timeKnownMeta, timeKnown.isAcceptableOrUnknown(data['time_known']!, _timeKnownMeta));
    }
    if (data.containsKey('day_chosen')) {
      context.handle(_dayChosenMeta, dayChosen.isAcceptableOrUnknown(data['day_chosen']!, _dayChosenMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Meal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Meal(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      at: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}at'])!,
      utcOffsetMin: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}utc_offset_min'])!,
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      part: $MealsTable.$converterpart.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}part'])!,
      ),
      originalText: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}original_text']),
      status: $MealsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      ),
      question: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}question']),
      timeKnown: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}time_known'])!,
      dayChosen: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}day_chosen'])!,
      failure: $MealsTable.$converterfailuren.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}failure']),
      ),
    );
  }

  @override
  $MealsTable createAlias(String alias) {
    return $MealsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DayPart, String, String> $converterpart = const EnumNameConverter<DayPart>(DayPart.values);
  static JsonTypeConverter2<MealStatus, String, String> $converterstatus = const EnumNameConverter<MealStatus>(
    MealStatus.values,
  );
  static JsonTypeConverter2<LlmFailure, String, String> $converterfailure = const EnumNameConverter<LlmFailure>(
    LlmFailure.values,
  );
  static JsonTypeConverter2<LlmFailure?, String?, String?> $converterfailuren = JsonTypeConverter2.asNullable(
    $converterfailure,
  );
}

class Meal extends DataClass implements Insertable<Meal> {
  final String id;
  final int? deletedAt;
  final int at;
  final int utcOffsetMin;
  final String day;
  final DayPart part;
  final String? originalText;
  final MealStatus status;

  /// Otázka modelu, na ktorú používateľ ešte neodpovedal.
  final String? question;

  /// Čas jedla už určil model alebo používateľ, ďalšie spracovanie ho nemení.
  final bool timeKnown;

  /// Deň vybral používateľ pri zápise staršieho dňa, zo správy sa berie len hodina.
  final bool dayChosen;

  /// Chyba, pre ktorú sa čakajúce jedlo samo znova neposiela. Skúsi to až používateľ.
  final LlmFailure? failure;
  const Meal({
    required this.id,
    this.deletedAt,
    required this.at,
    required this.utcOffsetMin,
    required this.day,
    required this.part,
    this.originalText,
    required this.status,
    this.question,
    required this.timeKnown,
    required this.dayChosen,
    this.failure,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['at'] = Variable<int>(at);
    map['utc_offset_min'] = Variable<int>(utcOffsetMin);
    map['day'] = Variable<String>(day);
    {
      map['part'] = Variable<String>($MealsTable.$converterpart.toSql(part));
    }
    if (!nullToAbsent || originalText != null) {
      map['original_text'] = Variable<String>(originalText);
    }
    {
      map['status'] = Variable<String>($MealsTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || question != null) {
      map['question'] = Variable<String>(question);
    }
    map['time_known'] = Variable<bool>(timeKnown);
    map['day_chosen'] = Variable<bool>(dayChosen);
    if (!nullToAbsent || failure != null) {
      map['failure'] = Variable<String>($MealsTable.$converterfailuren.toSql(failure));
    }
    return map;
  }

  MealsCompanion toCompanion(bool nullToAbsent) {
    return MealsCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      at: Value(at),
      utcOffsetMin: Value(utcOffsetMin),
      day: Value(day),
      part: Value(part),
      originalText: originalText == null && nullToAbsent ? const Value.absent() : Value(originalText),
      status: Value(status),
      question: question == null && nullToAbsent ? const Value.absent() : Value(question),
      timeKnown: Value(timeKnown),
      dayChosen: Value(dayChosen),
      failure: failure == null && nullToAbsent ? const Value.absent() : Value(failure),
    );
  }

  factory Meal.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Meal(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      at: serializer.fromJson<int>(json['at']),
      utcOffsetMin: serializer.fromJson<int>(json['utcOffsetMin']),
      day: serializer.fromJson<String>(json['day']),
      part: $MealsTable.$converterpart.fromJson(serializer.fromJson<String>(json['part'])),
      originalText: serializer.fromJson<String?>(json['originalText']),
      status: $MealsTable.$converterstatus.fromJson(serializer.fromJson<String>(json['status'])),
      question: serializer.fromJson<String?>(json['question']),
      timeKnown: serializer.fromJson<bool>(json['timeKnown']),
      dayChosen: serializer.fromJson<bool>(json['dayChosen']),
      failure: $MealsTable.$converterfailuren.fromJson(serializer.fromJson<String?>(json['failure'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'at': serializer.toJson<int>(at),
      'utcOffsetMin': serializer.toJson<int>(utcOffsetMin),
      'day': serializer.toJson<String>(day),
      'part': serializer.toJson<String>($MealsTable.$converterpart.toJson(part)),
      'originalText': serializer.toJson<String?>(originalText),
      'status': serializer.toJson<String>($MealsTable.$converterstatus.toJson(status)),
      'question': serializer.toJson<String?>(question),
      'timeKnown': serializer.toJson<bool>(timeKnown),
      'dayChosen': serializer.toJson<bool>(dayChosen),
      'failure': serializer.toJson<String?>($MealsTable.$converterfailuren.toJson(failure)),
    };
  }

  Meal copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    int? at,
    int? utcOffsetMin,
    String? day,
    DayPart? part,
    Value<String?> originalText = const Value.absent(),
    MealStatus? status,
    Value<String?> question = const Value.absent(),
    bool? timeKnown,
    bool? dayChosen,
    Value<LlmFailure?> failure = const Value.absent(),
  }) => Meal(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    at: at ?? this.at,
    utcOffsetMin: utcOffsetMin ?? this.utcOffsetMin,
    day: day ?? this.day,
    part: part ?? this.part,
    originalText: originalText.present ? originalText.value : this.originalText,
    status: status ?? this.status,
    question: question.present ? question.value : this.question,
    timeKnown: timeKnown ?? this.timeKnown,
    dayChosen: dayChosen ?? this.dayChosen,
    failure: failure.present ? failure.value : this.failure,
  );
  Meal copyWithCompanion(MealsCompanion data) {
    return Meal(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      at: data.at.present ? data.at.value : this.at,
      utcOffsetMin: data.utcOffsetMin.present ? data.utcOffsetMin.value : this.utcOffsetMin,
      day: data.day.present ? data.day.value : this.day,
      part: data.part.present ? data.part.value : this.part,
      originalText: data.originalText.present ? data.originalText.value : this.originalText,
      status: data.status.present ? data.status.value : this.status,
      question: data.question.present ? data.question.value : this.question,
      timeKnown: data.timeKnown.present ? data.timeKnown.value : this.timeKnown,
      dayChosen: data.dayChosen.present ? data.dayChosen.value : this.dayChosen,
      failure: data.failure.present ? data.failure.value : this.failure,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Meal(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('at: $at, ')
          ..write('utcOffsetMin: $utcOffsetMin, ')
          ..write('day: $day, ')
          ..write('part: $part, ')
          ..write('originalText: $originalText, ')
          ..write('status: $status, ')
          ..write('question: $question, ')
          ..write('timeKnown: $timeKnown, ')
          ..write('dayChosen: $dayChosen, ')
          ..write('failure: $failure')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deletedAt,
    at,
    utcOffsetMin,
    day,
    part,
    originalText,
    status,
    question,
    timeKnown,
    dayChosen,
    failure,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Meal &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.at == this.at &&
          other.utcOffsetMin == this.utcOffsetMin &&
          other.day == this.day &&
          other.part == this.part &&
          other.originalText == this.originalText &&
          other.status == this.status &&
          other.question == this.question &&
          other.timeKnown == this.timeKnown &&
          other.dayChosen == this.dayChosen &&
          other.failure == this.failure);
}

class MealsCompanion extends UpdateCompanion<Meal> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<int> at;
  final Value<int> utcOffsetMin;
  final Value<String> day;
  final Value<DayPart> part;
  final Value<String?> originalText;
  final Value<MealStatus> status;
  final Value<String?> question;
  final Value<bool> timeKnown;
  final Value<bool> dayChosen;
  final Value<LlmFailure?> failure;
  final Value<int> rowid;
  const MealsCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.at = const Value.absent(),
    this.utcOffsetMin = const Value.absent(),
    this.day = const Value.absent(),
    this.part = const Value.absent(),
    this.originalText = const Value.absent(),
    this.status = const Value.absent(),
    this.question = const Value.absent(),
    this.timeKnown = const Value.absent(),
    this.dayChosen = const Value.absent(),
    this.failure = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MealsCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required int at,
    required int utcOffsetMin,
    required String day,
    required DayPart part,
    this.originalText = const Value.absent(),
    required MealStatus status,
    this.question = const Value.absent(),
    this.timeKnown = const Value.absent(),
    this.dayChosen = const Value.absent(),
    this.failure = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : at = Value(at),
       utcOffsetMin = Value(utcOffsetMin),
       day = Value(day),
       part = Value(part),
       status = Value(status);
  static Insertable<Meal> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<int>? at,
    Expression<int>? utcOffsetMin,
    Expression<String>? day,
    Expression<String>? part,
    Expression<String>? originalText,
    Expression<String>? status,
    Expression<String>? question,
    Expression<bool>? timeKnown,
    Expression<bool>? dayChosen,
    Expression<String>? failure,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (at != null) 'at': at,
      if (utcOffsetMin != null) 'utc_offset_min': utcOffsetMin,
      if (day != null) 'day': day,
      if (part != null) 'part': part,
      if (originalText != null) 'original_text': originalText,
      if (status != null) 'status': status,
      if (question != null) 'question': question,
      if (timeKnown != null) 'time_known': timeKnown,
      if (dayChosen != null) 'day_chosen': dayChosen,
      if (failure != null) 'failure': failure,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MealsCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<int>? at,
    Value<int>? utcOffsetMin,
    Value<String>? day,
    Value<DayPart>? part,
    Value<String?>? originalText,
    Value<MealStatus>? status,
    Value<String?>? question,
    Value<bool>? timeKnown,
    Value<bool>? dayChosen,
    Value<LlmFailure?>? failure,
    Value<int>? rowid,
  }) {
    return MealsCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      at: at ?? this.at,
      utcOffsetMin: utcOffsetMin ?? this.utcOffsetMin,
      day: day ?? this.day,
      part: part ?? this.part,
      originalText: originalText ?? this.originalText,
      status: status ?? this.status,
      question: question ?? this.question,
      timeKnown: timeKnown ?? this.timeKnown,
      dayChosen: dayChosen ?? this.dayChosen,
      failure: failure ?? this.failure,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (utcOffsetMin.present) {
      map['utc_offset_min'] = Variable<int>(utcOffsetMin.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (part.present) {
      map['part'] = Variable<String>($MealsTable.$converterpart.toSql(part.value));
    }
    if (originalText.present) {
      map['original_text'] = Variable<String>(originalText.value);
    }
    if (status.present) {
      map['status'] = Variable<String>($MealsTable.$converterstatus.toSql(status.value));
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (timeKnown.present) {
      map['time_known'] = Variable<bool>(timeKnown.value);
    }
    if (dayChosen.present) {
      map['day_chosen'] = Variable<bool>(dayChosen.value);
    }
    if (failure.present) {
      map['failure'] = Variable<String>($MealsTable.$converterfailuren.toSql(failure.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MealsCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('at: $at, ')
          ..write('utcOffsetMin: $utcOffsetMin, ')
          ..write('day: $day, ')
          ..write('part: $part, ')
          ..write('originalText: $originalText, ')
          ..write('status: $status, ')
          ..write('question: $question, ')
          ..write('timeKnown: $timeKnown, ')
          ..write('dayChosen: $dayChosen, ')
          ..write('failure: $failure, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MealItemsTable extends MealItems with TableInfo<$MealItemsTable, MealItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MealItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kcalMeta = const VerificationMeta('kcal');
  @override
  late final GeneratedColumn<double> kcal = GeneratedColumn<double>(
    'kcal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinMeta = const VerificationMeta('protein');
  @override
  late final GeneratedColumn<double> protein = GeneratedColumn<double>(
    'protein',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carbsMeta = const VerificationMeta('carbs');
  @override
  late final GeneratedColumn<double> carbs = GeneratedColumn<double>(
    'carbs',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fatMeta = const VerificationMeta('fat');
  @override
  late final GeneratedColumn<double> fat = GeneratedColumn<double>(
    'fat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fiberMeta = const VerificationMeta('fiber');
  @override
  late final GeneratedColumn<double> fiber = GeneratedColumn<double>(
    'fiber',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _alcoholMeta = const VerificationMeta('alcohol');
  @override
  late final GeneratedColumn<double> alcohol = GeneratedColumn<double>(
    'alcohol',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _saltMeta = const VerificationMeta('salt');
  @override
  late final GeneratedColumn<double> salt = GeneratedColumn<double>(
    'salt',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mealMeta = const VerificationMeta('meal');
  @override
  late final GeneratedColumn<String> meal = GeneratedColumn<String>(
    'meal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES meals (id) ON DELETE CASCADE'),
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
  static const VerificationMeta _gramsMeta = const VerificationMeta('grams');
  @override
  late final GeneratedColumn<double> grams = GeneratedColumn<double>(
    'grams',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodUnit, String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('g'),
  ).withConverter<FoodUnit>($MealItemsTable.$converterunit);
  static const VerificationMeta _gramsMinMeta = const VerificationMeta('gramsMin');
  @override
  late final GeneratedColumn<double> gramsMin = GeneratedColumn<double>(
    'grams_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gramsMaxMeta = const VerificationMeta('gramsMax');
  @override
  late final GeneratedColumn<double> gramsMax = GeneratedColumn<double>(
    'grams_max',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodState, String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('asEaten'),
  ).withConverter<FoodState>($MealItemsTable.$converterstate);
  @override
  late final GeneratedColumnWithTypeConverter<ValueSource, String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ValueSource>($MealItemsTable.$convertersource);
  static const VerificationMeta _confidenceMeta = const VerificationMeta('confidence');
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editedMeta = const VerificationMeta('edited');
  @override
  late final GeneratedColumn<bool> edited = GeneratedColumn<bool>(
    'edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("edited" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _foodMeta = const VerificationMeta('food');
  @override
  late final GeneratedColumn<String> food = GeneratedColumn<String>(
    'food',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodGroup?, String> foodGroup = GeneratedColumn<String>(
    'food_group',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<FoodGroup?>($MealItemsTable.$converterfoodGroupn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deletedAt,
    kcal,
    protein,
    carbs,
    fat,
    fiber,
    alcohol,
    salt,
    meal,
    name,
    grams,
    unit,
    gramsMin,
    gramsMax,
    state,
    source,
    confidence,
    edited,
    food,
    foodGroup,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meal_items';
  @override
  VerificationContext validateIntegrity(Insertable<MealItem> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('kcal')) {
      context.handle(_kcalMeta, kcal.isAcceptableOrUnknown(data['kcal']!, _kcalMeta));
    } else if (isInserting) {
      context.missing(_kcalMeta);
    }
    if (data.containsKey('protein')) {
      context.handle(_proteinMeta, protein.isAcceptableOrUnknown(data['protein']!, _proteinMeta));
    } else if (isInserting) {
      context.missing(_proteinMeta);
    }
    if (data.containsKey('carbs')) {
      context.handle(_carbsMeta, carbs.isAcceptableOrUnknown(data['carbs']!, _carbsMeta));
    } else if (isInserting) {
      context.missing(_carbsMeta);
    }
    if (data.containsKey('fat')) {
      context.handle(_fatMeta, fat.isAcceptableOrUnknown(data['fat']!, _fatMeta));
    } else if (isInserting) {
      context.missing(_fatMeta);
    }
    if (data.containsKey('fiber')) {
      context.handle(_fiberMeta, fiber.isAcceptableOrUnknown(data['fiber']!, _fiberMeta));
    }
    if (data.containsKey('alcohol')) {
      context.handle(_alcoholMeta, alcohol.isAcceptableOrUnknown(data['alcohol']!, _alcoholMeta));
    }
    if (data.containsKey('salt')) {
      context.handle(_saltMeta, salt.isAcceptableOrUnknown(data['salt']!, _saltMeta));
    }
    if (data.containsKey('meal')) {
      context.handle(_mealMeta, meal.isAcceptableOrUnknown(data['meal']!, _mealMeta));
    } else if (isInserting) {
      context.missing(_mealMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('grams')) {
      context.handle(_gramsMeta, grams.isAcceptableOrUnknown(data['grams']!, _gramsMeta));
    } else if (isInserting) {
      context.missing(_gramsMeta);
    }
    if (data.containsKey('grams_min')) {
      context.handle(_gramsMinMeta, gramsMin.isAcceptableOrUnknown(data['grams_min']!, _gramsMinMeta));
    }
    if (data.containsKey('grams_max')) {
      context.handle(_gramsMaxMeta, gramsMax.isAcceptableOrUnknown(data['grams_max']!, _gramsMaxMeta));
    }
    if (data.containsKey('confidence')) {
      context.handle(_confidenceMeta, confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta));
    }
    if (data.containsKey('edited')) {
      context.handle(_editedMeta, edited.isAcceptableOrUnknown(data['edited']!, _editedMeta));
    }
    if (data.containsKey('food')) {
      context.handle(_foodMeta, food.isAcceptableOrUnknown(data['food']!, _foodMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MealItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MealItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      kcal: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}kcal'])!,
      protein: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}protein'])!,
      carbs: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}carbs'])!,
      fat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}fat'])!,
      fiber: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}fiber'])!,
      alcohol: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}alcohol'])!,
      salt: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}salt']),
      meal: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}meal'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      grams: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}grams'])!,
      unit: $MealItemsTable.$converterunit.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      ),
      gramsMin: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}grams_min']),
      gramsMax: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}grams_max']),
      state: $MealItemsTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state'])!,
      ),
      source: $MealItemsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      ),
      confidence: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}confidence']),
      edited: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}edited'])!,
      food: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}food']),
      foodGroup: $MealItemsTable.$converterfoodGroupn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}food_group']),
      ),
    );
  }

  @override
  $MealItemsTable createAlias(String alias) {
    return $MealItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FoodUnit, String, String> $converterunit = const EnumNameConverter<FoodUnit>(
    FoodUnit.values,
  );
  static JsonTypeConverter2<FoodState, String, String> $converterstate = const EnumNameConverter<FoodState>(
    FoodState.values,
  );
  static JsonTypeConverter2<ValueSource, String, String> $convertersource = const EnumNameConverter<ValueSource>(
    ValueSource.values,
  );
  static JsonTypeConverter2<FoodGroup, String, String> $converterfoodGroup = const EnumNameConverter<FoodGroup>(
    FoodGroup.values,
  );
  static JsonTypeConverter2<FoodGroup?, String?, String?> $converterfoodGroupn = JsonTypeConverter2.asNullable(
    $converterfoodGroup,
  );
}

class MealItem extends DataClass implements Insertable<MealItem> {
  final String id;
  final int? deletedAt;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double alcohol;

  /// Gramy soli, `null` = nevie sa.
  final double? salt;
  final String meal;
  final String name;

  /// Množstvo v [unit].
  final double grams;
  final FoodUnit unit;
  final double? gramsMin;
  final double? gramsMax;
  final FoodState state;
  final ValueSource source;
  final double? confidence;

  /// Položku pridal, opravil alebo odobral používateľ, ďalšie spracovanie ju nemení.
  final bool edited;

  /// Potravina, do ktorej sa hodnoty položky už uložili. Bez cudzieho kľúča: zmazaná potravina sa nemá vrátiť.
  final String? food;

  /// Skupinu určila AI, databáza výrobkov alebo názov v čase zápisu, preto platí aj po zmene jazyka.
  /// `null` = nevie sa, skúsi sa podľa názvu.
  final FoodGroup? foodGroup;
  const MealItem({
    required this.id,
    this.deletedAt,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.alcohol,
    this.salt,
    required this.meal,
    required this.name,
    required this.grams,
    required this.unit,
    this.gramsMin,
    this.gramsMax,
    required this.state,
    required this.source,
    this.confidence,
    required this.edited,
    this.food,
    this.foodGroup,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['kcal'] = Variable<double>(kcal);
    map['protein'] = Variable<double>(protein);
    map['carbs'] = Variable<double>(carbs);
    map['fat'] = Variable<double>(fat);
    map['fiber'] = Variable<double>(fiber);
    map['alcohol'] = Variable<double>(alcohol);
    if (!nullToAbsent || salt != null) {
      map['salt'] = Variable<double>(salt);
    }
    map['meal'] = Variable<String>(meal);
    map['name'] = Variable<String>(name);
    map['grams'] = Variable<double>(grams);
    {
      map['unit'] = Variable<String>($MealItemsTable.$converterunit.toSql(unit));
    }
    if (!nullToAbsent || gramsMin != null) {
      map['grams_min'] = Variable<double>(gramsMin);
    }
    if (!nullToAbsent || gramsMax != null) {
      map['grams_max'] = Variable<double>(gramsMax);
    }
    {
      map['state'] = Variable<String>($MealItemsTable.$converterstate.toSql(state));
    }
    {
      map['source'] = Variable<String>($MealItemsTable.$convertersource.toSql(source));
    }
    if (!nullToAbsent || confidence != null) {
      map['confidence'] = Variable<double>(confidence);
    }
    map['edited'] = Variable<bool>(edited);
    if (!nullToAbsent || food != null) {
      map['food'] = Variable<String>(food);
    }
    if (!nullToAbsent || foodGroup != null) {
      map['food_group'] = Variable<String>($MealItemsTable.$converterfoodGroupn.toSql(foodGroup));
    }
    return map;
  }

  MealItemsCompanion toCompanion(bool nullToAbsent) {
    return MealItemsCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      kcal: Value(kcal),
      protein: Value(protein),
      carbs: Value(carbs),
      fat: Value(fat),
      fiber: Value(fiber),
      alcohol: Value(alcohol),
      salt: salt == null && nullToAbsent ? const Value.absent() : Value(salt),
      meal: Value(meal),
      name: Value(name),
      grams: Value(grams),
      unit: Value(unit),
      gramsMin: gramsMin == null && nullToAbsent ? const Value.absent() : Value(gramsMin),
      gramsMax: gramsMax == null && nullToAbsent ? const Value.absent() : Value(gramsMax),
      state: Value(state),
      source: Value(source),
      confidence: confidence == null && nullToAbsent ? const Value.absent() : Value(confidence),
      edited: Value(edited),
      food: food == null && nullToAbsent ? const Value.absent() : Value(food),
      foodGroup: foodGroup == null && nullToAbsent ? const Value.absent() : Value(foodGroup),
    );
  }

  factory MealItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MealItem(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      kcal: serializer.fromJson<double>(json['kcal']),
      protein: serializer.fromJson<double>(json['protein']),
      carbs: serializer.fromJson<double>(json['carbs']),
      fat: serializer.fromJson<double>(json['fat']),
      fiber: serializer.fromJson<double>(json['fiber']),
      alcohol: serializer.fromJson<double>(json['alcohol']),
      salt: serializer.fromJson<double?>(json['salt']),
      meal: serializer.fromJson<String>(json['meal']),
      name: serializer.fromJson<String>(json['name']),
      grams: serializer.fromJson<double>(json['grams']),
      unit: $MealItemsTable.$converterunit.fromJson(serializer.fromJson<String>(json['unit'])),
      gramsMin: serializer.fromJson<double?>(json['gramsMin']),
      gramsMax: serializer.fromJson<double?>(json['gramsMax']),
      state: $MealItemsTable.$converterstate.fromJson(serializer.fromJson<String>(json['state'])),
      source: $MealItemsTable.$convertersource.fromJson(serializer.fromJson<String>(json['source'])),
      confidence: serializer.fromJson<double?>(json['confidence']),
      edited: serializer.fromJson<bool>(json['edited']),
      food: serializer.fromJson<String?>(json['food']),
      foodGroup: $MealItemsTable.$converterfoodGroupn.fromJson(serializer.fromJson<String?>(json['foodGroup'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'kcal': serializer.toJson<double>(kcal),
      'protein': serializer.toJson<double>(protein),
      'carbs': serializer.toJson<double>(carbs),
      'fat': serializer.toJson<double>(fat),
      'fiber': serializer.toJson<double>(fiber),
      'alcohol': serializer.toJson<double>(alcohol),
      'salt': serializer.toJson<double?>(salt),
      'meal': serializer.toJson<String>(meal),
      'name': serializer.toJson<String>(name),
      'grams': serializer.toJson<double>(grams),
      'unit': serializer.toJson<String>($MealItemsTable.$converterunit.toJson(unit)),
      'gramsMin': serializer.toJson<double?>(gramsMin),
      'gramsMax': serializer.toJson<double?>(gramsMax),
      'state': serializer.toJson<String>($MealItemsTable.$converterstate.toJson(state)),
      'source': serializer.toJson<String>($MealItemsTable.$convertersource.toJson(source)),
      'confidence': serializer.toJson<double?>(confidence),
      'edited': serializer.toJson<bool>(edited),
      'food': serializer.toJson<String?>(food),
      'foodGroup': serializer.toJson<String?>($MealItemsTable.$converterfoodGroupn.toJson(foodGroup)),
    };
  }

  MealItem copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    double? kcal,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    double? alcohol,
    Value<double?> salt = const Value.absent(),
    String? meal,
    String? name,
    double? grams,
    FoodUnit? unit,
    Value<double?> gramsMin = const Value.absent(),
    Value<double?> gramsMax = const Value.absent(),
    FoodState? state,
    ValueSource? source,
    Value<double?> confidence = const Value.absent(),
    bool? edited,
    Value<String?> food = const Value.absent(),
    Value<FoodGroup?> foodGroup = const Value.absent(),
  }) => MealItem(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    kcal: kcal ?? this.kcal,
    protein: protein ?? this.protein,
    carbs: carbs ?? this.carbs,
    fat: fat ?? this.fat,
    fiber: fiber ?? this.fiber,
    alcohol: alcohol ?? this.alcohol,
    salt: salt.present ? salt.value : this.salt,
    meal: meal ?? this.meal,
    name: name ?? this.name,
    grams: grams ?? this.grams,
    unit: unit ?? this.unit,
    gramsMin: gramsMin.present ? gramsMin.value : this.gramsMin,
    gramsMax: gramsMax.present ? gramsMax.value : this.gramsMax,
    state: state ?? this.state,
    source: source ?? this.source,
    confidence: confidence.present ? confidence.value : this.confidence,
    edited: edited ?? this.edited,
    food: food.present ? food.value : this.food,
    foodGroup: foodGroup.present ? foodGroup.value : this.foodGroup,
  );
  MealItem copyWithCompanion(MealItemsCompanion data) {
    return MealItem(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      kcal: data.kcal.present ? data.kcal.value : this.kcal,
      protein: data.protein.present ? data.protein.value : this.protein,
      carbs: data.carbs.present ? data.carbs.value : this.carbs,
      fat: data.fat.present ? data.fat.value : this.fat,
      fiber: data.fiber.present ? data.fiber.value : this.fiber,
      alcohol: data.alcohol.present ? data.alcohol.value : this.alcohol,
      salt: data.salt.present ? data.salt.value : this.salt,
      meal: data.meal.present ? data.meal.value : this.meal,
      name: data.name.present ? data.name.value : this.name,
      grams: data.grams.present ? data.grams.value : this.grams,
      unit: data.unit.present ? data.unit.value : this.unit,
      gramsMin: data.gramsMin.present ? data.gramsMin.value : this.gramsMin,
      gramsMax: data.gramsMax.present ? data.gramsMax.value : this.gramsMax,
      state: data.state.present ? data.state.value : this.state,
      source: data.source.present ? data.source.value : this.source,
      confidence: data.confidence.present ? data.confidence.value : this.confidence,
      edited: data.edited.present ? data.edited.value : this.edited,
      food: data.food.present ? data.food.value : this.food,
      foodGroup: data.foodGroup.present ? data.foodGroup.value : this.foodGroup,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MealItem(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kcal: $kcal, ')
          ..write('protein: $protein, ')
          ..write('carbs: $carbs, ')
          ..write('fat: $fat, ')
          ..write('fiber: $fiber, ')
          ..write('alcohol: $alcohol, ')
          ..write('salt: $salt, ')
          ..write('meal: $meal, ')
          ..write('name: $name, ')
          ..write('grams: $grams, ')
          ..write('unit: $unit, ')
          ..write('gramsMin: $gramsMin, ')
          ..write('gramsMax: $gramsMax, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('confidence: $confidence, ')
          ..write('edited: $edited, ')
          ..write('food: $food, ')
          ..write('foodGroup: $foodGroup')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    deletedAt,
    kcal,
    protein,
    carbs,
    fat,
    fiber,
    alcohol,
    salt,
    meal,
    name,
    grams,
    unit,
    gramsMin,
    gramsMax,
    state,
    source,
    confidence,
    edited,
    food,
    foodGroup,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MealItem &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.kcal == this.kcal &&
          other.protein == this.protein &&
          other.carbs == this.carbs &&
          other.fat == this.fat &&
          other.fiber == this.fiber &&
          other.alcohol == this.alcohol &&
          other.salt == this.salt &&
          other.meal == this.meal &&
          other.name == this.name &&
          other.grams == this.grams &&
          other.unit == this.unit &&
          other.gramsMin == this.gramsMin &&
          other.gramsMax == this.gramsMax &&
          other.state == this.state &&
          other.source == this.source &&
          other.confidence == this.confidence &&
          other.edited == this.edited &&
          other.food == this.food &&
          other.foodGroup == this.foodGroup);
}

class MealItemsCompanion extends UpdateCompanion<MealItem> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<double> kcal;
  final Value<double> protein;
  final Value<double> carbs;
  final Value<double> fat;
  final Value<double> fiber;
  final Value<double> alcohol;
  final Value<double?> salt;
  final Value<String> meal;
  final Value<String> name;
  final Value<double> grams;
  final Value<FoodUnit> unit;
  final Value<double?> gramsMin;
  final Value<double?> gramsMax;
  final Value<FoodState> state;
  final Value<ValueSource> source;
  final Value<double?> confidence;
  final Value<bool> edited;
  final Value<String?> food;
  final Value<FoodGroup?> foodGroup;
  final Value<int> rowid;
  const MealItemsCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.kcal = const Value.absent(),
    this.protein = const Value.absent(),
    this.carbs = const Value.absent(),
    this.fat = const Value.absent(),
    this.fiber = const Value.absent(),
    this.alcohol = const Value.absent(),
    this.salt = const Value.absent(),
    this.meal = const Value.absent(),
    this.name = const Value.absent(),
    this.grams = const Value.absent(),
    this.unit = const Value.absent(),
    this.gramsMin = const Value.absent(),
    this.gramsMax = const Value.absent(),
    this.state = const Value.absent(),
    this.source = const Value.absent(),
    this.confidence = const Value.absent(),
    this.edited = const Value.absent(),
    this.food = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MealItemsCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
    this.fiber = const Value.absent(),
    this.alcohol = const Value.absent(),
    this.salt = const Value.absent(),
    required String meal,
    required String name,
    required double grams,
    this.unit = const Value.absent(),
    this.gramsMin = const Value.absent(),
    this.gramsMax = const Value.absent(),
    this.state = const Value.absent(),
    required ValueSource source,
    this.confidence = const Value.absent(),
    this.edited = const Value.absent(),
    this.food = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : kcal = Value(kcal),
       protein = Value(protein),
       carbs = Value(carbs),
       fat = Value(fat),
       meal = Value(meal),
       name = Value(name),
       grams = Value(grams),
       source = Value(source);
  static Insertable<MealItem> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<double>? kcal,
    Expression<double>? protein,
    Expression<double>? carbs,
    Expression<double>? fat,
    Expression<double>? fiber,
    Expression<double>? alcohol,
    Expression<double>? salt,
    Expression<String>? meal,
    Expression<String>? name,
    Expression<double>? grams,
    Expression<String>? unit,
    Expression<double>? gramsMin,
    Expression<double>? gramsMax,
    Expression<String>? state,
    Expression<String>? source,
    Expression<double>? confidence,
    Expression<bool>? edited,
    Expression<String>? food,
    Expression<String>? foodGroup,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (kcal != null) 'kcal': kcal,
      if (protein != null) 'protein': protein,
      if (carbs != null) 'carbs': carbs,
      if (fat != null) 'fat': fat,
      if (fiber != null) 'fiber': fiber,
      if (alcohol != null) 'alcohol': alcohol,
      if (salt != null) 'salt': salt,
      if (meal != null) 'meal': meal,
      if (name != null) 'name': name,
      if (grams != null) 'grams': grams,
      if (unit != null) 'unit': unit,
      if (gramsMin != null) 'grams_min': gramsMin,
      if (gramsMax != null) 'grams_max': gramsMax,
      if (state != null) 'state': state,
      if (source != null) 'source': source,
      if (confidence != null) 'confidence': confidence,
      if (edited != null) 'edited': edited,
      if (food != null) 'food': food,
      if (foodGroup != null) 'food_group': foodGroup,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MealItemsCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<double>? kcal,
    Value<double>? protein,
    Value<double>? carbs,
    Value<double>? fat,
    Value<double>? fiber,
    Value<double>? alcohol,
    Value<double?>? salt,
    Value<String>? meal,
    Value<String>? name,
    Value<double>? grams,
    Value<FoodUnit>? unit,
    Value<double?>? gramsMin,
    Value<double?>? gramsMax,
    Value<FoodState>? state,
    Value<ValueSource>? source,
    Value<double?>? confidence,
    Value<bool>? edited,
    Value<String?>? food,
    Value<FoodGroup?>? foodGroup,
    Value<int>? rowid,
  }) {
    return MealItemsCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      kcal: kcal ?? this.kcal,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
      alcohol: alcohol ?? this.alcohol,
      salt: salt ?? this.salt,
      meal: meal ?? this.meal,
      name: name ?? this.name,
      grams: grams ?? this.grams,
      unit: unit ?? this.unit,
      gramsMin: gramsMin ?? this.gramsMin,
      gramsMax: gramsMax ?? this.gramsMax,
      state: state ?? this.state,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
      edited: edited ?? this.edited,
      food: food ?? this.food,
      foodGroup: foodGroup ?? this.foodGroup,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (kcal.present) {
      map['kcal'] = Variable<double>(kcal.value);
    }
    if (protein.present) {
      map['protein'] = Variable<double>(protein.value);
    }
    if (carbs.present) {
      map['carbs'] = Variable<double>(carbs.value);
    }
    if (fat.present) {
      map['fat'] = Variable<double>(fat.value);
    }
    if (fiber.present) {
      map['fiber'] = Variable<double>(fiber.value);
    }
    if (alcohol.present) {
      map['alcohol'] = Variable<double>(alcohol.value);
    }
    if (salt.present) {
      map['salt'] = Variable<double>(salt.value);
    }
    if (meal.present) {
      map['meal'] = Variable<String>(meal.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (grams.present) {
      map['grams'] = Variable<double>(grams.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>($MealItemsTable.$converterunit.toSql(unit.value));
    }
    if (gramsMin.present) {
      map['grams_min'] = Variable<double>(gramsMin.value);
    }
    if (gramsMax.present) {
      map['grams_max'] = Variable<double>(gramsMax.value);
    }
    if (state.present) {
      map['state'] = Variable<String>($MealItemsTable.$converterstate.toSql(state.value));
    }
    if (source.present) {
      map['source'] = Variable<String>($MealItemsTable.$convertersource.toSql(source.value));
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (edited.present) {
      map['edited'] = Variable<bool>(edited.value);
    }
    if (food.present) {
      map['food'] = Variable<String>(food.value);
    }
    if (foodGroup.present) {
      map['food_group'] = Variable<String>($MealItemsTable.$converterfoodGroupn.toSql(foodGroup.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MealItemsCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kcal: $kcal, ')
          ..write('protein: $protein, ')
          ..write('carbs: $carbs, ')
          ..write('fat: $fat, ')
          ..write('fiber: $fiber, ')
          ..write('alcohol: $alcohol, ')
          ..write('salt: $salt, ')
          ..write('meal: $meal, ')
          ..write('name: $name, ')
          ..write('grams: $grams, ')
          ..write('unit: $unit, ')
          ..write('gramsMin: $gramsMin, ')
          ..write('gramsMax: $gramsMax, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('confidence: $confidence, ')
          ..write('edited: $edited, ')
          ..write('food: $food, ')
          ..write('foodGroup: $foodGroup, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FavoritesTable extends Favorites with TableInfo<$FavoritesTable, Favorite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoritesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, deletedAt, name, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorites';
  @override
  VerificationContext validateIntegrity(Insertable<Favorite> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta, position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Favorite map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Favorite(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      position: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}position'])!,
    );
  }

  @override
  $FavoritesTable createAlias(String alias) {
    return $FavoritesTable(attachedDatabase, alias);
  }
}

class Favorite extends DataClass implements Insertable<Favorite> {
  final String id;
  final int? deletedAt;
  final String name;

  /// Menšie je v zozname vyššie, pri rovnakom rozhoduje poradie pridania.
  final int position;
  const Favorite({required this.id, this.deletedAt, required this.name, required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    map['position'] = Variable<int>(position);
    return map;
  }

  FavoritesCompanion toCompanion(bool nullToAbsent) {
    return FavoritesCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      name: Value(name),
      position: Value(position),
    );
  }

  factory Favorite.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Favorite(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'position': serializer.toJson<int>(position),
    };
  }

  Favorite copyWith({String? id, Value<int?> deletedAt = const Value.absent(), String? name, int? position}) =>
      Favorite(
        id: id ?? this.id,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        position: position ?? this.position,
      );
  Favorite copyWithCompanion(FavoritesCompanion data) {
    return Favorite(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Favorite(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deletedAt, name, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Favorite &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.position == this.position);
}

class FavoritesCompanion extends UpdateCompanion<Favorite> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<int> position;
  final Value<int> rowid;
  const FavoritesCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoritesCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String name,
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Favorite> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoritesCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<String>? name,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return FavoritesCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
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
    return (StringBuffer('FavoritesCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FavoriteItemsTable extends FavoriteItems with TableInfo<$FavoriteItemsTable, FavoriteItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoriteItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kcalMeta = const VerificationMeta('kcal');
  @override
  late final GeneratedColumn<double> kcal = GeneratedColumn<double>(
    'kcal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinMeta = const VerificationMeta('protein');
  @override
  late final GeneratedColumn<double> protein = GeneratedColumn<double>(
    'protein',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carbsMeta = const VerificationMeta('carbs');
  @override
  late final GeneratedColumn<double> carbs = GeneratedColumn<double>(
    'carbs',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fatMeta = const VerificationMeta('fat');
  @override
  late final GeneratedColumn<double> fat = GeneratedColumn<double>(
    'fat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fiberMeta = const VerificationMeta('fiber');
  @override
  late final GeneratedColumn<double> fiber = GeneratedColumn<double>(
    'fiber',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _alcoholMeta = const VerificationMeta('alcohol');
  @override
  late final GeneratedColumn<double> alcohol = GeneratedColumn<double>(
    'alcohol',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _saltMeta = const VerificationMeta('salt');
  @override
  late final GeneratedColumn<double> salt = GeneratedColumn<double>(
    'salt',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta('favorite');
  @override
  late final GeneratedColumn<String> favorite = GeneratedColumn<String>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES favorites (id) ON DELETE CASCADE'),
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
  static const VerificationMeta _gramsMeta = const VerificationMeta('grams');
  @override
  late final GeneratedColumn<double> grams = GeneratedColumn<double>(
    'grams',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodUnit, String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('g'),
  ).withConverter<FoodUnit>($FavoriteItemsTable.$converterunit);
  static const VerificationMeta _gramsMinMeta = const VerificationMeta('gramsMin');
  @override
  late final GeneratedColumn<double> gramsMin = GeneratedColumn<double>(
    'grams_min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gramsMaxMeta = const VerificationMeta('gramsMax');
  @override
  late final GeneratedColumn<double> gramsMax = GeneratedColumn<double>(
    'grams_max',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodState, String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('asEaten'),
  ).withConverter<FoodState>($FavoriteItemsTable.$converterstate);
  @override
  late final GeneratedColumnWithTypeConverter<ValueSource, String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ValueSource>($FavoriteItemsTable.$convertersource);
  static const VerificationMeta _confidenceMeta = const VerificationMeta('confidence');
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _foodMeta = const VerificationMeta('food');
  @override
  late final GeneratedColumn<String> food = GeneratedColumn<String>(
    'food',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FoodGroup?, String> foodGroup = GeneratedColumn<String>(
    'food_group',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<FoodGroup?>($FavoriteItemsTable.$converterfoodGroupn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deletedAt,
    kcal,
    protein,
    carbs,
    fat,
    fiber,
    alcohol,
    salt,
    favorite,
    name,
    grams,
    unit,
    gramsMin,
    gramsMax,
    state,
    source,
    confidence,
    food,
    foodGroup,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorite_items';
  @override
  VerificationContext validateIntegrity(Insertable<FavoriteItem> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('kcal')) {
      context.handle(_kcalMeta, kcal.isAcceptableOrUnknown(data['kcal']!, _kcalMeta));
    } else if (isInserting) {
      context.missing(_kcalMeta);
    }
    if (data.containsKey('protein')) {
      context.handle(_proteinMeta, protein.isAcceptableOrUnknown(data['protein']!, _proteinMeta));
    } else if (isInserting) {
      context.missing(_proteinMeta);
    }
    if (data.containsKey('carbs')) {
      context.handle(_carbsMeta, carbs.isAcceptableOrUnknown(data['carbs']!, _carbsMeta));
    } else if (isInserting) {
      context.missing(_carbsMeta);
    }
    if (data.containsKey('fat')) {
      context.handle(_fatMeta, fat.isAcceptableOrUnknown(data['fat']!, _fatMeta));
    } else if (isInserting) {
      context.missing(_fatMeta);
    }
    if (data.containsKey('fiber')) {
      context.handle(_fiberMeta, fiber.isAcceptableOrUnknown(data['fiber']!, _fiberMeta));
    }
    if (data.containsKey('alcohol')) {
      context.handle(_alcoholMeta, alcohol.isAcceptableOrUnknown(data['alcohol']!, _alcoholMeta));
    }
    if (data.containsKey('salt')) {
      context.handle(_saltMeta, salt.isAcceptableOrUnknown(data['salt']!, _saltMeta));
    }
    if (data.containsKey('favorite')) {
      context.handle(_favoriteMeta, favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta));
    } else if (isInserting) {
      context.missing(_favoriteMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('grams')) {
      context.handle(_gramsMeta, grams.isAcceptableOrUnknown(data['grams']!, _gramsMeta));
    } else if (isInserting) {
      context.missing(_gramsMeta);
    }
    if (data.containsKey('grams_min')) {
      context.handle(_gramsMinMeta, gramsMin.isAcceptableOrUnknown(data['grams_min']!, _gramsMinMeta));
    }
    if (data.containsKey('grams_max')) {
      context.handle(_gramsMaxMeta, gramsMax.isAcceptableOrUnknown(data['grams_max']!, _gramsMaxMeta));
    }
    if (data.containsKey('confidence')) {
      context.handle(_confidenceMeta, confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta));
    }
    if (data.containsKey('food')) {
      context.handle(_foodMeta, food.isAcceptableOrUnknown(data['food']!, _foodMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FavoriteItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoriteItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      kcal: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}kcal'])!,
      protein: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}protein'])!,
      carbs: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}carbs'])!,
      fat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}fat'])!,
      fiber: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}fiber'])!,
      alcohol: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}alcohol'])!,
      salt: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}salt']),
      favorite: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}favorite'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      grams: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}grams'])!,
      unit: $FavoriteItemsTable.$converterunit.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      ),
      gramsMin: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}grams_min']),
      gramsMax: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}grams_max']),
      state: $FavoriteItemsTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state'])!,
      ),
      source: $FavoriteItemsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      ),
      confidence: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}confidence']),
      food: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}food']),
      foodGroup: $FavoriteItemsTable.$converterfoodGroupn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}food_group']),
      ),
    );
  }

  @override
  $FavoriteItemsTable createAlias(String alias) {
    return $FavoriteItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FoodUnit, String, String> $converterunit = const EnumNameConverter<FoodUnit>(
    FoodUnit.values,
  );
  static JsonTypeConverter2<FoodState, String, String> $converterstate = const EnumNameConverter<FoodState>(
    FoodState.values,
  );
  static JsonTypeConverter2<ValueSource, String, String> $convertersource = const EnumNameConverter<ValueSource>(
    ValueSource.values,
  );
  static JsonTypeConverter2<FoodGroup, String, String> $converterfoodGroup = const EnumNameConverter<FoodGroup>(
    FoodGroup.values,
  );
  static JsonTypeConverter2<FoodGroup?, String?, String?> $converterfoodGroupn = JsonTypeConverter2.asNullable(
    $converterfoodGroup,
  );
}

class FavoriteItem extends DataClass implements Insertable<FavoriteItem> {
  final String id;
  final int? deletedAt;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double alcohol;

  /// Gramy soli, `null` = nevie sa.
  final double? salt;
  final String favorite;
  final String name;
  final double grams;
  final FoodUnit unit;

  /// Rozsah odhadu. Jedlo s odhadom treba pri každom zápise potvrdiť.
  final double? gramsMin;
  final double? gramsMax;
  final FoodState state;
  final ValueSource source;
  final double? confidence;

  /// Potravina, z ktorej sa berú aktuálne hodnoty, kým nie je zmazaná. Bez cudzieho kľúča ako pri položke jedla.
  final String? food;
  final FoodGroup? foodGroup;
  const FavoriteItem({
    required this.id,
    this.deletedAt,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.alcohol,
    this.salt,
    required this.favorite,
    required this.name,
    required this.grams,
    required this.unit,
    this.gramsMin,
    this.gramsMax,
    required this.state,
    required this.source,
    this.confidence,
    this.food,
    this.foodGroup,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['kcal'] = Variable<double>(kcal);
    map['protein'] = Variable<double>(protein);
    map['carbs'] = Variable<double>(carbs);
    map['fat'] = Variable<double>(fat);
    map['fiber'] = Variable<double>(fiber);
    map['alcohol'] = Variable<double>(alcohol);
    if (!nullToAbsent || salt != null) {
      map['salt'] = Variable<double>(salt);
    }
    map['favorite'] = Variable<String>(favorite);
    map['name'] = Variable<String>(name);
    map['grams'] = Variable<double>(grams);
    {
      map['unit'] = Variable<String>($FavoriteItemsTable.$converterunit.toSql(unit));
    }
    if (!nullToAbsent || gramsMin != null) {
      map['grams_min'] = Variable<double>(gramsMin);
    }
    if (!nullToAbsent || gramsMax != null) {
      map['grams_max'] = Variable<double>(gramsMax);
    }
    {
      map['state'] = Variable<String>($FavoriteItemsTable.$converterstate.toSql(state));
    }
    {
      map['source'] = Variable<String>($FavoriteItemsTable.$convertersource.toSql(source));
    }
    if (!nullToAbsent || confidence != null) {
      map['confidence'] = Variable<double>(confidence);
    }
    if (!nullToAbsent || food != null) {
      map['food'] = Variable<String>(food);
    }
    if (!nullToAbsent || foodGroup != null) {
      map['food_group'] = Variable<String>($FavoriteItemsTable.$converterfoodGroupn.toSql(foodGroup));
    }
    return map;
  }

  FavoriteItemsCompanion toCompanion(bool nullToAbsent) {
    return FavoriteItemsCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      kcal: Value(kcal),
      protein: Value(protein),
      carbs: Value(carbs),
      fat: Value(fat),
      fiber: Value(fiber),
      alcohol: Value(alcohol),
      salt: salt == null && nullToAbsent ? const Value.absent() : Value(salt),
      favorite: Value(favorite),
      name: Value(name),
      grams: Value(grams),
      unit: Value(unit),
      gramsMin: gramsMin == null && nullToAbsent ? const Value.absent() : Value(gramsMin),
      gramsMax: gramsMax == null && nullToAbsent ? const Value.absent() : Value(gramsMax),
      state: Value(state),
      source: Value(source),
      confidence: confidence == null && nullToAbsent ? const Value.absent() : Value(confidence),
      food: food == null && nullToAbsent ? const Value.absent() : Value(food),
      foodGroup: foodGroup == null && nullToAbsent ? const Value.absent() : Value(foodGroup),
    );
  }

  factory FavoriteItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoriteItem(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      kcal: serializer.fromJson<double>(json['kcal']),
      protein: serializer.fromJson<double>(json['protein']),
      carbs: serializer.fromJson<double>(json['carbs']),
      fat: serializer.fromJson<double>(json['fat']),
      fiber: serializer.fromJson<double>(json['fiber']),
      alcohol: serializer.fromJson<double>(json['alcohol']),
      salt: serializer.fromJson<double?>(json['salt']),
      favorite: serializer.fromJson<String>(json['favorite']),
      name: serializer.fromJson<String>(json['name']),
      grams: serializer.fromJson<double>(json['grams']),
      unit: $FavoriteItemsTable.$converterunit.fromJson(serializer.fromJson<String>(json['unit'])),
      gramsMin: serializer.fromJson<double?>(json['gramsMin']),
      gramsMax: serializer.fromJson<double?>(json['gramsMax']),
      state: $FavoriteItemsTable.$converterstate.fromJson(serializer.fromJson<String>(json['state'])),
      source: $FavoriteItemsTable.$convertersource.fromJson(serializer.fromJson<String>(json['source'])),
      confidence: serializer.fromJson<double?>(json['confidence']),
      food: serializer.fromJson<String?>(json['food']),
      foodGroup: $FavoriteItemsTable.$converterfoodGroupn.fromJson(serializer.fromJson<String?>(json['foodGroup'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'kcal': serializer.toJson<double>(kcal),
      'protein': serializer.toJson<double>(protein),
      'carbs': serializer.toJson<double>(carbs),
      'fat': serializer.toJson<double>(fat),
      'fiber': serializer.toJson<double>(fiber),
      'alcohol': serializer.toJson<double>(alcohol),
      'salt': serializer.toJson<double?>(salt),
      'favorite': serializer.toJson<String>(favorite),
      'name': serializer.toJson<String>(name),
      'grams': serializer.toJson<double>(grams),
      'unit': serializer.toJson<String>($FavoriteItemsTable.$converterunit.toJson(unit)),
      'gramsMin': serializer.toJson<double?>(gramsMin),
      'gramsMax': serializer.toJson<double?>(gramsMax),
      'state': serializer.toJson<String>($FavoriteItemsTable.$converterstate.toJson(state)),
      'source': serializer.toJson<String>($FavoriteItemsTable.$convertersource.toJson(source)),
      'confidence': serializer.toJson<double?>(confidence),
      'food': serializer.toJson<String?>(food),
      'foodGroup': serializer.toJson<String?>($FavoriteItemsTable.$converterfoodGroupn.toJson(foodGroup)),
    };
  }

  FavoriteItem copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    double? kcal,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    double? alcohol,
    Value<double?> salt = const Value.absent(),
    String? favorite,
    String? name,
    double? grams,
    FoodUnit? unit,
    Value<double?> gramsMin = const Value.absent(),
    Value<double?> gramsMax = const Value.absent(),
    FoodState? state,
    ValueSource? source,
    Value<double?> confidence = const Value.absent(),
    Value<String?> food = const Value.absent(),
    Value<FoodGroup?> foodGroup = const Value.absent(),
  }) => FavoriteItem(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    kcal: kcal ?? this.kcal,
    protein: protein ?? this.protein,
    carbs: carbs ?? this.carbs,
    fat: fat ?? this.fat,
    fiber: fiber ?? this.fiber,
    alcohol: alcohol ?? this.alcohol,
    salt: salt.present ? salt.value : this.salt,
    favorite: favorite ?? this.favorite,
    name: name ?? this.name,
    grams: grams ?? this.grams,
    unit: unit ?? this.unit,
    gramsMin: gramsMin.present ? gramsMin.value : this.gramsMin,
    gramsMax: gramsMax.present ? gramsMax.value : this.gramsMax,
    state: state ?? this.state,
    source: source ?? this.source,
    confidence: confidence.present ? confidence.value : this.confidence,
    food: food.present ? food.value : this.food,
    foodGroup: foodGroup.present ? foodGroup.value : this.foodGroup,
  );
  FavoriteItem copyWithCompanion(FavoriteItemsCompanion data) {
    return FavoriteItem(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      kcal: data.kcal.present ? data.kcal.value : this.kcal,
      protein: data.protein.present ? data.protein.value : this.protein,
      carbs: data.carbs.present ? data.carbs.value : this.carbs,
      fat: data.fat.present ? data.fat.value : this.fat,
      fiber: data.fiber.present ? data.fiber.value : this.fiber,
      alcohol: data.alcohol.present ? data.alcohol.value : this.alcohol,
      salt: data.salt.present ? data.salt.value : this.salt,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      name: data.name.present ? data.name.value : this.name,
      grams: data.grams.present ? data.grams.value : this.grams,
      unit: data.unit.present ? data.unit.value : this.unit,
      gramsMin: data.gramsMin.present ? data.gramsMin.value : this.gramsMin,
      gramsMax: data.gramsMax.present ? data.gramsMax.value : this.gramsMax,
      state: data.state.present ? data.state.value : this.state,
      source: data.source.present ? data.source.value : this.source,
      confidence: data.confidence.present ? data.confidence.value : this.confidence,
      food: data.food.present ? data.food.value : this.food,
      foodGroup: data.foodGroup.present ? data.foodGroup.value : this.foodGroup,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteItem(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kcal: $kcal, ')
          ..write('protein: $protein, ')
          ..write('carbs: $carbs, ')
          ..write('fat: $fat, ')
          ..write('fiber: $fiber, ')
          ..write('alcohol: $alcohol, ')
          ..write('salt: $salt, ')
          ..write('favorite: $favorite, ')
          ..write('name: $name, ')
          ..write('grams: $grams, ')
          ..write('unit: $unit, ')
          ..write('gramsMin: $gramsMin, ')
          ..write('gramsMax: $gramsMax, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('confidence: $confidence, ')
          ..write('food: $food, ')
          ..write('foodGroup: $foodGroup')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deletedAt,
    kcal,
    protein,
    carbs,
    fat,
    fiber,
    alcohol,
    salt,
    favorite,
    name,
    grams,
    unit,
    gramsMin,
    gramsMax,
    state,
    source,
    confidence,
    food,
    foodGroup,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoriteItem &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.kcal == this.kcal &&
          other.protein == this.protein &&
          other.carbs == this.carbs &&
          other.fat == this.fat &&
          other.fiber == this.fiber &&
          other.alcohol == this.alcohol &&
          other.salt == this.salt &&
          other.favorite == this.favorite &&
          other.name == this.name &&
          other.grams == this.grams &&
          other.unit == this.unit &&
          other.gramsMin == this.gramsMin &&
          other.gramsMax == this.gramsMax &&
          other.state == this.state &&
          other.source == this.source &&
          other.confidence == this.confidence &&
          other.food == this.food &&
          other.foodGroup == this.foodGroup);
}

class FavoriteItemsCompanion extends UpdateCompanion<FavoriteItem> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<double> kcal;
  final Value<double> protein;
  final Value<double> carbs;
  final Value<double> fat;
  final Value<double> fiber;
  final Value<double> alcohol;
  final Value<double?> salt;
  final Value<String> favorite;
  final Value<String> name;
  final Value<double> grams;
  final Value<FoodUnit> unit;
  final Value<double?> gramsMin;
  final Value<double?> gramsMax;
  final Value<FoodState> state;
  final Value<ValueSource> source;
  final Value<double?> confidence;
  final Value<String?> food;
  final Value<FoodGroup?> foodGroup;
  final Value<int> rowid;
  const FavoriteItemsCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.kcal = const Value.absent(),
    this.protein = const Value.absent(),
    this.carbs = const Value.absent(),
    this.fat = const Value.absent(),
    this.fiber = const Value.absent(),
    this.alcohol = const Value.absent(),
    this.salt = const Value.absent(),
    this.favorite = const Value.absent(),
    this.name = const Value.absent(),
    this.grams = const Value.absent(),
    this.unit = const Value.absent(),
    this.gramsMin = const Value.absent(),
    this.gramsMax = const Value.absent(),
    this.state = const Value.absent(),
    this.source = const Value.absent(),
    this.confidence = const Value.absent(),
    this.food = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoriteItemsCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
    this.fiber = const Value.absent(),
    this.alcohol = const Value.absent(),
    this.salt = const Value.absent(),
    required String favorite,
    required String name,
    required double grams,
    this.unit = const Value.absent(),
    this.gramsMin = const Value.absent(),
    this.gramsMax = const Value.absent(),
    this.state = const Value.absent(),
    required ValueSource source,
    this.confidence = const Value.absent(),
    this.food = const Value.absent(),
    this.foodGroup = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : kcal = Value(kcal),
       protein = Value(protein),
       carbs = Value(carbs),
       fat = Value(fat),
       favorite = Value(favorite),
       name = Value(name),
       grams = Value(grams),
       source = Value(source);
  static Insertable<FavoriteItem> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<double>? kcal,
    Expression<double>? protein,
    Expression<double>? carbs,
    Expression<double>? fat,
    Expression<double>? fiber,
    Expression<double>? alcohol,
    Expression<double>? salt,
    Expression<String>? favorite,
    Expression<String>? name,
    Expression<double>? grams,
    Expression<String>? unit,
    Expression<double>? gramsMin,
    Expression<double>? gramsMax,
    Expression<String>? state,
    Expression<String>? source,
    Expression<double>? confidence,
    Expression<String>? food,
    Expression<String>? foodGroup,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (kcal != null) 'kcal': kcal,
      if (protein != null) 'protein': protein,
      if (carbs != null) 'carbs': carbs,
      if (fat != null) 'fat': fat,
      if (fiber != null) 'fiber': fiber,
      if (alcohol != null) 'alcohol': alcohol,
      if (salt != null) 'salt': salt,
      if (favorite != null) 'favorite': favorite,
      if (name != null) 'name': name,
      if (grams != null) 'grams': grams,
      if (unit != null) 'unit': unit,
      if (gramsMin != null) 'grams_min': gramsMin,
      if (gramsMax != null) 'grams_max': gramsMax,
      if (state != null) 'state': state,
      if (source != null) 'source': source,
      if (confidence != null) 'confidence': confidence,
      if (food != null) 'food': food,
      if (foodGroup != null) 'food_group': foodGroup,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoriteItemsCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<double>? kcal,
    Value<double>? protein,
    Value<double>? carbs,
    Value<double>? fat,
    Value<double>? fiber,
    Value<double>? alcohol,
    Value<double?>? salt,
    Value<String>? favorite,
    Value<String>? name,
    Value<double>? grams,
    Value<FoodUnit>? unit,
    Value<double?>? gramsMin,
    Value<double?>? gramsMax,
    Value<FoodState>? state,
    Value<ValueSource>? source,
    Value<double?>? confidence,
    Value<String?>? food,
    Value<FoodGroup?>? foodGroup,
    Value<int>? rowid,
  }) {
    return FavoriteItemsCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      kcal: kcal ?? this.kcal,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
      alcohol: alcohol ?? this.alcohol,
      salt: salt ?? this.salt,
      favorite: favorite ?? this.favorite,
      name: name ?? this.name,
      grams: grams ?? this.grams,
      unit: unit ?? this.unit,
      gramsMin: gramsMin ?? this.gramsMin,
      gramsMax: gramsMax ?? this.gramsMax,
      state: state ?? this.state,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
      food: food ?? this.food,
      foodGroup: foodGroup ?? this.foodGroup,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (kcal.present) {
      map['kcal'] = Variable<double>(kcal.value);
    }
    if (protein.present) {
      map['protein'] = Variable<double>(protein.value);
    }
    if (carbs.present) {
      map['carbs'] = Variable<double>(carbs.value);
    }
    if (fat.present) {
      map['fat'] = Variable<double>(fat.value);
    }
    if (fiber.present) {
      map['fiber'] = Variable<double>(fiber.value);
    }
    if (alcohol.present) {
      map['alcohol'] = Variable<double>(alcohol.value);
    }
    if (salt.present) {
      map['salt'] = Variable<double>(salt.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<String>(favorite.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (grams.present) {
      map['grams'] = Variable<double>(grams.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>($FavoriteItemsTable.$converterunit.toSql(unit.value));
    }
    if (gramsMin.present) {
      map['grams_min'] = Variable<double>(gramsMin.value);
    }
    if (gramsMax.present) {
      map['grams_max'] = Variable<double>(gramsMax.value);
    }
    if (state.present) {
      map['state'] = Variable<String>($FavoriteItemsTable.$converterstate.toSql(state.value));
    }
    if (source.present) {
      map['source'] = Variable<String>($FavoriteItemsTable.$convertersource.toSql(source.value));
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (food.present) {
      map['food'] = Variable<String>(food.value);
    }
    if (foodGroup.present) {
      map['food_group'] = Variable<String>($FavoriteItemsTable.$converterfoodGroupn.toSql(foodGroup.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteItemsCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kcal: $kcal, ')
          ..write('protein: $protein, ')
          ..write('carbs: $carbs, ')
          ..write('fat: $fat, ')
          ..write('fiber: $fiber, ')
          ..write('alcohol: $alcohol, ')
          ..write('salt: $salt, ')
          ..write('favorite: $favorite, ')
          ..write('name: $name, ')
          ..write('grams: $grams, ')
          ..write('unit: $unit, ')
          ..write('gramsMin: $gramsMin, ')
          ..write('gramsMax: $gramsMax, ')
          ..write('state: $state, ')
          ..write('source: $source, ')
          ..write('confidence: $confidence, ')
          ..write('food: $food, ')
          ..write('foodGroup: $foodGroup, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotosTable extends Photos with TableInfo<$PhotosTable, Photo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mealMeta = const VerificationMeta('meal');
  @override
  late final GeneratedColumn<String> meal = GeneratedColumn<String>(
    'meal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES meals (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PhotoKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PhotoKind>($PhotosTable.$converterkind);
  @override
  List<GeneratedColumn> get $columns => [id, deletedAt, meal, path, kind];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photos';
  @override
  VerificationContext validateIntegrity(Insertable<Photo> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('meal')) {
      context.handle(_mealMeta, meal.isAcceptableOrUnknown(data['meal']!, _mealMeta));
    } else if (isInserting) {
      context.missing(_mealMeta);
    }
    if (data.containsKey('path')) {
      context.handle(_pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Photo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Photo(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      meal: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}meal'])!,
      path: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      kind: $PhotosTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
    );
  }

  @override
  $PhotosTable createAlias(String alias) {
    return $PhotosTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PhotoKind, String, String> $converterkind = const EnumNameConverter<PhotoKind>(
    PhotoKind.values,
  );
}

class Photo extends DataClass implements Insertable<Photo> {
  final String id;
  final int? deletedAt;
  final String meal;
  final String path;
  final PhotoKind kind;
  const Photo({required this.id, this.deletedAt, required this.meal, required this.path, required this.kind});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['meal'] = Variable<String>(meal);
    map['path'] = Variable<String>(path);
    {
      map['kind'] = Variable<String>($PhotosTable.$converterkind.toSql(kind));
    }
    return map;
  }

  PhotosCompanion toCompanion(bool nullToAbsent) {
    return PhotosCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      meal: Value(meal),
      path: Value(path),
      kind: Value(kind),
    );
  }

  factory Photo.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Photo(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      meal: serializer.fromJson<String>(json['meal']),
      path: serializer.fromJson<String>(json['path']),
      kind: $PhotosTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'meal': serializer.toJson<String>(meal),
      'path': serializer.toJson<String>(path),
      'kind': serializer.toJson<String>($PhotosTable.$converterkind.toJson(kind)),
    };
  }

  Photo copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    String? meal,
    String? path,
    PhotoKind? kind,
  }) => Photo(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    meal: meal ?? this.meal,
    path: path ?? this.path,
    kind: kind ?? this.kind,
  );
  Photo copyWithCompanion(PhotosCompanion data) {
    return Photo(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      meal: data.meal.present ? data.meal.value : this.meal,
      path: data.path.present ? data.path.value : this.path,
      kind: data.kind.present ? data.kind.value : this.kind,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Photo(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('meal: $meal, ')
          ..write('path: $path, ')
          ..write('kind: $kind')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deletedAt, meal, path, kind);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Photo &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.meal == this.meal &&
          other.path == this.path &&
          other.kind == this.kind);
}

class PhotosCompanion extends UpdateCompanion<Photo> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<String> meal;
  final Value<String> path;
  final Value<PhotoKind> kind;
  final Value<int> rowid;
  const PhotosCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.meal = const Value.absent(),
    this.path = const Value.absent(),
    this.kind = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotosCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String meal,
    required String path,
    required PhotoKind kind,
    this.rowid = const Value.absent(),
  }) : meal = Value(meal),
       path = Value(path),
       kind = Value(kind);
  static Insertable<Photo> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<String>? meal,
    Expression<String>? path,
    Expression<String>? kind,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (meal != null) 'meal': meal,
      if (path != null) 'path': path,
      if (kind != null) 'kind': kind,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotosCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<String>? meal,
    Value<String>? path,
    Value<PhotoKind>? kind,
    Value<int>? rowid,
  }) {
    return PhotosCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      meal: meal ?? this.meal,
      path: path ?? this.path,
      kind: kind ?? this.kind,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (meal.present) {
      map['meal'] = Variable<String>(meal.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($PhotosTable.$converterkind.toSql(kind.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotosCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('meal: $meal, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BodyMeasuresTable extends BodyMeasures with TableInfo<$BodyMeasuresTable, BodyMeasure> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BodyMeasuresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _utcOffsetMinMeta = const VerificationMeta('utcOffsetMin');
  @override
  late final GeneratedColumn<int> utcOffsetMin = GeneratedColumn<int>(
    'utc_offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MeasureKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<MeasureKind>($BodyMeasuresTable.$converterkind);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<double> value = GeneratedColumn<double>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RecordSource, String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<RecordSource>($BodyMeasuresTable.$convertersource);
  @override
  List<GeneratedColumn> get $columns => [id, deletedAt, at, utcOffsetMin, day, kind, value, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'body_measures';
  @override
  VerificationContext validateIntegrity(Insertable<BodyMeasure> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('utc_offset_min')) {
      context.handle(_utcOffsetMinMeta, utcOffsetMin.isAcceptableOrUnknown(data['utc_offset_min']!, _utcOffsetMinMeta));
    } else if (isInserting) {
      context.missing(_utcOffsetMinMeta);
    }
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BodyMeasure map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BodyMeasure(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      at: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}at'])!,
      utcOffsetMin: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}utc_offset_min'])!,
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      kind: $BodyMeasuresTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      value: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}value'])!,
      source: $BodyMeasuresTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      ),
    );
  }

  @override
  $BodyMeasuresTable createAlias(String alias) {
    return $BodyMeasuresTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MeasureKind, String, String> $converterkind = const EnumNameConverter<MeasureKind>(
    MeasureKind.values,
  );
  static JsonTypeConverter2<RecordSource, String, String> $convertersource = const EnumNameConverter<RecordSource>(
    RecordSource.values,
  );
}

class BodyMeasure extends DataClass implements Insertable<BodyMeasure> {
  final String id;
  final int? deletedAt;
  final int at;
  final int utcOffsetMin;
  final String day;
  final MeasureKind kind;
  final double value;
  final RecordSource source;
  const BodyMeasure({
    required this.id,
    this.deletedAt,
    required this.at,
    required this.utcOffsetMin,
    required this.day,
    required this.kind,
    required this.value,
    required this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['at'] = Variable<int>(at);
    map['utc_offset_min'] = Variable<int>(utcOffsetMin);
    map['day'] = Variable<String>(day);
    {
      map['kind'] = Variable<String>($BodyMeasuresTable.$converterkind.toSql(kind));
    }
    map['value'] = Variable<double>(value);
    {
      map['source'] = Variable<String>($BodyMeasuresTable.$convertersource.toSql(source));
    }
    return map;
  }

  BodyMeasuresCompanion toCompanion(bool nullToAbsent) {
    return BodyMeasuresCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      at: Value(at),
      utcOffsetMin: Value(utcOffsetMin),
      day: Value(day),
      kind: Value(kind),
      value: Value(value),
      source: Value(source),
    );
  }

  factory BodyMeasure.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BodyMeasure(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      at: serializer.fromJson<int>(json['at']),
      utcOffsetMin: serializer.fromJson<int>(json['utcOffsetMin']),
      day: serializer.fromJson<String>(json['day']),
      kind: $BodyMeasuresTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      value: serializer.fromJson<double>(json['value']),
      source: $BodyMeasuresTable.$convertersource.fromJson(serializer.fromJson<String>(json['source'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'at': serializer.toJson<int>(at),
      'utcOffsetMin': serializer.toJson<int>(utcOffsetMin),
      'day': serializer.toJson<String>(day),
      'kind': serializer.toJson<String>($BodyMeasuresTable.$converterkind.toJson(kind)),
      'value': serializer.toJson<double>(value),
      'source': serializer.toJson<String>($BodyMeasuresTable.$convertersource.toJson(source)),
    };
  }

  BodyMeasure copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    int? at,
    int? utcOffsetMin,
    String? day,
    MeasureKind? kind,
    double? value,
    RecordSource? source,
  }) => BodyMeasure(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    at: at ?? this.at,
    utcOffsetMin: utcOffsetMin ?? this.utcOffsetMin,
    day: day ?? this.day,
    kind: kind ?? this.kind,
    value: value ?? this.value,
    source: source ?? this.source,
  );
  BodyMeasure copyWithCompanion(BodyMeasuresCompanion data) {
    return BodyMeasure(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      at: data.at.present ? data.at.value : this.at,
      utcOffsetMin: data.utcOffsetMin.present ? data.utcOffsetMin.value : this.utcOffsetMin,
      day: data.day.present ? data.day.value : this.day,
      kind: data.kind.present ? data.kind.value : this.kind,
      value: data.value.present ? data.value.value : this.value,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BodyMeasure(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('at: $at, ')
          ..write('utcOffsetMin: $utcOffsetMin, ')
          ..write('day: $day, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deletedAt, at, utcOffsetMin, day, kind, value, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BodyMeasure &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.at == this.at &&
          other.utcOffsetMin == this.utcOffsetMin &&
          other.day == this.day &&
          other.kind == this.kind &&
          other.value == this.value &&
          other.source == this.source);
}

class BodyMeasuresCompanion extends UpdateCompanion<BodyMeasure> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<int> at;
  final Value<int> utcOffsetMin;
  final Value<String> day;
  final Value<MeasureKind> kind;
  final Value<double> value;
  final Value<RecordSource> source;
  final Value<int> rowid;
  const BodyMeasuresCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.at = const Value.absent(),
    this.utcOffsetMin = const Value.absent(),
    this.day = const Value.absent(),
    this.kind = const Value.absent(),
    this.value = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BodyMeasuresCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required int at,
    required int utcOffsetMin,
    required String day,
    required MeasureKind kind,
    required double value,
    required RecordSource source,
    this.rowid = const Value.absent(),
  }) : at = Value(at),
       utcOffsetMin = Value(utcOffsetMin),
       day = Value(day),
       kind = Value(kind),
       value = Value(value),
       source = Value(source);
  static Insertable<BodyMeasure> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<int>? at,
    Expression<int>? utcOffsetMin,
    Expression<String>? day,
    Expression<String>? kind,
    Expression<double>? value,
    Expression<String>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (at != null) 'at': at,
      if (utcOffsetMin != null) 'utc_offset_min': utcOffsetMin,
      if (day != null) 'day': day,
      if (kind != null) 'kind': kind,
      if (value != null) 'value': value,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BodyMeasuresCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<int>? at,
    Value<int>? utcOffsetMin,
    Value<String>? day,
    Value<MeasureKind>? kind,
    Value<double>? value,
    Value<RecordSource>? source,
    Value<int>? rowid,
  }) {
    return BodyMeasuresCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      at: at ?? this.at,
      utcOffsetMin: utcOffsetMin ?? this.utcOffsetMin,
      day: day ?? this.day,
      kind: kind ?? this.kind,
      value: value ?? this.value,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (utcOffsetMin.present) {
      map['utc_offset_min'] = Variable<int>(utcOffsetMin.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($BodyMeasuresTable.$converterkind.toSql(kind.value));
    }
    if (value.present) {
      map['value'] = Variable<double>(value.value);
    }
    if (source.present) {
      map['source'] = Variable<String>($BodyMeasuresTable.$convertersource.toSql(source.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BodyMeasuresCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('at: $at, ')
          ..write('utcOffsetMin: $utcOffsetMin, ')
          ..write('day: $day, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DaysTable extends Days with TableInfo<$DaysTable, Day> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closedMeta = const VerificationMeta('closed');
  @override
  late final GeneratedColumn<bool> closed = GeneratedColumn<bool>(
    'closed',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("closed" IN (0, 1))'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Feeling?, String> sleep = GeneratedColumn<String>(
    'sleep',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Feeling?>($DaysTable.$convertersleepn);
  @override
  late final GeneratedColumnWithTypeConverter<Feeling?, String> mood = GeneratedColumn<String>(
    'mood',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Feeling?>($DaysTable.$convertermoodn);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [day, closed, sleep, mood, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'days';
  @override
  VerificationContext validateIntegrity(Insertable<Day> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('closed')) {
      context.handle(_closedMeta, closed.isAcceptableOrUnknown(data['closed']!, _closedMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  Day map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Day(
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      closed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}closed']),
      sleep: $DaysTable.$convertersleepn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sleep']),
      ),
      mood: $DaysTable.$convertermoodn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mood']),
      ),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
    );
  }

  @override
  $DaysTable createAlias(String alias) {
    return $DaysTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Feeling, String, String> $convertersleep = const EnumNameConverter<Feeling>(Feeling.values);
  static JsonTypeConverter2<Feeling?, String?, String?> $convertersleepn = JsonTypeConverter2.asNullable(
    $convertersleep,
  );
  static JsonTypeConverter2<Feeling, String, String> $convertermood = const EnumNameConverter<Feeling>(Feeling.values);
  static JsonTypeConverter2<Feeling?, String?, String?> $convertermoodn = JsonTypeConverter2.asNullable($convertermood);
}

class Day extends DataClass implements Insertable<Day> {
  final String day;

  /// `null` = používateľ o uzavretí nerozhodol, deň má len poznámku.
  final bool? closed;
  final Feeling? sleep;
  final Feeling? mood;
  final String? note;
  const Day({required this.day, this.closed, this.sleep, this.mood, this.note});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    if (!nullToAbsent || closed != null) {
      map['closed'] = Variable<bool>(closed);
    }
    if (!nullToAbsent || sleep != null) {
      map['sleep'] = Variable<String>($DaysTable.$convertersleepn.toSql(sleep));
    }
    if (!nullToAbsent || mood != null) {
      map['mood'] = Variable<String>($DaysTable.$convertermoodn.toSql(mood));
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  DaysCompanion toCompanion(bool nullToAbsent) {
    return DaysCompanion(
      day: Value(day),
      closed: closed == null && nullToAbsent ? const Value.absent() : Value(closed),
      sleep: sleep == null && nullToAbsent ? const Value.absent() : Value(sleep),
      mood: mood == null && nullToAbsent ? const Value.absent() : Value(mood),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory Day.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Day(
      day: serializer.fromJson<String>(json['day']),
      closed: serializer.fromJson<bool?>(json['closed']),
      sleep: $DaysTable.$convertersleepn.fromJson(serializer.fromJson<String?>(json['sleep'])),
      mood: $DaysTable.$convertermoodn.fromJson(serializer.fromJson<String?>(json['mood'])),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'closed': serializer.toJson<bool?>(closed),
      'sleep': serializer.toJson<String?>($DaysTable.$convertersleepn.toJson(sleep)),
      'mood': serializer.toJson<String?>($DaysTable.$convertermoodn.toJson(mood)),
      'note': serializer.toJson<String?>(note),
    };
  }

  Day copyWith({
    String? day,
    Value<bool?> closed = const Value.absent(),
    Value<Feeling?> sleep = const Value.absent(),
    Value<Feeling?> mood = const Value.absent(),
    Value<String?> note = const Value.absent(),
  }) => Day(
    day: day ?? this.day,
    closed: closed.present ? closed.value : this.closed,
    sleep: sleep.present ? sleep.value : this.sleep,
    mood: mood.present ? mood.value : this.mood,
    note: note.present ? note.value : this.note,
  );
  Day copyWithCompanion(DaysCompanion data) {
    return Day(
      day: data.day.present ? data.day.value : this.day,
      closed: data.closed.present ? data.closed.value : this.closed,
      sleep: data.sleep.present ? data.sleep.value : this.sleep,
      mood: data.mood.present ? data.mood.value : this.mood,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Day(')
          ..write('day: $day, ')
          ..write('closed: $closed, ')
          ..write('sleep: $sleep, ')
          ..write('mood: $mood, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, closed, sleep, mood, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Day &&
          other.day == this.day &&
          other.closed == this.closed &&
          other.sleep == this.sleep &&
          other.mood == this.mood &&
          other.note == this.note);
}

class DaysCompanion extends UpdateCompanion<Day> {
  final Value<String> day;
  final Value<bool?> closed;
  final Value<Feeling?> sleep;
  final Value<Feeling?> mood;
  final Value<String?> note;
  final Value<int> rowid;
  const DaysCompanion({
    this.day = const Value.absent(),
    this.closed = const Value.absent(),
    this.sleep = const Value.absent(),
    this.mood = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DaysCompanion.insert({
    required String day,
    this.closed = const Value.absent(),
    this.sleep = const Value.absent(),
    this.mood = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : day = Value(day);
  static Insertable<Day> custom({
    Expression<String>? day,
    Expression<bool>? closed,
    Expression<String>? sleep,
    Expression<String>? mood,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (closed != null) 'closed': closed,
      if (sleep != null) 'sleep': sleep,
      if (mood != null) 'mood': mood,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DaysCompanion copyWith({
    Value<String>? day,
    Value<bool?>? closed,
    Value<Feeling?>? sleep,
    Value<Feeling?>? mood,
    Value<String?>? note,
    Value<int>? rowid,
  }) {
    return DaysCompanion(
      day: day ?? this.day,
      closed: closed ?? this.closed,
      sleep: sleep ?? this.sleep,
      mood: mood ?? this.mood,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (closed.present) {
      map['closed'] = Variable<bool>(closed.value);
    }
    if (sleep.present) {
      map['sleep'] = Variable<String>($DaysTable.$convertersleepn.toSql(sleep.value));
    }
    if (mood.present) {
      map['mood'] = Variable<String>($DaysTable.$convertermoodn.toSql(mood.value));
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DaysCompanion(')
          ..write('day: $day, ')
          ..write('closed: $closed, ')
          ..write('sleep: $sleep, ')
          ..write('mood: $mood, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KnownRoutesTable extends KnownRoutes with TableInfo<$KnownRoutesTable, KnownRoute> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KnownRoutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _shapeMeta = const VerificationMeta('shape');
  @override
  late final GeneratedColumn<String> shape = GeneratedColumn<String>(
    'shape',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _averageAscentMMeta = const VerificationMeta('averageAscentM');
  @override
  late final GeneratedColumn<double> averageAscentM = GeneratedColumn<double>(
    'average_ascent_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, deletedAt, name, shape, averageAscentM];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'known_routes';
  @override
  VerificationContext validateIntegrity(Insertable<KnownRoute> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('shape')) {
      context.handle(_shapeMeta, shape.isAcceptableOrUnknown(data['shape']!, _shapeMeta));
    } else if (isInserting) {
      context.missing(_shapeMeta);
    }
    if (data.containsKey('average_ascent_m')) {
      context.handle(
        _averageAscentMMeta,
        averageAscentM.isAcceptableOrUnknown(data['average_ascent_m']!, _averageAscentMMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KnownRoute map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KnownRoute(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      shape: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}shape'])!,
      averageAscentM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}average_ascent_m'],
      ),
    );
  }

  @override
  $KnownRoutesTable createAlias(String alias) {
    return $KnownRoutesTable(attachedDatabase, alias);
  }
}

class KnownRoute extends DataClass implements Insertable<KnownRoute> {
  final String id;
  final int? deletedAt;
  final String name;

  /// Vzorová trasa, zakódovaná poloha bodov.
  final String shape;
  final double? averageAscentM;
  const KnownRoute({required this.id, this.deletedAt, required this.name, required this.shape, this.averageAscentM});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    map['shape'] = Variable<String>(shape);
    if (!nullToAbsent || averageAscentM != null) {
      map['average_ascent_m'] = Variable<double>(averageAscentM);
    }
    return map;
  }

  KnownRoutesCompanion toCompanion(bool nullToAbsent) {
    return KnownRoutesCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      name: Value(name),
      shape: Value(shape),
      averageAscentM: averageAscentM == null && nullToAbsent ? const Value.absent() : Value(averageAscentM),
    );
  }

  factory KnownRoute.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KnownRoute(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      shape: serializer.fromJson<String>(json['shape']),
      averageAscentM: serializer.fromJson<double?>(json['averageAscentM']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'shape': serializer.toJson<String>(shape),
      'averageAscentM': serializer.toJson<double?>(averageAscentM),
    };
  }

  KnownRoute copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    String? name,
    String? shape,
    Value<double?> averageAscentM = const Value.absent(),
  }) => KnownRoute(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
    shape: shape ?? this.shape,
    averageAscentM: averageAscentM.present ? averageAscentM.value : this.averageAscentM,
  );
  KnownRoute copyWithCompanion(KnownRoutesCompanion data) {
    return KnownRoute(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      shape: data.shape.present ? data.shape.value : this.shape,
      averageAscentM: data.averageAscentM.present ? data.averageAscentM.value : this.averageAscentM,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KnownRoute(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('shape: $shape, ')
          ..write('averageAscentM: $averageAscentM')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deletedAt, name, shape, averageAscentM);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KnownRoute &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.shape == this.shape &&
          other.averageAscentM == this.averageAscentM);
}

class KnownRoutesCompanion extends UpdateCompanion<KnownRoute> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<String> shape;
  final Value<double?> averageAscentM;
  final Value<int> rowid;
  const KnownRoutesCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.shape = const Value.absent(),
    this.averageAscentM = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KnownRoutesCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String name,
    required String shape,
    this.averageAscentM = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       shape = Value(shape);
  static Insertable<KnownRoute> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? shape,
    Expression<double>? averageAscentM,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (shape != null) 'shape': shape,
      if (averageAscentM != null) 'average_ascent_m': averageAscentM,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KnownRoutesCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<String>? name,
    Value<String>? shape,
    Value<double?>? averageAscentM,
    Value<int>? rowid,
  }) {
    return KnownRoutesCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      shape: shape ?? this.shape,
      averageAscentM: averageAscentM ?? this.averageAscentM,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (shape.present) {
      map['shape'] = Variable<String>(shape.value);
    }
    if (averageAscentM.present) {
      map['average_ascent_m'] = Variable<double>(averageAscentM.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KnownRoutesCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('shape: $shape, ')
          ..write('averageAscentM: $averageAscentM, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActivitiesTable extends Activities with TableInfo<$ActivitiesTable, Activity> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivitiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _utcOffsetMinMeta = const VerificationMeta('utcOffsetMin');
  @override
  late final GeneratedColumn<int> utcOffsetMin = GeneratedColumn<int>(
    'utc_offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endAtMeta = const VerificationMeta('endAt');
  @override
  late final GeneratedColumn<int> endAt = GeneratedColumn<int>(
    'end_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ActivityKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ActivityKind>($ActivitiesTable.$converterkind);
  static const VerificationMeta _distanceMMeta = const VerificationMeta('distanceM');
  @override
  late final GeneratedColumn<double> distanceM = GeneratedColumn<double>(
    'distance_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ascentMMeta = const VerificationMeta('ascentM');
  @override
  late final GeneratedColumn<double> ascentM = GeneratedColumn<double>(
    'ascent_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descentMMeta = const VerificationMeta('descentM');
  @override
  late final GeneratedColumn<double> descentM = GeneratedColumn<double>(
    'descent_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _energyKcalMeta = const VerificationMeta('energyKcal');
  @override
  late final GeneratedColumn<double> energyKcal = GeneratedColumn<double>(
    'energy_kcal',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stepsMeta = const VerificationMeta('steps');
  @override
  late final GeneratedColumn<int> steps = GeneratedColumn<int>(
    'steps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<HeightMethod?, String> heightMethod = GeneratedColumn<String>(
    'height_method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<HeightMethod?>($ActivitiesTable.$converterheightMethodn);
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES known_routes (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deletedAt,
    at,
    utcOffsetMin,
    day,
    endAt,
    kind,
    distanceM,
    ascentM,
    descentM,
    energyKcal,
    steps,
    heightMethod,
    route,
    origin,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activities';
  @override
  VerificationContext validateIntegrity(Insertable<Activity> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('utc_offset_min')) {
      context.handle(_utcOffsetMinMeta, utcOffsetMin.isAcceptableOrUnknown(data['utc_offset_min']!, _utcOffsetMinMeta));
    } else if (isInserting) {
      context.missing(_utcOffsetMinMeta);
    }
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('end_at')) {
      context.handle(_endAtMeta, endAt.isAcceptableOrUnknown(data['end_at']!, _endAtMeta));
    } else if (isInserting) {
      context.missing(_endAtMeta);
    }
    if (data.containsKey('distance_m')) {
      context.handle(_distanceMMeta, distanceM.isAcceptableOrUnknown(data['distance_m']!, _distanceMMeta));
    }
    if (data.containsKey('ascent_m')) {
      context.handle(_ascentMMeta, ascentM.isAcceptableOrUnknown(data['ascent_m']!, _ascentMMeta));
    }
    if (data.containsKey('descent_m')) {
      context.handle(_descentMMeta, descentM.isAcceptableOrUnknown(data['descent_m']!, _descentMMeta));
    }
    if (data.containsKey('energy_kcal')) {
      context.handle(_energyKcalMeta, energyKcal.isAcceptableOrUnknown(data['energy_kcal']!, _energyKcalMeta));
    }
    if (data.containsKey('steps')) {
      context.handle(_stepsMeta, steps.isAcceptableOrUnknown(data['steps']!, _stepsMeta));
    }
    if (data.containsKey('route')) {
      context.handle(_routeMeta, route.isAcceptableOrUnknown(data['route']!, _routeMeta));
    }
    if (data.containsKey('origin')) {
      context.handle(_originMeta, origin.isAcceptableOrUnknown(data['origin']!, _originMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Activity map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Activity(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      at: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}at'])!,
      utcOffsetMin: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}utc_offset_min'])!,
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      endAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}end_at'])!,
      kind: $ActivitiesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      distanceM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}distance_m']),
      ascentM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}ascent_m']),
      descentM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}descent_m']),
      energyKcal: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}energy_kcal']),
      steps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}steps']),
      heightMethod: $ActivitiesTable.$converterheightMethodn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}height_method']),
      ),
      route: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}route']),
      origin: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}origin']),
    );
  }

  @override
  $ActivitiesTable createAlias(String alias) {
    return $ActivitiesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ActivityKind, String, String> $converterkind = const EnumNameConverter<ActivityKind>(
    ActivityKind.values,
  );
  static JsonTypeConverter2<HeightMethod, String, String> $converterheightMethod =
      const EnumNameConverter<HeightMethod>(HeightMethod.values);
  static JsonTypeConverter2<HeightMethod?, String?, String?> $converterheightMethodn = JsonTypeConverter2.asNullable(
    $converterheightMethod,
  );
}

class Activity extends DataClass implements Insertable<Activity> {
  final String id;
  final int? deletedAt;
  final int at;
  final int utcOffsetMin;
  final String day;
  final int endAt;
  final ActivityKind kind;
  final double? distanceM;
  final double? ascentM;
  final double? descentM;
  final double? energyKcal;
  final int? steps;

  /// `null` = výška sa nezmerala.
  final HeightMethod? heightMethod;
  final String? route;

  /// Záznam v pôvodnom zdroji, napríklad `track:1798355400000`. Ten istý sa nevloží dvakrát.
  final String? origin;
  const Activity({
    required this.id,
    this.deletedAt,
    required this.at,
    required this.utcOffsetMin,
    required this.day,
    required this.endAt,
    required this.kind,
    this.distanceM,
    this.ascentM,
    this.descentM,
    this.energyKcal,
    this.steps,
    this.heightMethod,
    this.route,
    this.origin,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['at'] = Variable<int>(at);
    map['utc_offset_min'] = Variable<int>(utcOffsetMin);
    map['day'] = Variable<String>(day);
    map['end_at'] = Variable<int>(endAt);
    {
      map['kind'] = Variable<String>($ActivitiesTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || distanceM != null) {
      map['distance_m'] = Variable<double>(distanceM);
    }
    if (!nullToAbsent || ascentM != null) {
      map['ascent_m'] = Variable<double>(ascentM);
    }
    if (!nullToAbsent || descentM != null) {
      map['descent_m'] = Variable<double>(descentM);
    }
    if (!nullToAbsent || energyKcal != null) {
      map['energy_kcal'] = Variable<double>(energyKcal);
    }
    if (!nullToAbsent || steps != null) {
      map['steps'] = Variable<int>(steps);
    }
    if (!nullToAbsent || heightMethod != null) {
      map['height_method'] = Variable<String>($ActivitiesTable.$converterheightMethodn.toSql(heightMethod));
    }
    if (!nullToAbsent || route != null) {
      map['route'] = Variable<String>(route);
    }
    if (!nullToAbsent || origin != null) {
      map['origin'] = Variable<String>(origin);
    }
    return map;
  }

  ActivitiesCompanion toCompanion(bool nullToAbsent) {
    return ActivitiesCompanion(
      id: Value(id),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
      at: Value(at),
      utcOffsetMin: Value(utcOffsetMin),
      day: Value(day),
      endAt: Value(endAt),
      kind: Value(kind),
      distanceM: distanceM == null && nullToAbsent ? const Value.absent() : Value(distanceM),
      ascentM: ascentM == null && nullToAbsent ? const Value.absent() : Value(ascentM),
      descentM: descentM == null && nullToAbsent ? const Value.absent() : Value(descentM),
      energyKcal: energyKcal == null && nullToAbsent ? const Value.absent() : Value(energyKcal),
      steps: steps == null && nullToAbsent ? const Value.absent() : Value(steps),
      heightMethod: heightMethod == null && nullToAbsent ? const Value.absent() : Value(heightMethod),
      route: route == null && nullToAbsent ? const Value.absent() : Value(route),
      origin: origin == null && nullToAbsent ? const Value.absent() : Value(origin),
    );
  }

  factory Activity.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Activity(
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      at: serializer.fromJson<int>(json['at']),
      utcOffsetMin: serializer.fromJson<int>(json['utcOffsetMin']),
      day: serializer.fromJson<String>(json['day']),
      endAt: serializer.fromJson<int>(json['endAt']),
      kind: $ActivitiesTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      distanceM: serializer.fromJson<double?>(json['distanceM']),
      ascentM: serializer.fromJson<double?>(json['ascentM']),
      descentM: serializer.fromJson<double?>(json['descentM']),
      energyKcal: serializer.fromJson<double?>(json['energyKcal']),
      steps: serializer.fromJson<int?>(json['steps']),
      heightMethod: $ActivitiesTable.$converterheightMethodn.fromJson(
        serializer.fromJson<String?>(json['heightMethod']),
      ),
      route: serializer.fromJson<String?>(json['route']),
      origin: serializer.fromJson<String?>(json['origin']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'at': serializer.toJson<int>(at),
      'utcOffsetMin': serializer.toJson<int>(utcOffsetMin),
      'day': serializer.toJson<String>(day),
      'endAt': serializer.toJson<int>(endAt),
      'kind': serializer.toJson<String>($ActivitiesTable.$converterkind.toJson(kind)),
      'distanceM': serializer.toJson<double?>(distanceM),
      'ascentM': serializer.toJson<double?>(ascentM),
      'descentM': serializer.toJson<double?>(descentM),
      'energyKcal': serializer.toJson<double?>(energyKcal),
      'steps': serializer.toJson<int?>(steps),
      'heightMethod': serializer.toJson<String?>($ActivitiesTable.$converterheightMethodn.toJson(heightMethod)),
      'route': serializer.toJson<String?>(route),
      'origin': serializer.toJson<String?>(origin),
    };
  }

  Activity copyWith({
    String? id,
    Value<int?> deletedAt = const Value.absent(),
    int? at,
    int? utcOffsetMin,
    String? day,
    int? endAt,
    ActivityKind? kind,
    Value<double?> distanceM = const Value.absent(),
    Value<double?> ascentM = const Value.absent(),
    Value<double?> descentM = const Value.absent(),
    Value<double?> energyKcal = const Value.absent(),
    Value<int?> steps = const Value.absent(),
    Value<HeightMethod?> heightMethod = const Value.absent(),
    Value<String?> route = const Value.absent(),
    Value<String?> origin = const Value.absent(),
  }) => Activity(
    id: id ?? this.id,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    at: at ?? this.at,
    utcOffsetMin: utcOffsetMin ?? this.utcOffsetMin,
    day: day ?? this.day,
    endAt: endAt ?? this.endAt,
    kind: kind ?? this.kind,
    distanceM: distanceM.present ? distanceM.value : this.distanceM,
    ascentM: ascentM.present ? ascentM.value : this.ascentM,
    descentM: descentM.present ? descentM.value : this.descentM,
    energyKcal: energyKcal.present ? energyKcal.value : this.energyKcal,
    steps: steps.present ? steps.value : this.steps,
    heightMethod: heightMethod.present ? heightMethod.value : this.heightMethod,
    route: route.present ? route.value : this.route,
    origin: origin.present ? origin.value : this.origin,
  );
  Activity copyWithCompanion(ActivitiesCompanion data) {
    return Activity(
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      at: data.at.present ? data.at.value : this.at,
      utcOffsetMin: data.utcOffsetMin.present ? data.utcOffsetMin.value : this.utcOffsetMin,
      day: data.day.present ? data.day.value : this.day,
      endAt: data.endAt.present ? data.endAt.value : this.endAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      distanceM: data.distanceM.present ? data.distanceM.value : this.distanceM,
      ascentM: data.ascentM.present ? data.ascentM.value : this.ascentM,
      descentM: data.descentM.present ? data.descentM.value : this.descentM,
      energyKcal: data.energyKcal.present ? data.energyKcal.value : this.energyKcal,
      steps: data.steps.present ? data.steps.value : this.steps,
      heightMethod: data.heightMethod.present ? data.heightMethod.value : this.heightMethod,
      route: data.route.present ? data.route.value : this.route,
      origin: data.origin.present ? data.origin.value : this.origin,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Activity(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('at: $at, ')
          ..write('utcOffsetMin: $utcOffsetMin, ')
          ..write('day: $day, ')
          ..write('endAt: $endAt, ')
          ..write('kind: $kind, ')
          ..write('distanceM: $distanceM, ')
          ..write('ascentM: $ascentM, ')
          ..write('descentM: $descentM, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('steps: $steps, ')
          ..write('heightMethod: $heightMethod, ')
          ..write('route: $route, ')
          ..write('origin: $origin')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deletedAt,
    at,
    utcOffsetMin,
    day,
    endAt,
    kind,
    distanceM,
    ascentM,
    descentM,
    energyKcal,
    steps,
    heightMethod,
    route,
    origin,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Activity &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt &&
          other.at == this.at &&
          other.utcOffsetMin == this.utcOffsetMin &&
          other.day == this.day &&
          other.endAt == this.endAt &&
          other.kind == this.kind &&
          other.distanceM == this.distanceM &&
          other.ascentM == this.ascentM &&
          other.descentM == this.descentM &&
          other.energyKcal == this.energyKcal &&
          other.steps == this.steps &&
          other.heightMethod == this.heightMethod &&
          other.route == this.route &&
          other.origin == this.origin);
}

class ActivitiesCompanion extends UpdateCompanion<Activity> {
  final Value<String> id;
  final Value<int?> deletedAt;
  final Value<int> at;
  final Value<int> utcOffsetMin;
  final Value<String> day;
  final Value<int> endAt;
  final Value<ActivityKind> kind;
  final Value<double?> distanceM;
  final Value<double?> ascentM;
  final Value<double?> descentM;
  final Value<double?> energyKcal;
  final Value<int?> steps;
  final Value<HeightMethod?> heightMethod;
  final Value<String?> route;
  final Value<String?> origin;
  final Value<int> rowid;
  const ActivitiesCompanion({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.at = const Value.absent(),
    this.utcOffsetMin = const Value.absent(),
    this.day = const Value.absent(),
    this.endAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.distanceM = const Value.absent(),
    this.ascentM = const Value.absent(),
    this.descentM = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.steps = const Value.absent(),
    this.heightMethod = const Value.absent(),
    this.route = const Value.absent(),
    this.origin = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActivitiesCompanion.insert({
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required int at,
    required int utcOffsetMin,
    required String day,
    required int endAt,
    required ActivityKind kind,
    this.distanceM = const Value.absent(),
    this.ascentM = const Value.absent(),
    this.descentM = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.steps = const Value.absent(),
    this.heightMethod = const Value.absent(),
    this.route = const Value.absent(),
    this.origin = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : at = Value(at),
       utcOffsetMin = Value(utcOffsetMin),
       day = Value(day),
       endAt = Value(endAt),
       kind = Value(kind);
  static Insertable<Activity> custom({
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<int>? at,
    Expression<int>? utcOffsetMin,
    Expression<String>? day,
    Expression<int>? endAt,
    Expression<String>? kind,
    Expression<double>? distanceM,
    Expression<double>? ascentM,
    Expression<double>? descentM,
    Expression<double>? energyKcal,
    Expression<int>? steps,
    Expression<String>? heightMethod,
    Expression<String>? route,
    Expression<String>? origin,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (at != null) 'at': at,
      if (utcOffsetMin != null) 'utc_offset_min': utcOffsetMin,
      if (day != null) 'day': day,
      if (endAt != null) 'end_at': endAt,
      if (kind != null) 'kind': kind,
      if (distanceM != null) 'distance_m': distanceM,
      if (ascentM != null) 'ascent_m': ascentM,
      if (descentM != null) 'descent_m': descentM,
      if (energyKcal != null) 'energy_kcal': energyKcal,
      if (steps != null) 'steps': steps,
      if (heightMethod != null) 'height_method': heightMethod,
      if (route != null) 'route': route,
      if (origin != null) 'origin': origin,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActivitiesCompanion copyWith({
    Value<String>? id,
    Value<int?>? deletedAt,
    Value<int>? at,
    Value<int>? utcOffsetMin,
    Value<String>? day,
    Value<int>? endAt,
    Value<ActivityKind>? kind,
    Value<double?>? distanceM,
    Value<double?>? ascentM,
    Value<double?>? descentM,
    Value<double?>? energyKcal,
    Value<int?>? steps,
    Value<HeightMethod?>? heightMethod,
    Value<String?>? route,
    Value<String?>? origin,
    Value<int>? rowid,
  }) {
    return ActivitiesCompanion(
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      at: at ?? this.at,
      utcOffsetMin: utcOffsetMin ?? this.utcOffsetMin,
      day: day ?? this.day,
      endAt: endAt ?? this.endAt,
      kind: kind ?? this.kind,
      distanceM: distanceM ?? this.distanceM,
      ascentM: ascentM ?? this.ascentM,
      descentM: descentM ?? this.descentM,
      energyKcal: energyKcal ?? this.energyKcal,
      steps: steps ?? this.steps,
      heightMethod: heightMethod ?? this.heightMethod,
      route: route ?? this.route,
      origin: origin ?? this.origin,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (utcOffsetMin.present) {
      map['utc_offset_min'] = Variable<int>(utcOffsetMin.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (endAt.present) {
      map['end_at'] = Variable<int>(endAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($ActivitiesTable.$converterkind.toSql(kind.value));
    }
    if (distanceM.present) {
      map['distance_m'] = Variable<double>(distanceM.value);
    }
    if (ascentM.present) {
      map['ascent_m'] = Variable<double>(ascentM.value);
    }
    if (descentM.present) {
      map['descent_m'] = Variable<double>(descentM.value);
    }
    if (energyKcal.present) {
      map['energy_kcal'] = Variable<double>(energyKcal.value);
    }
    if (steps.present) {
      map['steps'] = Variable<int>(steps.value);
    }
    if (heightMethod.present) {
      map['height_method'] = Variable<String>($ActivitiesTable.$converterheightMethodn.toSql(heightMethod.value));
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivitiesCompanion(')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('at: $at, ')
          ..write('utcOffsetMin: $utcOffsetMin, ')
          ..write('day: $day, ')
          ..write('endAt: $endAt, ')
          ..write('kind: $kind, ')
          ..write('distanceM: $distanceM, ')
          ..write('ascentM: $ascentM, ')
          ..write('descentM: $descentM, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('steps: $steps, ')
          ..write('heightMethod: $heightMethod, ')
          ..write('route: $route, ')
          ..write('origin: $origin, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrackPointsTable extends TrackPoints with TableInfo<$TrackPointsTable, TrackPoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackPointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _activityMeta = const VerificationMeta('activity');
  @override
  late final GeneratedColumn<String> activity = GeneratedColumn<String>(
    'activity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES activities (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accuracyMMeta = const VerificationMeta('accuracyM');
  @override
  late final GeneratedColumn<double> accuracyM = GeneratedColumn<double>(
    'accuracy_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pressureHpaMeta = const VerificationMeta('pressureHpa');
  @override
  late final GeneratedColumn<double> pressureHpa = GeneratedColumn<double>(
    'pressure_hpa',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMMeta = const VerificationMeta('heightM');
  @override
  late final GeneratedColumn<double> heightM = GeneratedColumn<double>(
    'height_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [activity, at, lat, lon, accuracyM, pressureHpa, heightM];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_points';
  @override
  VerificationContext validateIntegrity(Insertable<TrackPoint> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('activity')) {
      context.handle(_activityMeta, activity.isAcceptableOrUnknown(data['activity']!, _activityMeta));
    } else if (isInserting) {
      context.missing(_activityMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(_latMeta, lat.isAcceptableOrUnknown(data['lat']!, _latMeta));
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(_lonMeta, lon.isAcceptableOrUnknown(data['lon']!, _lonMeta));
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('accuracy_m')) {
      context.handle(_accuracyMMeta, accuracyM.isAcceptableOrUnknown(data['accuracy_m']!, _accuracyMMeta));
    } else if (isInserting) {
      context.missing(_accuracyMMeta);
    }
    if (data.containsKey('pressure_hpa')) {
      context.handle(_pressureHpaMeta, pressureHpa.isAcceptableOrUnknown(data['pressure_hpa']!, _pressureHpaMeta));
    }
    if (data.containsKey('height_m')) {
      context.handle(_heightMMeta, heightM.isAcceptableOrUnknown(data['height_m']!, _heightMMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {activity, at};
  @override
  TrackPoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackPoint(
      activity: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}activity'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}at'])!,
      lat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lat'])!,
      lon: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lon'])!,
      accuracyM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}accuracy_m'])!,
      pressureHpa: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}pressure_hpa']),
      heightM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}height_m']),
    );
  }

  @override
  $TrackPointsTable createAlias(String alias) {
    return $TrackPointsTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class TrackPoint extends DataClass implements Insertable<TrackPoint> {
  final String activity;
  final int at;
  final double lat;
  final double lon;
  final double accuracyM;
  final double? pressureHpa;

  /// Výška nad začiatkom trasy.
  final double? heightM;
  const TrackPoint({
    required this.activity,
    required this.at,
    required this.lat,
    required this.lon,
    required this.accuracyM,
    this.pressureHpa,
    this.heightM,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['activity'] = Variable<String>(activity);
    map['at'] = Variable<int>(at);
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['accuracy_m'] = Variable<double>(accuracyM);
    if (!nullToAbsent || pressureHpa != null) {
      map['pressure_hpa'] = Variable<double>(pressureHpa);
    }
    if (!nullToAbsent || heightM != null) {
      map['height_m'] = Variable<double>(heightM);
    }
    return map;
  }

  TrackPointsCompanion toCompanion(bool nullToAbsent) {
    return TrackPointsCompanion(
      activity: Value(activity),
      at: Value(at),
      lat: Value(lat),
      lon: Value(lon),
      accuracyM: Value(accuracyM),
      pressureHpa: pressureHpa == null && nullToAbsent ? const Value.absent() : Value(pressureHpa),
      heightM: heightM == null && nullToAbsent ? const Value.absent() : Value(heightM),
    );
  }

  factory TrackPoint.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackPoint(
      activity: serializer.fromJson<String>(json['activity']),
      at: serializer.fromJson<int>(json['at']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      accuracyM: serializer.fromJson<double>(json['accuracyM']),
      pressureHpa: serializer.fromJson<double?>(json['pressureHpa']),
      heightM: serializer.fromJson<double?>(json['heightM']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'activity': serializer.toJson<String>(activity),
      'at': serializer.toJson<int>(at),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'accuracyM': serializer.toJson<double>(accuracyM),
      'pressureHpa': serializer.toJson<double?>(pressureHpa),
      'heightM': serializer.toJson<double?>(heightM),
    };
  }

  TrackPoint copyWith({
    String? activity,
    int? at,
    double? lat,
    double? lon,
    double? accuracyM,
    Value<double?> pressureHpa = const Value.absent(),
    Value<double?> heightM = const Value.absent(),
  }) => TrackPoint(
    activity: activity ?? this.activity,
    at: at ?? this.at,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    accuracyM: accuracyM ?? this.accuracyM,
    pressureHpa: pressureHpa.present ? pressureHpa.value : this.pressureHpa,
    heightM: heightM.present ? heightM.value : this.heightM,
  );
  TrackPoint copyWithCompanion(TrackPointsCompanion data) {
    return TrackPoint(
      activity: data.activity.present ? data.activity.value : this.activity,
      at: data.at.present ? data.at.value : this.at,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      accuracyM: data.accuracyM.present ? data.accuracyM.value : this.accuracyM,
      pressureHpa: data.pressureHpa.present ? data.pressureHpa.value : this.pressureHpa,
      heightM: data.heightM.present ? data.heightM.value : this.heightM,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackPoint(')
          ..write('activity: $activity, ')
          ..write('at: $at, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('accuracyM: $accuracyM, ')
          ..write('pressureHpa: $pressureHpa, ')
          ..write('heightM: $heightM')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(activity, at, lat, lon, accuracyM, pressureHpa, heightM);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackPoint &&
          other.activity == this.activity &&
          other.at == this.at &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.accuracyM == this.accuracyM &&
          other.pressureHpa == this.pressureHpa &&
          other.heightM == this.heightM);
}

class TrackPointsCompanion extends UpdateCompanion<TrackPoint> {
  final Value<String> activity;
  final Value<int> at;
  final Value<double> lat;
  final Value<double> lon;
  final Value<double> accuracyM;
  final Value<double?> pressureHpa;
  final Value<double?> heightM;
  const TrackPointsCompanion({
    this.activity = const Value.absent(),
    this.at = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.accuracyM = const Value.absent(),
    this.pressureHpa = const Value.absent(),
    this.heightM = const Value.absent(),
  });
  TrackPointsCompanion.insert({
    required String activity,
    required int at,
    required double lat,
    required double lon,
    required double accuracyM,
    this.pressureHpa = const Value.absent(),
    this.heightM = const Value.absent(),
  }) : activity = Value(activity),
       at = Value(at),
       lat = Value(lat),
       lon = Value(lon),
       accuracyM = Value(accuracyM);
  static Insertable<TrackPoint> custom({
    Expression<String>? activity,
    Expression<int>? at,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<double>? accuracyM,
    Expression<double>? pressureHpa,
    Expression<double>? heightM,
  }) {
    return RawValuesInsertable({
      if (activity != null) 'activity': activity,
      if (at != null) 'at': at,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (accuracyM != null) 'accuracy_m': accuracyM,
      if (pressureHpa != null) 'pressure_hpa': pressureHpa,
      if (heightM != null) 'height_m': heightM,
    });
  }

  TrackPointsCompanion copyWith({
    Value<String>? activity,
    Value<int>? at,
    Value<double>? lat,
    Value<double>? lon,
    Value<double>? accuracyM,
    Value<double?>? pressureHpa,
    Value<double?>? heightM,
  }) {
    return TrackPointsCompanion(
      activity: activity ?? this.activity,
      at: at ?? this.at,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      accuracyM: accuracyM ?? this.accuracyM,
      pressureHpa: pressureHpa ?? this.pressureHpa,
      heightM: heightM ?? this.heightM,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (activity.present) {
      map['activity'] = Variable<String>(activity.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (accuracyM.present) {
      map['accuracy_m'] = Variable<double>(accuracyM.value);
    }
    if (pressureHpa.present) {
      map['pressure_hpa'] = Variable<double>(pressureHpa.value);
    }
    if (heightM.present) {
      map['height_m'] = Variable<double>(heightM.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackPointsCompanion(')
          ..write('activity: $activity, ')
          ..write('at: $at, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('accuracyM: $accuracyM, ')
          ..write('pressureHpa: $pressureHpa, ')
          ..write('heightM: $heightM')
          ..write(')'))
        .toString();
  }
}

class $StepDaysTable extends StepDays with TableInfo<$StepDaysTable, StepDay> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StepDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepsMeta = const VerificationMeta('steps');
  @override
  late final GeneratedColumn<int> steps = GeneratedColumn<int>(
    'steps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RecordSource, String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<RecordSource>($StepDaysTable.$convertersource);
  @override
  List<GeneratedColumn> get $columns => [day, steps, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'step_days';
  @override
  VerificationContext validateIntegrity(Insertable<StepDay> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('steps')) {
      context.handle(_stepsMeta, steps.isAcceptableOrUnknown(data['steps']!, _stepsMeta));
    } else if (isInserting) {
      context.missing(_stepsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  StepDay map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StepDay(
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      steps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}steps'])!,
      source: $StepDaysTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      ),
    );
  }

  @override
  $StepDaysTable createAlias(String alias) {
    return $StepDaysTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RecordSource, String, String> $convertersource = const EnumNameConverter<RecordSource>(
    RecordSource.values,
  );
}

class StepDay extends DataClass implements Insertable<StepDay> {
  final String day;
  final int steps;
  final RecordSource source;
  const StepDay({required this.day, required this.steps, required this.source});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['steps'] = Variable<int>(steps);
    {
      map['source'] = Variable<String>($StepDaysTable.$convertersource.toSql(source));
    }
    return map;
  }

  StepDaysCompanion toCompanion(bool nullToAbsent) {
    return StepDaysCompanion(day: Value(day), steps: Value(steps), source: Value(source));
  }

  factory StepDay.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StepDay(
      day: serializer.fromJson<String>(json['day']),
      steps: serializer.fromJson<int>(json['steps']),
      source: $StepDaysTable.$convertersource.fromJson(serializer.fromJson<String>(json['source'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'steps': serializer.toJson<int>(steps),
      'source': serializer.toJson<String>($StepDaysTable.$convertersource.toJson(source)),
    };
  }

  StepDay copyWith({String? day, int? steps, RecordSource? source}) =>
      StepDay(day: day ?? this.day, steps: steps ?? this.steps, source: source ?? this.source);
  StepDay copyWithCompanion(StepDaysCompanion data) {
    return StepDay(
      day: data.day.present ? data.day.value : this.day,
      steps: data.steps.present ? data.steps.value : this.steps,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StepDay(')
          ..write('day: $day, ')
          ..write('steps: $steps, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, steps, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StepDay && other.day == this.day && other.steps == this.steps && other.source == this.source);
}

class StepDaysCompanion extends UpdateCompanion<StepDay> {
  final Value<String> day;
  final Value<int> steps;
  final Value<RecordSource> source;
  final Value<int> rowid;
  const StepDaysCompanion({
    this.day = const Value.absent(),
    this.steps = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StepDaysCompanion.insert({
    required String day,
    required int steps,
    required RecordSource source,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       steps = Value(steps),
       source = Value(source);
  static Insertable<StepDay> custom({
    Expression<String>? day,
    Expression<int>? steps,
    Expression<String>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (steps != null) 'steps': steps,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StepDaysCompanion copyWith({Value<String>? day, Value<int>? steps, Value<RecordSource>? source, Value<int>? rowid}) {
    return StepDaysCompanion(
      day: day ?? this.day,
      steps: steps ?? this.steps,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (steps.present) {
      map['steps'] = Variable<int>(steps.value);
    }
    if (source.present) {
      map['source'] = Variable<String>($StepDaysTable.$convertersource.toSql(source.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StepDaysCompanion(')
          ..write('day: $day, ')
          ..write('steps: $steps, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HealthDaysTable extends HealthDays with TableInfo<$HealthDaysTable, HealthDay> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HealthDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepsMeta = const VerificationMeta('steps');
  @override
  late final GeneratedColumn<int> steps = GeneratedColumn<int>(
    'steps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sleepMinMeta = const VerificationMeta('sleepMin');
  @override
  late final GeneratedColumn<int> sleepMin = GeneratedColumn<int>(
    'sleep_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _restingBpmMeta = const VerificationMeta('restingBpm');
  @override
  late final GeneratedColumn<int> restingBpm = GeneratedColumn<int>(
    'resting_bpm',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _meanBpmMeta = const VerificationMeta('meanBpm');
  @override
  late final GeneratedColumn<int> meanBpm = GeneratedColumn<int>(
    'mean_bpm',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _minBpmMeta = const VerificationMeta('minBpm');
  @override
  late final GeneratedColumn<int> minBpm = GeneratedColumn<int>(
    'min_bpm',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxBpmMeta = const VerificationMeta('maxBpm');
  @override
  late final GeneratedColumn<int> maxBpm = GeneratedColumn<int>(
    'max_bpm',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [day, steps, sleepMin, restingBpm, meanBpm, minBpm, maxBpm];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'health_days';
  @override
  VerificationContext validateIntegrity(Insertable<HealthDay> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('steps')) {
      context.handle(_stepsMeta, steps.isAcceptableOrUnknown(data['steps']!, _stepsMeta));
    }
    if (data.containsKey('sleep_min')) {
      context.handle(_sleepMinMeta, sleepMin.isAcceptableOrUnknown(data['sleep_min']!, _sleepMinMeta));
    }
    if (data.containsKey('resting_bpm')) {
      context.handle(_restingBpmMeta, restingBpm.isAcceptableOrUnknown(data['resting_bpm']!, _restingBpmMeta));
    }
    if (data.containsKey('mean_bpm')) {
      context.handle(_meanBpmMeta, meanBpm.isAcceptableOrUnknown(data['mean_bpm']!, _meanBpmMeta));
    }
    if (data.containsKey('min_bpm')) {
      context.handle(_minBpmMeta, minBpm.isAcceptableOrUnknown(data['min_bpm']!, _minBpmMeta));
    }
    if (data.containsKey('max_bpm')) {
      context.handle(_maxBpmMeta, maxBpm.isAcceptableOrUnknown(data['max_bpm']!, _maxBpmMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  HealthDay map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HealthDay(
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      steps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}steps']),
      sleepMin: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sleep_min']),
      restingBpm: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}resting_bpm']),
      meanBpm: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}mean_bpm']),
      minBpm: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}min_bpm']),
      maxBpm: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}max_bpm']),
    );
  }

  @override
  $HealthDaysTable createAlias(String alias) {
    return $HealthDaysTable(attachedDatabase, alias);
  }
}

class HealthDay extends DataClass implements Insertable<HealthDay> {
  final String day;
  final int? steps;

  /// Noc patrí dňu, v ktorom sa človek zobudil.
  final int? sleepMin;
  final int? restingBpm;
  final int? meanBpm;
  final int? minBpm;
  final int? maxBpm;
  const HealthDay({
    required this.day,
    this.steps,
    this.sleepMin,
    this.restingBpm,
    this.meanBpm,
    this.minBpm,
    this.maxBpm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    if (!nullToAbsent || steps != null) {
      map['steps'] = Variable<int>(steps);
    }
    if (!nullToAbsent || sleepMin != null) {
      map['sleep_min'] = Variable<int>(sleepMin);
    }
    if (!nullToAbsent || restingBpm != null) {
      map['resting_bpm'] = Variable<int>(restingBpm);
    }
    if (!nullToAbsent || meanBpm != null) {
      map['mean_bpm'] = Variable<int>(meanBpm);
    }
    if (!nullToAbsent || minBpm != null) {
      map['min_bpm'] = Variable<int>(minBpm);
    }
    if (!nullToAbsent || maxBpm != null) {
      map['max_bpm'] = Variable<int>(maxBpm);
    }
    return map;
  }

  HealthDaysCompanion toCompanion(bool nullToAbsent) {
    return HealthDaysCompanion(
      day: Value(day),
      steps: steps == null && nullToAbsent ? const Value.absent() : Value(steps),
      sleepMin: sleepMin == null && nullToAbsent ? const Value.absent() : Value(sleepMin),
      restingBpm: restingBpm == null && nullToAbsent ? const Value.absent() : Value(restingBpm),
      meanBpm: meanBpm == null && nullToAbsent ? const Value.absent() : Value(meanBpm),
      minBpm: minBpm == null && nullToAbsent ? const Value.absent() : Value(minBpm),
      maxBpm: maxBpm == null && nullToAbsent ? const Value.absent() : Value(maxBpm),
    );
  }

  factory HealthDay.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HealthDay(
      day: serializer.fromJson<String>(json['day']),
      steps: serializer.fromJson<int?>(json['steps']),
      sleepMin: serializer.fromJson<int?>(json['sleepMin']),
      restingBpm: serializer.fromJson<int?>(json['restingBpm']),
      meanBpm: serializer.fromJson<int?>(json['meanBpm']),
      minBpm: serializer.fromJson<int?>(json['minBpm']),
      maxBpm: serializer.fromJson<int?>(json['maxBpm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'steps': serializer.toJson<int?>(steps),
      'sleepMin': serializer.toJson<int?>(sleepMin),
      'restingBpm': serializer.toJson<int?>(restingBpm),
      'meanBpm': serializer.toJson<int?>(meanBpm),
      'minBpm': serializer.toJson<int?>(minBpm),
      'maxBpm': serializer.toJson<int?>(maxBpm),
    };
  }

  HealthDay copyWith({
    String? day,
    Value<int?> steps = const Value.absent(),
    Value<int?> sleepMin = const Value.absent(),
    Value<int?> restingBpm = const Value.absent(),
    Value<int?> meanBpm = const Value.absent(),
    Value<int?> minBpm = const Value.absent(),
    Value<int?> maxBpm = const Value.absent(),
  }) => HealthDay(
    day: day ?? this.day,
    steps: steps.present ? steps.value : this.steps,
    sleepMin: sleepMin.present ? sleepMin.value : this.sleepMin,
    restingBpm: restingBpm.present ? restingBpm.value : this.restingBpm,
    meanBpm: meanBpm.present ? meanBpm.value : this.meanBpm,
    minBpm: minBpm.present ? minBpm.value : this.minBpm,
    maxBpm: maxBpm.present ? maxBpm.value : this.maxBpm,
  );
  HealthDay copyWithCompanion(HealthDaysCompanion data) {
    return HealthDay(
      day: data.day.present ? data.day.value : this.day,
      steps: data.steps.present ? data.steps.value : this.steps,
      sleepMin: data.sleepMin.present ? data.sleepMin.value : this.sleepMin,
      restingBpm: data.restingBpm.present ? data.restingBpm.value : this.restingBpm,
      meanBpm: data.meanBpm.present ? data.meanBpm.value : this.meanBpm,
      minBpm: data.minBpm.present ? data.minBpm.value : this.minBpm,
      maxBpm: data.maxBpm.present ? data.maxBpm.value : this.maxBpm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HealthDay(')
          ..write('day: $day, ')
          ..write('steps: $steps, ')
          ..write('sleepMin: $sleepMin, ')
          ..write('restingBpm: $restingBpm, ')
          ..write('meanBpm: $meanBpm, ')
          ..write('minBpm: $minBpm, ')
          ..write('maxBpm: $maxBpm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, steps, sleepMin, restingBpm, meanBpm, minBpm, maxBpm);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HealthDay &&
          other.day == this.day &&
          other.steps == this.steps &&
          other.sleepMin == this.sleepMin &&
          other.restingBpm == this.restingBpm &&
          other.meanBpm == this.meanBpm &&
          other.minBpm == this.minBpm &&
          other.maxBpm == this.maxBpm);
}

class HealthDaysCompanion extends UpdateCompanion<HealthDay> {
  final Value<String> day;
  final Value<int?> steps;
  final Value<int?> sleepMin;
  final Value<int?> restingBpm;
  final Value<int?> meanBpm;
  final Value<int?> minBpm;
  final Value<int?> maxBpm;
  final Value<int> rowid;
  const HealthDaysCompanion({
    this.day = const Value.absent(),
    this.steps = const Value.absent(),
    this.sleepMin = const Value.absent(),
    this.restingBpm = const Value.absent(),
    this.meanBpm = const Value.absent(),
    this.minBpm = const Value.absent(),
    this.maxBpm = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HealthDaysCompanion.insert({
    required String day,
    this.steps = const Value.absent(),
    this.sleepMin = const Value.absent(),
    this.restingBpm = const Value.absent(),
    this.meanBpm = const Value.absent(),
    this.minBpm = const Value.absent(),
    this.maxBpm = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : day = Value(day);
  static Insertable<HealthDay> custom({
    Expression<String>? day,
    Expression<int>? steps,
    Expression<int>? sleepMin,
    Expression<int>? restingBpm,
    Expression<int>? meanBpm,
    Expression<int>? minBpm,
    Expression<int>? maxBpm,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (steps != null) 'steps': steps,
      if (sleepMin != null) 'sleep_min': sleepMin,
      if (restingBpm != null) 'resting_bpm': restingBpm,
      if (meanBpm != null) 'mean_bpm': meanBpm,
      if (minBpm != null) 'min_bpm': minBpm,
      if (maxBpm != null) 'max_bpm': maxBpm,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HealthDaysCompanion copyWith({
    Value<String>? day,
    Value<int?>? steps,
    Value<int?>? sleepMin,
    Value<int?>? restingBpm,
    Value<int?>? meanBpm,
    Value<int?>? minBpm,
    Value<int?>? maxBpm,
    Value<int>? rowid,
  }) {
    return HealthDaysCompanion(
      day: day ?? this.day,
      steps: steps ?? this.steps,
      sleepMin: sleepMin ?? this.sleepMin,
      restingBpm: restingBpm ?? this.restingBpm,
      meanBpm: meanBpm ?? this.meanBpm,
      minBpm: minBpm ?? this.minBpm,
      maxBpm: maxBpm ?? this.maxBpm,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (steps.present) {
      map['steps'] = Variable<int>(steps.value);
    }
    if (sleepMin.present) {
      map['sleep_min'] = Variable<int>(sleepMin.value);
    }
    if (restingBpm.present) {
      map['resting_bpm'] = Variable<int>(restingBpm.value);
    }
    if (meanBpm.present) {
      map['mean_bpm'] = Variable<int>(meanBpm.value);
    }
    if (minBpm.present) {
      map['min_bpm'] = Variable<int>(minBpm.value);
    }
    if (maxBpm.present) {
      map['max_bpm'] = Variable<int>(maxBpm.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HealthDaysCompanion(')
          ..write('day: $day, ')
          ..write('steps: $steps, ')
          ..write('sleepMin: $sleepMin, ')
          ..write('restingBpm: $restingBpm, ')
          ..write('meanBpm: $meanBpm, ')
          ..write('minBpm: $minBpm, ')
          ..write('maxBpm: $maxBpm, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChangeLogsTable extends ChangeLogs with TableInfo<$ChangeLogsTable, ChangeLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChangeLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _changedTableMeta = const VerificationMeta('changedTable');
  @override
  late final GeneratedColumn<String> changedTable = GeneratedColumn<String>(
    'changed_table',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordMeta = const VerificationMeta('record');
  @override
  late final GeneratedColumn<String> record = GeneratedColumn<String>(
    'record',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oldValueMeta = const VerificationMeta('oldValue');
  @override
  late final GeneratedColumn<String> oldValue = GeneratedColumn<String>(
    'old_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, changedTable, record, at, oldValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'change_logs';
  @override
  VerificationContext validateIntegrity(Insertable<ChangeLog> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('changed_table')) {
      context.handle(_changedTableMeta, changedTable.isAcceptableOrUnknown(data['changed_table']!, _changedTableMeta));
    } else if (isInserting) {
      context.missing(_changedTableMeta);
    }
    if (data.containsKey('record')) {
      context.handle(_recordMeta, record.isAcceptableOrUnknown(data['record']!, _recordMeta));
    } else if (isInserting) {
      context.missing(_recordMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('old_value')) {
      context.handle(_oldValueMeta, oldValue.isAcceptableOrUnknown(data['old_value']!, _oldValueMeta));
    } else if (isInserting) {
      context.missing(_oldValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChangeLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChangeLog(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      changedTable: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}changed_table'])!,
      record: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}record'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}at'])!,
      oldValue: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}old_value'])!,
    );
  }

  @override
  $ChangeLogsTable createAlias(String alias) {
    return $ChangeLogsTable(attachedDatabase, alias);
  }
}

class ChangeLog extends DataClass implements Insertable<ChangeLog> {
  final int id;
  final String changedTable;
  final String record;
  final int at;
  final String oldValue;
  const ChangeLog({
    required this.id,
    required this.changedTable,
    required this.record,
    required this.at,
    required this.oldValue,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['changed_table'] = Variable<String>(changedTable);
    map['record'] = Variable<String>(record);
    map['at'] = Variable<int>(at);
    map['old_value'] = Variable<String>(oldValue);
    return map;
  }

  ChangeLogsCompanion toCompanion(bool nullToAbsent) {
    return ChangeLogsCompanion(
      id: Value(id),
      changedTable: Value(changedTable),
      record: Value(record),
      at: Value(at),
      oldValue: Value(oldValue),
    );
  }

  factory ChangeLog.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChangeLog(
      id: serializer.fromJson<int>(json['id']),
      changedTable: serializer.fromJson<String>(json['changedTable']),
      record: serializer.fromJson<String>(json['record']),
      at: serializer.fromJson<int>(json['at']),
      oldValue: serializer.fromJson<String>(json['oldValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'changedTable': serializer.toJson<String>(changedTable),
      'record': serializer.toJson<String>(record),
      'at': serializer.toJson<int>(at),
      'oldValue': serializer.toJson<String>(oldValue),
    };
  }

  ChangeLog copyWith({int? id, String? changedTable, String? record, int? at, String? oldValue}) => ChangeLog(
    id: id ?? this.id,
    changedTable: changedTable ?? this.changedTable,
    record: record ?? this.record,
    at: at ?? this.at,
    oldValue: oldValue ?? this.oldValue,
  );
  ChangeLog copyWithCompanion(ChangeLogsCompanion data) {
    return ChangeLog(
      id: data.id.present ? data.id.value : this.id,
      changedTable: data.changedTable.present ? data.changedTable.value : this.changedTable,
      record: data.record.present ? data.record.value : this.record,
      at: data.at.present ? data.at.value : this.at,
      oldValue: data.oldValue.present ? data.oldValue.value : this.oldValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChangeLog(')
          ..write('id: $id, ')
          ..write('changedTable: $changedTable, ')
          ..write('record: $record, ')
          ..write('at: $at, ')
          ..write('oldValue: $oldValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, changedTable, record, at, oldValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChangeLog &&
          other.id == this.id &&
          other.changedTable == this.changedTable &&
          other.record == this.record &&
          other.at == this.at &&
          other.oldValue == this.oldValue);
}

class ChangeLogsCompanion extends UpdateCompanion<ChangeLog> {
  final Value<int> id;
  final Value<String> changedTable;
  final Value<String> record;
  final Value<int> at;
  final Value<String> oldValue;
  const ChangeLogsCompanion({
    this.id = const Value.absent(),
    this.changedTable = const Value.absent(),
    this.record = const Value.absent(),
    this.at = const Value.absent(),
    this.oldValue = const Value.absent(),
  });
  ChangeLogsCompanion.insert({
    this.id = const Value.absent(),
    required String changedTable,
    required String record,
    required int at,
    required String oldValue,
  }) : changedTable = Value(changedTable),
       record = Value(record),
       at = Value(at),
       oldValue = Value(oldValue);
  static Insertable<ChangeLog> custom({
    Expression<int>? id,
    Expression<String>? changedTable,
    Expression<String>? record,
    Expression<int>? at,
    Expression<String>? oldValue,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (changedTable != null) 'changed_table': changedTable,
      if (record != null) 'record': record,
      if (at != null) 'at': at,
      if (oldValue != null) 'old_value': oldValue,
    });
  }

  ChangeLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? changedTable,
    Value<String>? record,
    Value<int>? at,
    Value<String>? oldValue,
  }) {
    return ChangeLogsCompanion(
      id: id ?? this.id,
      changedTable: changedTable ?? this.changedTable,
      record: record ?? this.record,
      at: at ?? this.at,
      oldValue: oldValue ?? this.oldValue,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (changedTable.present) {
      map['changed_table'] = Variable<String>(changedTable.value);
    }
    if (record.present) {
      map['record'] = Variable<String>(record.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (oldValue.present) {
      map['old_value'] = Variable<String>(oldValue.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChangeLogsCompanion(')
          ..write('id: $id, ')
          ..write('changedTable: $changedTable, ')
          ..write('record: $record, ')
          ..write('at: $at, ')
          ..write('oldValue: $oldValue')
          ..write(')'))
        .toString();
  }
}

abstract class _$BefittingDb extends GeneratedDatabase {
  _$BefittingDb(QueryExecutor e) : super(e);
  $BefittingDbManager get managers => $BefittingDbManager(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $FoodsTable foods = $FoodsTable(this);
  late final $RecipesTable recipes = $RecipesTable(this);
  late final $RecipeItemsTable recipeItems = $RecipeItemsTable(this);
  late final $MealsTable meals = $MealsTable(this);
  late final $MealItemsTable mealItems = $MealItemsTable(this);
  late final $FavoritesTable favorites = $FavoritesTable(this);
  late final $FavoriteItemsTable favoriteItems = $FavoriteItemsTable(this);
  late final $PhotosTable photos = $PhotosTable(this);
  late final $BodyMeasuresTable bodyMeasures = $BodyMeasuresTable(this);
  late final $DaysTable days = $DaysTable(this);
  late final $KnownRoutesTable knownRoutes = $KnownRoutesTable(this);
  late final $ActivitiesTable activities = $ActivitiesTable(this);
  late final $TrackPointsTable trackPoints = $TrackPointsTable(this);
  late final $StepDaysTable stepDays = $StepDaysTable(this);
  late final $HealthDaysTable healthDays = $HealthDaysTable(this);
  late final $ChangeLogsTable changeLogs = $ChangeLogsTable(this);
  late final Index foodsBarcode = Index('foods_barcode', 'CREATE INDEX foods_barcode ON foods (barcode)');
  late final Index recipeItemsRecipe = Index(
    'recipe_items_recipe',
    'CREATE INDEX recipe_items_recipe ON recipe_items (recipe)',
  );
  late final Index recipeItemsFood = Index(
    'recipe_items_food',
    'CREATE INDEX recipe_items_food ON recipe_items (food)',
  );
  late final Index mealsDay = Index('meals_day', 'CREATE INDEX meals_day ON meals (day)');
  late final Index mealItemsMeal = Index('meal_items_meal', 'CREATE INDEX meal_items_meal ON meal_items (meal)');
  late final Index favoriteItemsFavorite = Index(
    'favorite_items_favorite',
    'CREATE INDEX favorite_items_favorite ON favorite_items (favorite)',
  );
  late final Index photosMeal = Index('photos_meal', 'CREATE INDEX photos_meal ON photos (meal)');
  late final Index bodyMeasuresDay = Index(
    'body_measures_day',
    'CREATE INDEX body_measures_day ON body_measures (kind, day)',
  );
  late final Index activitiesDay = Index('activities_day', 'CREATE INDEX activities_day ON activities (day)');
  late final Index activitiesRoute = Index('activities_route', 'CREATE INDEX activities_route ON activities (route)');
  late final Index changeLogsRecord = Index(
    'change_logs_record',
    'CREATE INDEX change_logs_record ON change_logs (changed_table, record)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    profiles,
    foods,
    recipes,
    recipeItems,
    meals,
    mealItems,
    favorites,
    favoriteItems,
    photos,
    bodyMeasures,
    days,
    knownRoutes,
    activities,
    trackPoints,
    stepDays,
    healthDays,
    changeLogs,
    foodsBarcode,
    recipeItemsRecipe,
    recipeItemsFood,
    mealsDay,
    mealItemsMeal,
    favoriteItemsFavorite,
    photosMeal,
    bodyMeasuresDay,
    activitiesDay,
    activitiesRoute,
    changeLogsRecord,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('recipes', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('recipe_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('meals', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('meal_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('favorites', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('favorite_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('meals', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('photos', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('known_routes', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('activities', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('activities', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('track_points', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ProfilesTableCreateCompanionBuilder =
    ProfilesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<double?> heightCm,
      Value<int?> birthYear,
      Value<Sex?> sex,
      Value<double?> targetWeightKg,
      Value<double?> goalKcal,
      Value<double?> goalProteinG,
      Value<double> activityFactor,
      Value<int> dayEndHour,
      Value<int> rowid,
    });
typedef $$ProfilesTableUpdateCompanionBuilder =
    ProfilesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<double?> heightCm,
      Value<int?> birthYear,
      Value<Sex?> sex,
      Value<double?> targetWeightKg,
      Value<double?> goalKcal,
      Value<double?> goalProteinG,
      Value<double> activityFactor,
      Value<int> dayEndHour,
      Value<int> rowid,
    });

class $$ProfilesTableFilterComposer extends Composer<_$BefittingDb, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get birthYear =>
      $composableBuilder(column: $table.birthYear, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Sex?, Sex, String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get targetWeightKg =>
      $composableBuilder(column: $table.targetWeightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get goalKcal =>
      $composableBuilder(column: $table.goalKcal, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get goalProteinG =>
      $composableBuilder(column: $table.goalProteinG, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get activityFactor =>
      $composableBuilder(column: $table.activityFactor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dayEndHour =>
      $composableBuilder(column: $table.dayEndHour, builder: (column) => ColumnFilters(column));
}

class $$ProfilesTableOrderingComposer extends Composer<_$BefittingDb, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get birthYear =>
      $composableBuilder(column: $table.birthYear, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get targetWeightKg =>
      $composableBuilder(column: $table.targetWeightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get goalKcal =>
      $composableBuilder(column: $table.goalKcal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get goalProteinG =>
      $composableBuilder(column: $table.goalProteinG, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get activityFactor =>
      $composableBuilder(column: $table.activityFactor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dayEndHour =>
      $composableBuilder(column: $table.dayEndHour, builder: (column) => ColumnOrderings(column));
}

class $$ProfilesTableAnnotationComposer extends Composer<_$BefittingDb, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<double> get heightCm => $composableBuilder(column: $table.heightCm, builder: (column) => column);

  GeneratedColumn<int> get birthYear => $composableBuilder(column: $table.birthYear, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Sex?, String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<double> get targetWeightKg =>
      $composableBuilder(column: $table.targetWeightKg, builder: (column) => column);

  GeneratedColumn<double> get goalKcal => $composableBuilder(column: $table.goalKcal, builder: (column) => column);

  GeneratedColumn<double> get goalProteinG =>
      $composableBuilder(column: $table.goalProteinG, builder: (column) => column);

  GeneratedColumn<double> get activityFactor =>
      $composableBuilder(column: $table.activityFactor, builder: (column) => column);

  GeneratedColumn<int> get dayEndHour => $composableBuilder(column: $table.dayEndHour, builder: (column) => column);
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $ProfilesTable,
          Profile,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (Profile, BaseReferences<_$BefittingDb, $ProfilesTable, Profile>),
          Profile,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$BefittingDb db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<double?> heightCm = const Value.absent(),
                Value<int?> birthYear = const Value.absent(),
                Value<Sex?> sex = const Value.absent(),
                Value<double?> targetWeightKg = const Value.absent(),
                Value<double?> goalKcal = const Value.absent(),
                Value<double?> goalProteinG = const Value.absent(),
                Value<double> activityFactor = const Value.absent(),
                Value<int> dayEndHour = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion(
                id: id,
                deletedAt: deletedAt,
                heightCm: heightCm,
                birthYear: birthYear,
                sex: sex,
                targetWeightKg: targetWeightKg,
                goalKcal: goalKcal,
                goalProteinG: goalProteinG,
                activityFactor: activityFactor,
                dayEndHour: dayEndHour,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<double?> heightCm = const Value.absent(),
                Value<int?> birthYear = const Value.absent(),
                Value<Sex?> sex = const Value.absent(),
                Value<double?> targetWeightKg = const Value.absent(),
                Value<double?> goalKcal = const Value.absent(),
                Value<double?> goalProteinG = const Value.absent(),
                Value<double> activityFactor = const Value.absent(),
                Value<int> dayEndHour = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                heightCm: heightCm,
                birthYear: birthYear,
                sex: sex,
                targetWeightKg: targetWeightKg,
                goalKcal: goalKcal,
                goalProteinG: goalProteinG,
                activityFactor: activityFactor,
                dayEndHour: dayEndHour,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $ProfilesTable,
      Profile,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (Profile, BaseReferences<_$BefittingDb, $ProfilesTable, Profile>),
      Profile,
      PrefetchHooks Function()
    >;
typedef $$FoodsTableCreateCompanionBuilder =
    FoodsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required double kcal,
      required double protein,
      required double carbs,
      required double fat,
      Value<double> fiber,
      Value<double> alcohol,
      Value<double?> salt,
      required String name,
      Value<String?> brand,
      Value<String?> barcode,
      Value<FoodUnit> unit,
      Value<FoodState> state,
      required ValueSource source,
      Value<double?> pack,
      Value<FoodGroup?> foodGroup,
      Value<int> rowid,
    });
typedef $$FoodsTableUpdateCompanionBuilder =
    FoodsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<double> kcal,
      Value<double> protein,
      Value<double> carbs,
      Value<double> fat,
      Value<double> fiber,
      Value<double> alcohol,
      Value<double?> salt,
      Value<String> name,
      Value<String?> brand,
      Value<String?> barcode,
      Value<FoodUnit> unit,
      Value<FoodState> state,
      Value<ValueSource> source,
      Value<double?> pack,
      Value<FoodGroup?> foodGroup,
      Value<int> rowid,
    });

final class $$FoodsTableReferences extends BaseReferences<_$BefittingDb, $FoodsTable, Food> {
  $$FoodsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RecipeItemsTable, List<RecipeItem>> _recipeItemsRefsTable(_$BefittingDb db) =>
      MultiTypedResultKey.fromTable(db.recipeItems, aliasName: 'foods__id__recipe_items__food');

  $$RecipeItemsTableProcessedTableManager get recipeItemsRefs {
    final manager = $$RecipeItemsTableTableManager(
      $_db,
      $_db.recipeItems,
    ).filter((f) => f.food.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_recipeItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$FoodsTableFilterComposer extends Composer<_$BefittingDb, $FoodsTable> {
  $$FoodsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get kcal => $composableBuilder(column: $table.kcal, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get protein =>
      $composableBuilder(column: $table.protein, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get carbs =>
      $composableBuilder(column: $table.carbs, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get fat => $composableBuilder(column: $table.fat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get fiber =>
      $composableBuilder(column: $table.fiber, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get alcohol =>
      $composableBuilder(column: $table.alcohol, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get salt => $composableBuilder(column: $table.salt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodUnit, FoodUnit, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<FoodState, FoodState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<ValueSource, ValueSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get pack => $composableBuilder(column: $table.pack, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodGroup?, FoodGroup, String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => ColumnWithTypeConverterFilters(column));

  Expression<bool> recipeItemsRefs(Expression<bool> Function($$RecipeItemsTableFilterComposer f) f) {
    final $$RecipeItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recipeItems,
      getReferencedColumn: (t) => t.food,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RecipeItemsTableFilterComposer(
            $db: $db,
            $table: $db.recipeItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FoodsTableOrderingComposer extends Composer<_$BefittingDb, $FoodsTable> {
  $$FoodsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get kcal =>
      $composableBuilder(column: $table.kcal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get protein =>
      $composableBuilder(column: $table.protein, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get carbs =>
      $composableBuilder(column: $table.carbs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get fat =>
      $composableBuilder(column: $table.fat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get fiber =>
      $composableBuilder(column: $table.fiber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get alcohol =>
      $composableBuilder(column: $table.alcohol, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get salt =>
      $composableBuilder(column: $table.salt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get pack =>
      $composableBuilder(column: $table.pack, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => ColumnOrderings(column));
}

class $$FoodsTableAnnotationComposer extends Composer<_$BefittingDb, $FoodsTable> {
  $$FoodsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<double> get kcal => $composableBuilder(column: $table.kcal, builder: (column) => column);

  GeneratedColumn<double> get protein => $composableBuilder(column: $table.protein, builder: (column) => column);

  GeneratedColumn<double> get carbs => $composableBuilder(column: $table.carbs, builder: (column) => column);

  GeneratedColumn<double> get fat => $composableBuilder(column: $table.fat, builder: (column) => column);

  GeneratedColumn<double> get fiber => $composableBuilder(column: $table.fiber, builder: (column) => column);

  GeneratedColumn<double> get alcohol => $composableBuilder(column: $table.alcohol, builder: (column) => column);

  GeneratedColumn<double> get salt => $composableBuilder(column: $table.salt, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand => $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get barcode => $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodUnit, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ValueSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<double> get pack => $composableBuilder(column: $table.pack, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodGroup?, String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => column);

  Expression<T> recipeItemsRefs<T extends Object>(Expression<T> Function($$RecipeItemsTableAnnotationComposer a) f) {
    final $$RecipeItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recipeItems,
      getReferencedColumn: (t) => t.food,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RecipeItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.recipeItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FoodsTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $FoodsTable,
          Food,
          $$FoodsTableFilterComposer,
          $$FoodsTableOrderingComposer,
          $$FoodsTableAnnotationComposer,
          $$FoodsTableCreateCompanionBuilder,
          $$FoodsTableUpdateCompanionBuilder,
          (Food, $$FoodsTableReferences),
          Food,
          PrefetchHooks Function({bool recipeItemsRefs})
        > {
  $$FoodsTableTableManager(_$BefittingDb db, $FoodsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FoodsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FoodsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FoodsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<double> kcal = const Value.absent(),
                Value<double> protein = const Value.absent(),
                Value<double> carbs = const Value.absent(),
                Value<double> fat = const Value.absent(),
                Value<double> fiber = const Value.absent(),
                Value<double> alcohol = const Value.absent(),
                Value<double?> salt = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> brand = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<FoodUnit> unit = const Value.absent(),
                Value<FoodState> state = const Value.absent(),
                Value<ValueSource> source = const Value.absent(),
                Value<double?> pack = const Value.absent(),
                Value<FoodGroup?> foodGroup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FoodsCompanion(
                id: id,
                deletedAt: deletedAt,
                kcal: kcal,
                protein: protein,
                carbs: carbs,
                fat: fat,
                fiber: fiber,
                alcohol: alcohol,
                salt: salt,
                name: name,
                brand: brand,
                barcode: barcode,
                unit: unit,
                state: state,
                source: source,
                pack: pack,
                foodGroup: foodGroup,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required double kcal,
                required double protein,
                required double carbs,
                required double fat,
                Value<double> fiber = const Value.absent(),
                Value<double> alcohol = const Value.absent(),
                Value<double?> salt = const Value.absent(),
                required String name,
                Value<String?> brand = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<FoodUnit> unit = const Value.absent(),
                Value<FoodState> state = const Value.absent(),
                required ValueSource source,
                Value<double?> pack = const Value.absent(),
                Value<FoodGroup?> foodGroup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FoodsCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                kcal: kcal,
                protein: protein,
                carbs: carbs,
                fat: fat,
                fiber: fiber,
                alcohol: alcohol,
                salt: salt,
                name: name,
                brand: brand,
                barcode: barcode,
                unit: unit,
                state: state,
                source: source,
                pack: pack,
                foodGroup: foodGroup,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$FoodsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({recipeItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (recipeItemsRefs) db.recipeItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (recipeItemsRefs)
                    await $_getPrefetchedData<Food, $FoodsTable, RecipeItem>(
                      currentTable: table,
                      referencedTable: $$FoodsTableReferences._recipeItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $$FoodsTableReferences(db, table, p0).recipeItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.food == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$FoodsTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $FoodsTable,
      Food,
      $$FoodsTableFilterComposer,
      $$FoodsTableOrderingComposer,
      $$FoodsTableAnnotationComposer,
      $$FoodsTableCreateCompanionBuilder,
      $$FoodsTableUpdateCompanionBuilder,
      (Food, $$FoodsTableReferences),
      Food,
      PrefetchHooks Function({bool recipeItemsRefs})
    >;
typedef $$RecipesTableCreateCompanionBuilder =
    RecipesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required String name,
      required double cookedGrams,
      Value<int> rowid,
    });
typedef $$RecipesTableUpdateCompanionBuilder =
    RecipesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<String> name,
      Value<double> cookedGrams,
      Value<int> rowid,
    });

final class $$RecipesTableReferences extends BaseReferences<_$BefittingDb, $RecipesTable, Recipe> {
  $$RecipesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RecipeItemsTable, List<RecipeItem>> _recipeItemsRefsTable(_$BefittingDb db) =>
      MultiTypedResultKey.fromTable(db.recipeItems, aliasName: 'recipes__id__recipe_items__recipe');

  $$RecipeItemsTableProcessedTableManager get recipeItemsRefs {
    final manager = $$RecipeItemsTableTableManager(
      $_db,
      $_db.recipeItems,
    ).filter((f) => f.recipe.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_recipeItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$RecipesTableFilterComposer extends Composer<_$BefittingDb, $RecipesTable> {
  $$RecipesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get cookedGrams =>
      $composableBuilder(column: $table.cookedGrams, builder: (column) => ColumnFilters(column));

  Expression<bool> recipeItemsRefs(Expression<bool> Function($$RecipeItemsTableFilterComposer f) f) {
    final $$RecipeItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recipeItems,
      getReferencedColumn: (t) => t.recipe,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RecipeItemsTableFilterComposer(
            $db: $db,
            $table: $db.recipeItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RecipesTableOrderingComposer extends Composer<_$BefittingDb, $RecipesTable> {
  $$RecipesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get cookedGrams =>
      $composableBuilder(column: $table.cookedGrams, builder: (column) => ColumnOrderings(column));
}

class $$RecipesTableAnnotationComposer extends Composer<_$BefittingDb, $RecipesTable> {
  $$RecipesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get cookedGrams =>
      $composableBuilder(column: $table.cookedGrams, builder: (column) => column);

  Expression<T> recipeItemsRefs<T extends Object>(Expression<T> Function($$RecipeItemsTableAnnotationComposer a) f) {
    final $$RecipeItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recipeItems,
      getReferencedColumn: (t) => t.recipe,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RecipeItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.recipeItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RecipesTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $RecipesTable,
          Recipe,
          $$RecipesTableFilterComposer,
          $$RecipesTableOrderingComposer,
          $$RecipesTableAnnotationComposer,
          $$RecipesTableCreateCompanionBuilder,
          $$RecipesTableUpdateCompanionBuilder,
          (Recipe, $$RecipesTableReferences),
          Recipe,
          PrefetchHooks Function({bool recipeItemsRefs})
        > {
  $$RecipesTableTableManager(_$BefittingDb db, $RecipesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RecipesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RecipesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$RecipesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> cookedGrams = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecipesCompanion(id: id, deletedAt: deletedAt, name: name, cookedGrams: cookedGrams, rowid: rowid),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required String name,
                required double cookedGrams,
                Value<int> rowid = const Value.absent(),
              }) => RecipesCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                name: name,
                cookedGrams: cookedGrams,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$RecipesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({recipeItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (recipeItemsRefs) db.recipeItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (recipeItemsRefs)
                    await $_getPrefetchedData<Recipe, $RecipesTable, RecipeItem>(
                      currentTable: table,
                      referencedTable: $$RecipesTableReferences._recipeItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $$RecipesTableReferences(db, table, p0).recipeItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.recipe == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$RecipesTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $RecipesTable,
      Recipe,
      $$RecipesTableFilterComposer,
      $$RecipesTableOrderingComposer,
      $$RecipesTableAnnotationComposer,
      $$RecipesTableCreateCompanionBuilder,
      $$RecipesTableUpdateCompanionBuilder,
      (Recipe, $$RecipesTableReferences),
      Recipe,
      PrefetchHooks Function({bool recipeItemsRefs})
    >;
typedef $$RecipeItemsTableCreateCompanionBuilder =
    RecipeItemsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required String recipe,
      required String food,
      required double grams,
      Value<int> rowid,
    });
typedef $$RecipeItemsTableUpdateCompanionBuilder =
    RecipeItemsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<String> recipe,
      Value<String> food,
      Value<double> grams,
      Value<int> rowid,
    });

final class $$RecipeItemsTableReferences extends BaseReferences<_$BefittingDb, $RecipeItemsTable, RecipeItem> {
  $$RecipeItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RecipesTable _recipeTable(_$BefittingDb db) => db.recipes.createAlias('recipe_items__recipe__recipes__id');

  $$RecipesTableProcessedTableManager get recipe {
    final $_column = $_itemColumn<String>('recipe')!;

    final manager = $$RecipesTableTableManager($_db, $_db.recipes).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_recipeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $FoodsTable _foodTable(_$BefittingDb db) => db.foods.createAlias('recipe_items__food__foods__id');

  $$FoodsTableProcessedTableManager get food {
    final $_column = $_itemColumn<String>('food')!;

    final manager = $$FoodsTableTableManager($_db, $_db.foods).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_foodTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$RecipeItemsTableFilterComposer extends Composer<_$BefittingDb, $RecipeItemsTable> {
  $$RecipeItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => ColumnFilters(column));

  $$RecipesTableFilterComposer get recipe {
    final $$RecipesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.recipe,
      referencedTable: $db.recipes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RecipesTableFilterComposer(
            $db: $db,
            $table: $db.recipes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FoodsTableFilterComposer get food {
    final $$FoodsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.food,
      referencedTable: $db.foods,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FoodsTableFilterComposer(
            $db: $db,
            $table: $db.foods,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecipeItemsTableOrderingComposer extends Composer<_$BefittingDb, $RecipeItemsTable> {
  $$RecipeItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => ColumnOrderings(column));

  $$RecipesTableOrderingComposer get recipe {
    final $$RecipesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.recipe,
      referencedTable: $db.recipes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RecipesTableOrderingComposer(
            $db: $db,
            $table: $db.recipes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FoodsTableOrderingComposer get food {
    final $$FoodsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.food,
      referencedTable: $db.foods,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FoodsTableOrderingComposer(
            $db: $db,
            $table: $db.foods,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecipeItemsTableAnnotationComposer extends Composer<_$BefittingDb, $RecipeItemsTable> {
  $$RecipeItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<double> get grams => $composableBuilder(column: $table.grams, builder: (column) => column);

  $$RecipesTableAnnotationComposer get recipe {
    final $$RecipesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.recipe,
      referencedTable: $db.recipes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RecipesTableAnnotationComposer(
            $db: $db,
            $table: $db.recipes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FoodsTableAnnotationComposer get food {
    final $$FoodsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.food,
      referencedTable: $db.foods,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FoodsTableAnnotationComposer(
            $db: $db,
            $table: $db.foods,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecipeItemsTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $RecipeItemsTable,
          RecipeItem,
          $$RecipeItemsTableFilterComposer,
          $$RecipeItemsTableOrderingComposer,
          $$RecipeItemsTableAnnotationComposer,
          $$RecipeItemsTableCreateCompanionBuilder,
          $$RecipeItemsTableUpdateCompanionBuilder,
          (RecipeItem, $$RecipeItemsTableReferences),
          RecipeItem,
          PrefetchHooks Function({bool recipe, bool food})
        > {
  $$RecipeItemsTableTableManager(_$BefittingDb db, $RecipeItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RecipeItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RecipeItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$RecipeItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> recipe = const Value.absent(),
                Value<String> food = const Value.absent(),
                Value<double> grams = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecipeItemsCompanion(
                id: id,
                deletedAt: deletedAt,
                recipe: recipe,
                food: food,
                grams: grams,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required String recipe,
                required String food,
                required double grams,
                Value<int> rowid = const Value.absent(),
              }) => RecipeItemsCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                recipe: recipe,
                food: food,
                grams: grams,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$RecipeItemsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({recipe = false, food = false}) {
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
                    if (recipe) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.recipe,
                                referencedTable: $$RecipeItemsTableReferences._recipeTable(db),
                                referencedColumn: $$RecipeItemsTableReferences._recipeTable(db).id,
                              )
                              as T;
                    }
                    if (food) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.food,
                                referencedTable: $$RecipeItemsTableReferences._foodTable(db),
                                referencedColumn: $$RecipeItemsTableReferences._foodTable(db).id,
                              )
                              as T;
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

typedef $$RecipeItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $RecipeItemsTable,
      RecipeItem,
      $$RecipeItemsTableFilterComposer,
      $$RecipeItemsTableOrderingComposer,
      $$RecipeItemsTableAnnotationComposer,
      $$RecipeItemsTableCreateCompanionBuilder,
      $$RecipeItemsTableUpdateCompanionBuilder,
      (RecipeItem, $$RecipeItemsTableReferences),
      RecipeItem,
      PrefetchHooks Function({bool recipe, bool food})
    >;
typedef $$MealsTableCreateCompanionBuilder =
    MealsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required int at,
      required int utcOffsetMin,
      required String day,
      required DayPart part,
      Value<String?> originalText,
      required MealStatus status,
      Value<String?> question,
      Value<bool> timeKnown,
      Value<bool> dayChosen,
      Value<LlmFailure?> failure,
      Value<int> rowid,
    });
typedef $$MealsTableUpdateCompanionBuilder =
    MealsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<int> at,
      Value<int> utcOffsetMin,
      Value<String> day,
      Value<DayPart> part,
      Value<String?> originalText,
      Value<MealStatus> status,
      Value<String?> question,
      Value<bool> timeKnown,
      Value<bool> dayChosen,
      Value<LlmFailure?> failure,
      Value<int> rowid,
    });

final class $$MealsTableReferences extends BaseReferences<_$BefittingDb, $MealsTable, Meal> {
  $$MealsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MealItemsTable, List<MealItem>> _mealItemsRefsTable(_$BefittingDb db) =>
      MultiTypedResultKey.fromTable(db.mealItems, aliasName: 'meals__id__meal_items__meal');

  $$MealItemsTableProcessedTableManager get mealItemsRefs {
    final manager = $$MealItemsTableTableManager(
      $_db,
      $_db.mealItems,
    ).filter((f) => f.meal.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_mealItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PhotosTable, List<Photo>> _photosRefsTable(_$BefittingDb db) =>
      MultiTypedResultKey.fromTable(db.photos, aliasName: 'meals__id__photos__meal');

  $$PhotosTableProcessedTableManager get photosRefs {
    final manager = $$PhotosTableTableManager(
      $_db,
      $_db.photos,
    ).filter((f) => f.meal.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_photosRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$MealsTableFilterComposer extends Composer<_$BefittingDb, $MealsTable> {
  $$MealsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get utcOffsetMin =>
      $composableBuilder(column: $table.utcOffsetMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DayPart, DayPart, String> get part =>
      $composableBuilder(column: $table.part, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get originalText =>
      $composableBuilder(column: $table.originalText, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<MealStatus, MealStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get timeKnown =>
      $composableBuilder(column: $table.timeKnown, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get dayChosen =>
      $composableBuilder(column: $table.dayChosen, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<LlmFailure?, LlmFailure, String> get failure =>
      $composableBuilder(column: $table.failure, builder: (column) => ColumnWithTypeConverterFilters(column));

  Expression<bool> mealItemsRefs(Expression<bool> Function($$MealItemsTableFilterComposer f) f) {
    final $$MealItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mealItems,
      getReferencedColumn: (t) => t.meal,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealItemsTableFilterComposer(
            $db: $db,
            $table: $db.mealItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> photosRefs(Expression<bool> Function($$PhotosTableFilterComposer f) f) {
    final $$PhotosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.photos,
      getReferencedColumn: (t) => t.meal,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PhotosTableFilterComposer(
            $db: $db,
            $table: $db.photos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MealsTableOrderingComposer extends Composer<_$BefittingDb, $MealsTable> {
  $$MealsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get utcOffsetMin =>
      $composableBuilder(column: $table.utcOffsetMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get part =>
      $composableBuilder(column: $table.part, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get originalText =>
      $composableBuilder(column: $table.originalText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get timeKnown =>
      $composableBuilder(column: $table.timeKnown, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get dayChosen =>
      $composableBuilder(column: $table.dayChosen, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get failure =>
      $composableBuilder(column: $table.failure, builder: (column) => ColumnOrderings(column));
}

class $$MealsTableAnnotationComposer extends Composer<_$BefittingDb, $MealsTable> {
  $$MealsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get utcOffsetMin => $composableBuilder(column: $table.utcOffsetMin, builder: (column) => column);

  GeneratedColumn<String> get day => $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DayPart, String> get part =>
      $composableBuilder(column: $table.part, builder: (column) => column);

  GeneratedColumn<String> get originalText =>
      $composableBuilder(column: $table.originalText, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MealStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get question => $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<bool> get timeKnown => $composableBuilder(column: $table.timeKnown, builder: (column) => column);

  GeneratedColumn<bool> get dayChosen => $composableBuilder(column: $table.dayChosen, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LlmFailure?, String> get failure =>
      $composableBuilder(column: $table.failure, builder: (column) => column);

  Expression<T> mealItemsRefs<T extends Object>(Expression<T> Function($$MealItemsTableAnnotationComposer a) f) {
    final $$MealItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mealItems,
      getReferencedColumn: (t) => t.meal,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mealItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> photosRefs<T extends Object>(Expression<T> Function($$PhotosTableAnnotationComposer a) f) {
    final $$PhotosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.photos,
      getReferencedColumn: (t) => t.meal,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PhotosTableAnnotationComposer(
            $db: $db,
            $table: $db.photos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MealsTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $MealsTable,
          Meal,
          $$MealsTableFilterComposer,
          $$MealsTableOrderingComposer,
          $$MealsTableAnnotationComposer,
          $$MealsTableCreateCompanionBuilder,
          $$MealsTableUpdateCompanionBuilder,
          (Meal, $$MealsTableReferences),
          Meal,
          PrefetchHooks Function({bool mealItemsRefs, bool photosRefs})
        > {
  $$MealsTableTableManager(_$BefittingDb db, $MealsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MealsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MealsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MealsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<int> utcOffsetMin = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<DayPart> part = const Value.absent(),
                Value<String?> originalText = const Value.absent(),
                Value<MealStatus> status = const Value.absent(),
                Value<String?> question = const Value.absent(),
                Value<bool> timeKnown = const Value.absent(),
                Value<bool> dayChosen = const Value.absent(),
                Value<LlmFailure?> failure = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MealsCompanion(
                id: id,
                deletedAt: deletedAt,
                at: at,
                utcOffsetMin: utcOffsetMin,
                day: day,
                part: part,
                originalText: originalText,
                status: status,
                question: question,
                timeKnown: timeKnown,
                dayChosen: dayChosen,
                failure: failure,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required int at,
                required int utcOffsetMin,
                required String day,
                required DayPart part,
                Value<String?> originalText = const Value.absent(),
                required MealStatus status,
                Value<String?> question = const Value.absent(),
                Value<bool> timeKnown = const Value.absent(),
                Value<bool> dayChosen = const Value.absent(),
                Value<LlmFailure?> failure = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MealsCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                at: at,
                utcOffsetMin: utcOffsetMin,
                day: day,
                part: part,
                originalText: originalText,
                status: status,
                question: question,
                timeKnown: timeKnown,
                dayChosen: dayChosen,
                failure: failure,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$MealsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({mealItemsRefs = false, photosRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (mealItemsRefs) db.mealItems, if (photosRefs) db.photos],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (mealItemsRefs)
                    await $_getPrefetchedData<Meal, $MealsTable, MealItem>(
                      currentTable: table,
                      referencedTable: $$MealsTableReferences._mealItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $$MealsTableReferences(db, table, p0).mealItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.meal == item.id),
                      typedResults: items,
                    ),
                  if (photosRefs)
                    await $_getPrefetchedData<Meal, $MealsTable, Photo>(
                      currentTable: table,
                      referencedTable: $$MealsTableReferences._photosRefsTable(db),
                      managerFromTypedResult: (p0) => $$MealsTableReferences(db, table, p0).photosRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.meal == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$MealsTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $MealsTable,
      Meal,
      $$MealsTableFilterComposer,
      $$MealsTableOrderingComposer,
      $$MealsTableAnnotationComposer,
      $$MealsTableCreateCompanionBuilder,
      $$MealsTableUpdateCompanionBuilder,
      (Meal, $$MealsTableReferences),
      Meal,
      PrefetchHooks Function({bool mealItemsRefs, bool photosRefs})
    >;
typedef $$MealItemsTableCreateCompanionBuilder =
    MealItemsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required double kcal,
      required double protein,
      required double carbs,
      required double fat,
      Value<double> fiber,
      Value<double> alcohol,
      Value<double?> salt,
      required String meal,
      required String name,
      required double grams,
      Value<FoodUnit> unit,
      Value<double?> gramsMin,
      Value<double?> gramsMax,
      Value<FoodState> state,
      required ValueSource source,
      Value<double?> confidence,
      Value<bool> edited,
      Value<String?> food,
      Value<FoodGroup?> foodGroup,
      Value<int> rowid,
    });
typedef $$MealItemsTableUpdateCompanionBuilder =
    MealItemsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<double> kcal,
      Value<double> protein,
      Value<double> carbs,
      Value<double> fat,
      Value<double> fiber,
      Value<double> alcohol,
      Value<double?> salt,
      Value<String> meal,
      Value<String> name,
      Value<double> grams,
      Value<FoodUnit> unit,
      Value<double?> gramsMin,
      Value<double?> gramsMax,
      Value<FoodState> state,
      Value<ValueSource> source,
      Value<double?> confidence,
      Value<bool> edited,
      Value<String?> food,
      Value<FoodGroup?> foodGroup,
      Value<int> rowid,
    });

final class $$MealItemsTableReferences extends BaseReferences<_$BefittingDb, $MealItemsTable, MealItem> {
  $$MealItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MealsTable _mealTable(_$BefittingDb db) => db.meals.createAlias('meal_items__meal__meals__id');

  $$MealsTableProcessedTableManager get meal {
    final $_column = $_itemColumn<String>('meal')!;

    final manager = $$MealsTableTableManager($_db, $_db.meals).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mealTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$MealItemsTableFilterComposer extends Composer<_$BefittingDb, $MealItemsTable> {
  $$MealItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get kcal => $composableBuilder(column: $table.kcal, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get protein =>
      $composableBuilder(column: $table.protein, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get carbs =>
      $composableBuilder(column: $table.carbs, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get fat => $composableBuilder(column: $table.fat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get fiber =>
      $composableBuilder(column: $table.fiber, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get alcohol =>
      $composableBuilder(column: $table.alcohol, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get salt => $composableBuilder(column: $table.salt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodUnit, FoodUnit, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get gramsMin =>
      $composableBuilder(column: $table.gramsMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get gramsMax =>
      $composableBuilder(column: $table.gramsMax, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodState, FoodState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<ValueSource, ValueSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get edited =>
      $composableBuilder(column: $table.edited, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get food => $composableBuilder(column: $table.food, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodGroup?, FoodGroup, String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$MealsTableFilterComposer get meal {
    final $$MealsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.meal,
      referencedTable: $db.meals,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealsTableFilterComposer(
            $db: $db,
            $table: $db.meals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MealItemsTableOrderingComposer extends Composer<_$BefittingDb, $MealItemsTable> {
  $$MealItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get kcal =>
      $composableBuilder(column: $table.kcal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get protein =>
      $composableBuilder(column: $table.protein, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get carbs =>
      $composableBuilder(column: $table.carbs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get fat =>
      $composableBuilder(column: $table.fat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get fiber =>
      $composableBuilder(column: $table.fiber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get alcohol =>
      $composableBuilder(column: $table.alcohol, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get salt =>
      $composableBuilder(column: $table.salt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get gramsMin =>
      $composableBuilder(column: $table.gramsMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get gramsMax =>
      $composableBuilder(column: $table.gramsMax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get edited =>
      $composableBuilder(column: $table.edited, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get food =>
      $composableBuilder(column: $table.food, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => ColumnOrderings(column));

  $$MealsTableOrderingComposer get meal {
    final $$MealsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.meal,
      referencedTable: $db.meals,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealsTableOrderingComposer(
            $db: $db,
            $table: $db.meals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MealItemsTableAnnotationComposer extends Composer<_$BefittingDb, $MealItemsTable> {
  $$MealItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<double> get kcal => $composableBuilder(column: $table.kcal, builder: (column) => column);

  GeneratedColumn<double> get protein => $composableBuilder(column: $table.protein, builder: (column) => column);

  GeneratedColumn<double> get carbs => $composableBuilder(column: $table.carbs, builder: (column) => column);

  GeneratedColumn<double> get fat => $composableBuilder(column: $table.fat, builder: (column) => column);

  GeneratedColumn<double> get fiber => $composableBuilder(column: $table.fiber, builder: (column) => column);

  GeneratedColumn<double> get alcohol => $composableBuilder(column: $table.alcohol, builder: (column) => column);

  GeneratedColumn<double> get salt => $composableBuilder(column: $table.salt, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get grams => $composableBuilder(column: $table.grams, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodUnit, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<double> get gramsMin => $composableBuilder(column: $table.gramsMin, builder: (column) => column);

  GeneratedColumn<double> get gramsMax => $composableBuilder(column: $table.gramsMax, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ValueSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(column: $table.confidence, builder: (column) => column);

  GeneratedColumn<bool> get edited => $composableBuilder(column: $table.edited, builder: (column) => column);

  GeneratedColumn<String> get food => $composableBuilder(column: $table.food, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodGroup?, String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => column);

  $$MealsTableAnnotationComposer get meal {
    final $$MealsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.meal,
      referencedTable: $db.meals,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealsTableAnnotationComposer(
            $db: $db,
            $table: $db.meals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MealItemsTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $MealItemsTable,
          MealItem,
          $$MealItemsTableFilterComposer,
          $$MealItemsTableOrderingComposer,
          $$MealItemsTableAnnotationComposer,
          $$MealItemsTableCreateCompanionBuilder,
          $$MealItemsTableUpdateCompanionBuilder,
          (MealItem, $$MealItemsTableReferences),
          MealItem,
          PrefetchHooks Function({bool meal})
        > {
  $$MealItemsTableTableManager(_$BefittingDb db, $MealItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MealItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MealItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MealItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<double> kcal = const Value.absent(),
                Value<double> protein = const Value.absent(),
                Value<double> carbs = const Value.absent(),
                Value<double> fat = const Value.absent(),
                Value<double> fiber = const Value.absent(),
                Value<double> alcohol = const Value.absent(),
                Value<double?> salt = const Value.absent(),
                Value<String> meal = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> grams = const Value.absent(),
                Value<FoodUnit> unit = const Value.absent(),
                Value<double?> gramsMin = const Value.absent(),
                Value<double?> gramsMax = const Value.absent(),
                Value<FoodState> state = const Value.absent(),
                Value<ValueSource> source = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<bool> edited = const Value.absent(),
                Value<String?> food = const Value.absent(),
                Value<FoodGroup?> foodGroup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MealItemsCompanion(
                id: id,
                deletedAt: deletedAt,
                kcal: kcal,
                protein: protein,
                carbs: carbs,
                fat: fat,
                fiber: fiber,
                alcohol: alcohol,
                salt: salt,
                meal: meal,
                name: name,
                grams: grams,
                unit: unit,
                gramsMin: gramsMin,
                gramsMax: gramsMax,
                state: state,
                source: source,
                confidence: confidence,
                edited: edited,
                food: food,
                foodGroup: foodGroup,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required double kcal,
                required double protein,
                required double carbs,
                required double fat,
                Value<double> fiber = const Value.absent(),
                Value<double> alcohol = const Value.absent(),
                Value<double?> salt = const Value.absent(),
                required String meal,
                required String name,
                required double grams,
                Value<FoodUnit> unit = const Value.absent(),
                Value<double?> gramsMin = const Value.absent(),
                Value<double?> gramsMax = const Value.absent(),
                Value<FoodState> state = const Value.absent(),
                required ValueSource source,
                Value<double?> confidence = const Value.absent(),
                Value<bool> edited = const Value.absent(),
                Value<String?> food = const Value.absent(),
                Value<FoodGroup?> foodGroup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MealItemsCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                kcal: kcal,
                protein: protein,
                carbs: carbs,
                fat: fat,
                fiber: fiber,
                alcohol: alcohol,
                salt: salt,
                meal: meal,
                name: name,
                grams: grams,
                unit: unit,
                gramsMin: gramsMin,
                gramsMax: gramsMax,
                state: state,
                source: source,
                confidence: confidence,
                edited: edited,
                food: food,
                foodGroup: foodGroup,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$MealItemsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({meal = false}) {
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
                    if (meal) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.meal,
                                referencedTable: $$MealItemsTableReferences._mealTable(db),
                                referencedColumn: $$MealItemsTableReferences._mealTable(db).id,
                              )
                              as T;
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

typedef $$MealItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $MealItemsTable,
      MealItem,
      $$MealItemsTableFilterComposer,
      $$MealItemsTableOrderingComposer,
      $$MealItemsTableAnnotationComposer,
      $$MealItemsTableCreateCompanionBuilder,
      $$MealItemsTableUpdateCompanionBuilder,
      (MealItem, $$MealItemsTableReferences),
      MealItem,
      PrefetchHooks Function({bool meal})
    >;
typedef $$FavoritesTableCreateCompanionBuilder =
    FavoritesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required String name,
      Value<int> position,
      Value<int> rowid,
    });
typedef $$FavoritesTableUpdateCompanionBuilder =
    FavoritesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<String> name,
      Value<int> position,
      Value<int> rowid,
    });

final class $$FavoritesTableReferences extends BaseReferences<_$BefittingDb, $FavoritesTable, Favorite> {
  $$FavoritesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FavoriteItemsTable, List<FavoriteItem>> _favoriteItemsRefsTable(_$BefittingDb db) =>
      MultiTypedResultKey.fromTable(db.favoriteItems, aliasName: 'favorites__id__favorite_items__favorite');

  $$FavoriteItemsTableProcessedTableManager get favoriteItemsRefs {
    final manager = $$FavoriteItemsTableTableManager(
      $_db,
      $_db.favoriteItems,
    ).filter((f) => f.favorite.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_favoriteItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$FavoritesTableFilterComposer extends Composer<_$BefittingDb, $FavoritesTable> {
  $$FavoritesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  Expression<bool> favoriteItemsRefs(Expression<bool> Function($$FavoriteItemsTableFilterComposer f) f) {
    final $$FavoriteItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.favoriteItems,
      getReferencedColumn: (t) => t.favorite,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FavoriteItemsTableFilterComposer(
            $db: $db,
            $table: $db.favoriteItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FavoritesTableOrderingComposer extends Composer<_$BefittingDb, $FavoritesTable> {
  $$FavoritesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));
}

class $$FavoritesTableAnnotationComposer extends Composer<_$BefittingDb, $FavoritesTable> {
  $$FavoritesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get position => $composableBuilder(column: $table.position, builder: (column) => column);

  Expression<T> favoriteItemsRefs<T extends Object>(
    Expression<T> Function($$FavoriteItemsTableAnnotationComposer a) f,
  ) {
    final $$FavoriteItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.favoriteItems,
      getReferencedColumn: (t) => t.favorite,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FavoriteItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.favoriteItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FavoritesTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $FavoritesTable,
          Favorite,
          $$FavoritesTableFilterComposer,
          $$FavoritesTableOrderingComposer,
          $$FavoritesTableAnnotationComposer,
          $$FavoritesTableCreateCompanionBuilder,
          $$FavoritesTableUpdateCompanionBuilder,
          (Favorite, $$FavoritesTableReferences),
          Favorite,
          PrefetchHooks Function({bool favoriteItemsRefs})
        > {
  $$FavoritesTableTableManager(_$BefittingDb db, $FavoritesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FavoritesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FavoritesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FavoritesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoritesCompanion(id: id, deletedAt: deletedAt, name: name, position: position, rowid: rowid),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required String name,
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) =>
                  FavoritesCompanion.insert(id: id, deletedAt: deletedAt, name: name, position: position, rowid: rowid),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$FavoritesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({favoriteItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (favoriteItemsRefs) db.favoriteItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (favoriteItemsRefs)
                    await $_getPrefetchedData<Favorite, $FavoritesTable, FavoriteItem>(
                      currentTable: table,
                      referencedTable: $$FavoritesTableReferences._favoriteItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $$FavoritesTableReferences(db, table, p0).favoriteItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.favorite == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$FavoritesTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $FavoritesTable,
      Favorite,
      $$FavoritesTableFilterComposer,
      $$FavoritesTableOrderingComposer,
      $$FavoritesTableAnnotationComposer,
      $$FavoritesTableCreateCompanionBuilder,
      $$FavoritesTableUpdateCompanionBuilder,
      (Favorite, $$FavoritesTableReferences),
      Favorite,
      PrefetchHooks Function({bool favoriteItemsRefs})
    >;
typedef $$FavoriteItemsTableCreateCompanionBuilder =
    FavoriteItemsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required double kcal,
      required double protein,
      required double carbs,
      required double fat,
      Value<double> fiber,
      Value<double> alcohol,
      Value<double?> salt,
      required String favorite,
      required String name,
      required double grams,
      Value<FoodUnit> unit,
      Value<double?> gramsMin,
      Value<double?> gramsMax,
      Value<FoodState> state,
      required ValueSource source,
      Value<double?> confidence,
      Value<String?> food,
      Value<FoodGroup?> foodGroup,
      Value<int> rowid,
    });
typedef $$FavoriteItemsTableUpdateCompanionBuilder =
    FavoriteItemsCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<double> kcal,
      Value<double> protein,
      Value<double> carbs,
      Value<double> fat,
      Value<double> fiber,
      Value<double> alcohol,
      Value<double?> salt,
      Value<String> favorite,
      Value<String> name,
      Value<double> grams,
      Value<FoodUnit> unit,
      Value<double?> gramsMin,
      Value<double?> gramsMax,
      Value<FoodState> state,
      Value<ValueSource> source,
      Value<double?> confidence,
      Value<String?> food,
      Value<FoodGroup?> foodGroup,
      Value<int> rowid,
    });

final class $$FavoriteItemsTableReferences extends BaseReferences<_$BefittingDb, $FavoriteItemsTable, FavoriteItem> {
  $$FavoriteItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FavoritesTable _favoriteTable(_$BefittingDb db) =>
      db.favorites.createAlias('favorite_items__favorite__favorites__id');

  $$FavoritesTableProcessedTableManager get favorite {
    final $_column = $_itemColumn<String>('favorite')!;

    final manager = $$FavoritesTableTableManager($_db, $_db.favorites).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_favoriteTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FavoriteItemsTableFilterComposer extends Composer<_$BefittingDb, $FavoriteItemsTable> {
  $$FavoriteItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get kcal => $composableBuilder(column: $table.kcal, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get protein =>
      $composableBuilder(column: $table.protein, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get carbs =>
      $composableBuilder(column: $table.carbs, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get fat => $composableBuilder(column: $table.fat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get fiber =>
      $composableBuilder(column: $table.fiber, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get alcohol =>
      $composableBuilder(column: $table.alcohol, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get salt => $composableBuilder(column: $table.salt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodUnit, FoodUnit, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get gramsMin =>
      $composableBuilder(column: $table.gramsMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get gramsMax =>
      $composableBuilder(column: $table.gramsMax, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodState, FoodState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<ValueSource, ValueSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get food => $composableBuilder(column: $table.food, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<FoodGroup?, FoodGroup, String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$FavoritesTableFilterComposer get favorite {
    final $$FavoritesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.favorite,
      referencedTable: $db.favorites,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FavoritesTableFilterComposer(
            $db: $db,
            $table: $db.favorites,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavoriteItemsTableOrderingComposer extends Composer<_$BefittingDb, $FavoriteItemsTable> {
  $$FavoriteItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get kcal =>
      $composableBuilder(column: $table.kcal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get protein =>
      $composableBuilder(column: $table.protein, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get carbs =>
      $composableBuilder(column: $table.carbs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get fat =>
      $composableBuilder(column: $table.fat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get fiber =>
      $composableBuilder(column: $table.fiber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get alcohol =>
      $composableBuilder(column: $table.alcohol, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get salt =>
      $composableBuilder(column: $table.salt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get gramsMin =>
      $composableBuilder(column: $table.gramsMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get gramsMax =>
      $composableBuilder(column: $table.gramsMax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get food =>
      $composableBuilder(column: $table.food, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => ColumnOrderings(column));

  $$FavoritesTableOrderingComposer get favorite {
    final $$FavoritesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.favorite,
      referencedTable: $db.favorites,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FavoritesTableOrderingComposer(
            $db: $db,
            $table: $db.favorites,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavoriteItemsTableAnnotationComposer extends Composer<_$BefittingDb, $FavoriteItemsTable> {
  $$FavoriteItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<double> get kcal => $composableBuilder(column: $table.kcal, builder: (column) => column);

  GeneratedColumn<double> get protein => $composableBuilder(column: $table.protein, builder: (column) => column);

  GeneratedColumn<double> get carbs => $composableBuilder(column: $table.carbs, builder: (column) => column);

  GeneratedColumn<double> get fat => $composableBuilder(column: $table.fat, builder: (column) => column);

  GeneratedColumn<double> get fiber => $composableBuilder(column: $table.fiber, builder: (column) => column);

  GeneratedColumn<double> get alcohol => $composableBuilder(column: $table.alcohol, builder: (column) => column);

  GeneratedColumn<double> get salt => $composableBuilder(column: $table.salt, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get grams => $composableBuilder(column: $table.grams, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodUnit, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<double> get gramsMin => $composableBuilder(column: $table.gramsMin, builder: (column) => column);

  GeneratedColumn<double> get gramsMax => $composableBuilder(column: $table.gramsMax, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ValueSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(column: $table.confidence, builder: (column) => column);

  GeneratedColumn<String> get food => $composableBuilder(column: $table.food, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FoodGroup?, String> get foodGroup =>
      $composableBuilder(column: $table.foodGroup, builder: (column) => column);

  $$FavoritesTableAnnotationComposer get favorite {
    final $$FavoritesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.favorite,
      referencedTable: $db.favorites,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FavoritesTableAnnotationComposer(
            $db: $db,
            $table: $db.favorites,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavoriteItemsTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $FavoriteItemsTable,
          FavoriteItem,
          $$FavoriteItemsTableFilterComposer,
          $$FavoriteItemsTableOrderingComposer,
          $$FavoriteItemsTableAnnotationComposer,
          $$FavoriteItemsTableCreateCompanionBuilder,
          $$FavoriteItemsTableUpdateCompanionBuilder,
          (FavoriteItem, $$FavoriteItemsTableReferences),
          FavoriteItem,
          PrefetchHooks Function({bool favorite})
        > {
  $$FavoriteItemsTableTableManager(_$BefittingDb db, $FavoriteItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FavoriteItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FavoriteItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FavoriteItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<double> kcal = const Value.absent(),
                Value<double> protein = const Value.absent(),
                Value<double> carbs = const Value.absent(),
                Value<double> fat = const Value.absent(),
                Value<double> fiber = const Value.absent(),
                Value<double> alcohol = const Value.absent(),
                Value<double?> salt = const Value.absent(),
                Value<String> favorite = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> grams = const Value.absent(),
                Value<FoodUnit> unit = const Value.absent(),
                Value<double?> gramsMin = const Value.absent(),
                Value<double?> gramsMax = const Value.absent(),
                Value<FoodState> state = const Value.absent(),
                Value<ValueSource> source = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<String?> food = const Value.absent(),
                Value<FoodGroup?> foodGroup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoriteItemsCompanion(
                id: id,
                deletedAt: deletedAt,
                kcal: kcal,
                protein: protein,
                carbs: carbs,
                fat: fat,
                fiber: fiber,
                alcohol: alcohol,
                salt: salt,
                favorite: favorite,
                name: name,
                grams: grams,
                unit: unit,
                gramsMin: gramsMin,
                gramsMax: gramsMax,
                state: state,
                source: source,
                confidence: confidence,
                food: food,
                foodGroup: foodGroup,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required double kcal,
                required double protein,
                required double carbs,
                required double fat,
                Value<double> fiber = const Value.absent(),
                Value<double> alcohol = const Value.absent(),
                Value<double?> salt = const Value.absent(),
                required String favorite,
                required String name,
                required double grams,
                Value<FoodUnit> unit = const Value.absent(),
                Value<double?> gramsMin = const Value.absent(),
                Value<double?> gramsMax = const Value.absent(),
                Value<FoodState> state = const Value.absent(),
                required ValueSource source,
                Value<double?> confidence = const Value.absent(),
                Value<String?> food = const Value.absent(),
                Value<FoodGroup?> foodGroup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoriteItemsCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                kcal: kcal,
                protein: protein,
                carbs: carbs,
                fat: fat,
                fiber: fiber,
                alcohol: alcohol,
                salt: salt,
                favorite: favorite,
                name: name,
                grams: grams,
                unit: unit,
                gramsMin: gramsMin,
                gramsMax: gramsMax,
                state: state,
                source: source,
                confidence: confidence,
                food: food,
                foodGroup: foodGroup,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$FavoriteItemsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({favorite = false}) {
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
                    if (favorite) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.favorite,
                                referencedTable: $$FavoriteItemsTableReferences._favoriteTable(db),
                                referencedColumn: $$FavoriteItemsTableReferences._favoriteTable(db).id,
                              )
                              as T;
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

typedef $$FavoriteItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $FavoriteItemsTable,
      FavoriteItem,
      $$FavoriteItemsTableFilterComposer,
      $$FavoriteItemsTableOrderingComposer,
      $$FavoriteItemsTableAnnotationComposer,
      $$FavoriteItemsTableCreateCompanionBuilder,
      $$FavoriteItemsTableUpdateCompanionBuilder,
      (FavoriteItem, $$FavoriteItemsTableReferences),
      FavoriteItem,
      PrefetchHooks Function({bool favorite})
    >;
typedef $$PhotosTableCreateCompanionBuilder =
    PhotosCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required String meal,
      required String path,
      required PhotoKind kind,
      Value<int> rowid,
    });
typedef $$PhotosTableUpdateCompanionBuilder =
    PhotosCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<String> meal,
      Value<String> path,
      Value<PhotoKind> kind,
      Value<int> rowid,
    });

final class $$PhotosTableReferences extends BaseReferences<_$BefittingDb, $PhotosTable, Photo> {
  $$PhotosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MealsTable _mealTable(_$BefittingDb db) => db.meals.createAlias('photos__meal__meals__id');

  $$MealsTableProcessedTableManager get meal {
    final $_column = $_itemColumn<String>('meal')!;

    final manager = $$MealsTableTableManager($_db, $_db.meals).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mealTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PhotosTableFilterComposer extends Composer<_$BefittingDb, $PhotosTable> {
  $$PhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path => $composableBuilder(column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<PhotoKind, PhotoKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$MealsTableFilterComposer get meal {
    final $$MealsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.meal,
      referencedTable: $db.meals,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealsTableFilterComposer(
            $db: $db,
            $table: $db.meals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhotosTableOrderingComposer extends Composer<_$BefittingDb, $PhotosTable> {
  $$PhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  $$MealsTableOrderingComposer get meal {
    final $$MealsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.meal,
      referencedTable: $db.meals,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealsTableOrderingComposer(
            $db: $db,
            $table: $db.meals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhotosTableAnnotationComposer extends Composer<_$BefittingDb, $PhotosTable> {
  $$PhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PhotoKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  $$MealsTableAnnotationComposer get meal {
    final $$MealsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.meal,
      referencedTable: $db.meals,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MealsTableAnnotationComposer(
            $db: $db,
            $table: $db.meals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhotosTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $PhotosTable,
          Photo,
          $$PhotosTableFilterComposer,
          $$PhotosTableOrderingComposer,
          $$PhotosTableAnnotationComposer,
          $$PhotosTableCreateCompanionBuilder,
          $$PhotosTableUpdateCompanionBuilder,
          (Photo, $$PhotosTableReferences),
          Photo,
          PrefetchHooks Function({bool meal})
        > {
  $$PhotosTableTableManager(_$BefittingDb db, $PhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> meal = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<PhotoKind> kind = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion(id: id, deletedAt: deletedAt, meal: meal, path: path, kind: kind, rowid: rowid),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required String meal,
                required String path,
                required PhotoKind kind,
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                meal: meal,
                path: path,
                kind: kind,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$PhotosTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({meal = false}) {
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
                    if (meal) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.meal,
                                referencedTable: $$PhotosTableReferences._mealTable(db),
                                referencedColumn: $$PhotosTableReferences._mealTable(db).id,
                              )
                              as T;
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

typedef $$PhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $PhotosTable,
      Photo,
      $$PhotosTableFilterComposer,
      $$PhotosTableOrderingComposer,
      $$PhotosTableAnnotationComposer,
      $$PhotosTableCreateCompanionBuilder,
      $$PhotosTableUpdateCompanionBuilder,
      (Photo, $$PhotosTableReferences),
      Photo,
      PrefetchHooks Function({bool meal})
    >;
typedef $$BodyMeasuresTableCreateCompanionBuilder =
    BodyMeasuresCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required int at,
      required int utcOffsetMin,
      required String day,
      required MeasureKind kind,
      required double value,
      required RecordSource source,
      Value<int> rowid,
    });
typedef $$BodyMeasuresTableUpdateCompanionBuilder =
    BodyMeasuresCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<int> at,
      Value<int> utcOffsetMin,
      Value<String> day,
      Value<MeasureKind> kind,
      Value<double> value,
      Value<RecordSource> source,
      Value<int> rowid,
    });

class $$BodyMeasuresTableFilterComposer extends Composer<_$BefittingDb, $BodyMeasuresTable> {
  $$BodyMeasuresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get utcOffsetMin =>
      $composableBuilder(column: $table.utcOffsetMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<MeasureKind, MeasureKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RecordSource, RecordSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$BodyMeasuresTableOrderingComposer extends Composer<_$BefittingDb, $BodyMeasuresTable> {
  $$BodyMeasuresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get utcOffsetMin =>
      $composableBuilder(column: $table.utcOffsetMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));
}

class $$BodyMeasuresTableAnnotationComposer extends Composer<_$BefittingDb, $BodyMeasuresTable> {
  $$BodyMeasuresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get utcOffsetMin => $composableBuilder(column: $table.utcOffsetMin, builder: (column) => column);

  GeneratedColumn<String> get day => $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MeasureKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get value => $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RecordSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$BodyMeasuresTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $BodyMeasuresTable,
          BodyMeasure,
          $$BodyMeasuresTableFilterComposer,
          $$BodyMeasuresTableOrderingComposer,
          $$BodyMeasuresTableAnnotationComposer,
          $$BodyMeasuresTableCreateCompanionBuilder,
          $$BodyMeasuresTableUpdateCompanionBuilder,
          (BodyMeasure, BaseReferences<_$BefittingDb, $BodyMeasuresTable, BodyMeasure>),
          BodyMeasure,
          PrefetchHooks Function()
        > {
  $$BodyMeasuresTableTableManager(_$BefittingDb db, $BodyMeasuresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BodyMeasuresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BodyMeasuresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BodyMeasuresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<int> utcOffsetMin = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<MeasureKind> kind = const Value.absent(),
                Value<double> value = const Value.absent(),
                Value<RecordSource> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BodyMeasuresCompanion(
                id: id,
                deletedAt: deletedAt,
                at: at,
                utcOffsetMin: utcOffsetMin,
                day: day,
                kind: kind,
                value: value,
                source: source,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required int at,
                required int utcOffsetMin,
                required String day,
                required MeasureKind kind,
                required double value,
                required RecordSource source,
                Value<int> rowid = const Value.absent(),
              }) => BodyMeasuresCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                at: at,
                utcOffsetMin: utcOffsetMin,
                day: day,
                kind: kind,
                value: value,
                source: source,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BodyMeasuresTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $BodyMeasuresTable,
      BodyMeasure,
      $$BodyMeasuresTableFilterComposer,
      $$BodyMeasuresTableOrderingComposer,
      $$BodyMeasuresTableAnnotationComposer,
      $$BodyMeasuresTableCreateCompanionBuilder,
      $$BodyMeasuresTableUpdateCompanionBuilder,
      (BodyMeasure, BaseReferences<_$BefittingDb, $BodyMeasuresTable, BodyMeasure>),
      BodyMeasure,
      PrefetchHooks Function()
    >;
typedef $$DaysTableCreateCompanionBuilder =
    DaysCompanion Function({
      required String day,
      Value<bool?> closed,
      Value<Feeling?> sleep,
      Value<Feeling?> mood,
      Value<String?> note,
      Value<int> rowid,
    });
typedef $$DaysTableUpdateCompanionBuilder =
    DaysCompanion Function({
      Value<String> day,
      Value<bool?> closed,
      Value<Feeling?> sleep,
      Value<Feeling?> mood,
      Value<String?> note,
      Value<int> rowid,
    });

class $$DaysTableFilterComposer extends Composer<_$BefittingDb, $DaysTable> {
  $$DaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get closed =>
      $composableBuilder(column: $table.closed, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Feeling?, Feeling, String> get sleep =>
      $composableBuilder(column: $table.sleep, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Feeling?, Feeling, String> get mood =>
      $composableBuilder(column: $table.mood, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));
}

class $$DaysTableOrderingComposer extends Composer<_$BefittingDb, $DaysTable> {
  $$DaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get closed =>
      $composableBuilder(column: $table.closed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sleep =>
      $composableBuilder(column: $table.sleep, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mood =>
      $composableBuilder(column: $table.mood, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));
}

class $$DaysTableAnnotationComposer extends Composer<_$BefittingDb, $DaysTable> {
  $$DaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day => $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<bool> get closed => $composableBuilder(column: $table.closed, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Feeling?, String> get sleep =>
      $composableBuilder(column: $table.sleep, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Feeling?, String> get mood =>
      $composableBuilder(column: $table.mood, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);
}

class $$DaysTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $DaysTable,
          Day,
          $$DaysTableFilterComposer,
          $$DaysTableOrderingComposer,
          $$DaysTableAnnotationComposer,
          $$DaysTableCreateCompanionBuilder,
          $$DaysTableUpdateCompanionBuilder,
          (Day, BaseReferences<_$BefittingDb, $DaysTable, Day>),
          Day,
          PrefetchHooks Function()
        > {
  $$DaysTableTableManager(_$BefittingDb db, $DaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<bool?> closed = const Value.absent(),
                Value<Feeling?> sleep = const Value.absent(),
                Value<Feeling?> mood = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DaysCompanion(day: day, closed: closed, sleep: sleep, mood: mood, note: note, rowid: rowid),
          createCompanionCallback:
              ({
                required String day,
                Value<bool?> closed = const Value.absent(),
                Value<Feeling?> sleep = const Value.absent(),
                Value<Feeling?> mood = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DaysCompanion.insert(day: day, closed: closed, sleep: sleep, mood: mood, note: note, rowid: rowid),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DaysTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $DaysTable,
      Day,
      $$DaysTableFilterComposer,
      $$DaysTableOrderingComposer,
      $$DaysTableAnnotationComposer,
      $$DaysTableCreateCompanionBuilder,
      $$DaysTableUpdateCompanionBuilder,
      (Day, BaseReferences<_$BefittingDb, $DaysTable, Day>),
      Day,
      PrefetchHooks Function()
    >;
typedef $$KnownRoutesTableCreateCompanionBuilder =
    KnownRoutesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required String name,
      required String shape,
      Value<double?> averageAscentM,
      Value<int> rowid,
    });
typedef $$KnownRoutesTableUpdateCompanionBuilder =
    KnownRoutesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<String> name,
      Value<String> shape,
      Value<double?> averageAscentM,
      Value<int> rowid,
    });

final class $$KnownRoutesTableReferences extends BaseReferences<_$BefittingDb, $KnownRoutesTable, KnownRoute> {
  $$KnownRoutesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ActivitiesTable, List<Activity>> _activitiesRefsTable(_$BefittingDb db) =>
      MultiTypedResultKey.fromTable(db.activities, aliasName: 'known_routes__id__activities__route');

  $$ActivitiesTableProcessedTableManager get activitiesRefs {
    final manager = $$ActivitiesTableTableManager(
      $_db,
      $_db.activities,
    ).filter((f) => f.route.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_activitiesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$KnownRoutesTableFilterComposer extends Composer<_$BefittingDb, $KnownRoutesTable> {
  $$KnownRoutesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get shape =>
      $composableBuilder(column: $table.shape, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get averageAscentM =>
      $composableBuilder(column: $table.averageAscentM, builder: (column) => ColumnFilters(column));

  Expression<bool> activitiesRefs(Expression<bool> Function($$ActivitiesTableFilterComposer f) f) {
    final $$ActivitiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activities,
      getReferencedColumn: (t) => t.route,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActivitiesTableFilterComposer(
            $db: $db,
            $table: $db.activities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KnownRoutesTableOrderingComposer extends Composer<_$BefittingDb, $KnownRoutesTable> {
  $$KnownRoutesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shape =>
      $composableBuilder(column: $table.shape, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get averageAscentM =>
      $composableBuilder(column: $table.averageAscentM, builder: (column) => ColumnOrderings(column));
}

class $$KnownRoutesTableAnnotationComposer extends Composer<_$BefittingDb, $KnownRoutesTable> {
  $$KnownRoutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get shape => $composableBuilder(column: $table.shape, builder: (column) => column);

  GeneratedColumn<double> get averageAscentM =>
      $composableBuilder(column: $table.averageAscentM, builder: (column) => column);

  Expression<T> activitiesRefs<T extends Object>(Expression<T> Function($$ActivitiesTableAnnotationComposer a) f) {
    final $$ActivitiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activities,
      getReferencedColumn: (t) => t.route,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActivitiesTableAnnotationComposer(
            $db: $db,
            $table: $db.activities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KnownRoutesTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $KnownRoutesTable,
          KnownRoute,
          $$KnownRoutesTableFilterComposer,
          $$KnownRoutesTableOrderingComposer,
          $$KnownRoutesTableAnnotationComposer,
          $$KnownRoutesTableCreateCompanionBuilder,
          $$KnownRoutesTableUpdateCompanionBuilder,
          (KnownRoute, $$KnownRoutesTableReferences),
          KnownRoute,
          PrefetchHooks Function({bool activitiesRefs})
        > {
  $$KnownRoutesTableTableManager(_$BefittingDb db, $KnownRoutesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$KnownRoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$KnownRoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$KnownRoutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> shape = const Value.absent(),
                Value<double?> averageAscentM = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KnownRoutesCompanion(
                id: id,
                deletedAt: deletedAt,
                name: name,
                shape: shape,
                averageAscentM: averageAscentM,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required String name,
                required String shape,
                Value<double?> averageAscentM = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KnownRoutesCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                name: name,
                shape: shape,
                averageAscentM: averageAscentM,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$KnownRoutesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({activitiesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (activitiesRefs) db.activities],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (activitiesRefs)
                    await $_getPrefetchedData<KnownRoute, $KnownRoutesTable, Activity>(
                      currentTable: table,
                      referencedTable: $$KnownRoutesTableReferences._activitiesRefsTable(db),
                      managerFromTypedResult: (p0) => $$KnownRoutesTableReferences(db, table, p0).activitiesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.route == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$KnownRoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $KnownRoutesTable,
      KnownRoute,
      $$KnownRoutesTableFilterComposer,
      $$KnownRoutesTableOrderingComposer,
      $$KnownRoutesTableAnnotationComposer,
      $$KnownRoutesTableCreateCompanionBuilder,
      $$KnownRoutesTableUpdateCompanionBuilder,
      (KnownRoute, $$KnownRoutesTableReferences),
      KnownRoute,
      PrefetchHooks Function({bool activitiesRefs})
    >;
typedef $$ActivitiesTableCreateCompanionBuilder =
    ActivitiesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      required int at,
      required int utcOffsetMin,
      required String day,
      required int endAt,
      required ActivityKind kind,
      Value<double?> distanceM,
      Value<double?> ascentM,
      Value<double?> descentM,
      Value<double?> energyKcal,
      Value<int?> steps,
      Value<HeightMethod?> heightMethod,
      Value<String?> route,
      Value<String?> origin,
      Value<int> rowid,
    });
typedef $$ActivitiesTableUpdateCompanionBuilder =
    ActivitiesCompanion Function({
      Value<String> id,
      Value<int?> deletedAt,
      Value<int> at,
      Value<int> utcOffsetMin,
      Value<String> day,
      Value<int> endAt,
      Value<ActivityKind> kind,
      Value<double?> distanceM,
      Value<double?> ascentM,
      Value<double?> descentM,
      Value<double?> energyKcal,
      Value<int?> steps,
      Value<HeightMethod?> heightMethod,
      Value<String?> route,
      Value<String?> origin,
      Value<int> rowid,
    });

final class $$ActivitiesTableReferences extends BaseReferences<_$BefittingDb, $ActivitiesTable, Activity> {
  $$ActivitiesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KnownRoutesTable _routeTable(_$BefittingDb db) =>
      db.knownRoutes.createAlias('activities__route__known_routes__id');

  $$KnownRoutesTableProcessedTableManager? get route {
    final $_column = $_itemColumn<String>('route');
    if ($_column == null) return null;
    final manager = $$KnownRoutesTableTableManager($_db, $_db.knownRoutes).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_routeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$TrackPointsTable, List<TrackPoint>> _trackPointsRefsTable(_$BefittingDb db) =>
      MultiTypedResultKey.fromTable(db.trackPoints, aliasName: 'activities__id__track_points__activity');

  $$TrackPointsTableProcessedTableManager get trackPointsRefs {
    final manager = $$TrackPointsTableTableManager(
      $_db,
      $_db.trackPoints,
    ).filter((f) => f.activity.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trackPointsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ActivitiesTableFilterComposer extends Composer<_$BefittingDb, $ActivitiesTable> {
  $$ActivitiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get utcOffsetMin =>
      $composableBuilder(column: $table.utcOffsetMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get endAt => $composableBuilder(column: $table.endAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ActivityKind, ActivityKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get distanceM =>
      $composableBuilder(column: $table.distanceM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get ascentM =>
      $composableBuilder(column: $table.ascentM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get descentM =>
      $composableBuilder(column: $table.descentM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get energyKcal =>
      $composableBuilder(column: $table.energyKcal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get steps => $composableBuilder(column: $table.steps, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<HeightMethod?, HeightMethod, String> get heightMethod =>
      $composableBuilder(column: $table.heightMethod, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => ColumnFilters(column));

  $$KnownRoutesTableFilterComposer get route {
    final $$KnownRoutesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.route,
      referencedTable: $db.knownRoutes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KnownRoutesTableFilterComposer(
            $db: $db,
            $table: $db.knownRoutes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> trackPointsRefs(Expression<bool> Function($$TrackPointsTableFilterComposer f) f) {
    final $$TrackPointsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackPoints,
      getReferencedColumn: (t) => t.activity,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackPointsTableFilterComposer(
            $db: $db,
            $table: $db.trackPoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ActivitiesTableOrderingComposer extends Composer<_$BefittingDb, $ActivitiesTable> {
  $$ActivitiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get utcOffsetMin =>
      $composableBuilder(column: $table.utcOffsetMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get distanceM =>
      $composableBuilder(column: $table.distanceM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get ascentM =>
      $composableBuilder(column: $table.ascentM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get descentM =>
      $composableBuilder(column: $table.descentM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get energyKcal =>
      $composableBuilder(column: $table.energyKcal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get heightMethod =>
      $composableBuilder(column: $table.heightMethod, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => ColumnOrderings(column));

  $$KnownRoutesTableOrderingComposer get route {
    final $$KnownRoutesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.route,
      referencedTable: $db.knownRoutes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KnownRoutesTableOrderingComposer(
            $db: $db,
            $table: $db.knownRoutes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActivitiesTableAnnotationComposer extends Composer<_$BefittingDb, $ActivitiesTable> {
  $$ActivitiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get utcOffsetMin => $composableBuilder(column: $table.utcOffsetMin, builder: (column) => column);

  GeneratedColumn<String> get day => $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get endAt => $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ActivityKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get distanceM => $composableBuilder(column: $table.distanceM, builder: (column) => column);

  GeneratedColumn<double> get ascentM => $composableBuilder(column: $table.ascentM, builder: (column) => column);

  GeneratedColumn<double> get descentM => $composableBuilder(column: $table.descentM, builder: (column) => column);

  GeneratedColumn<double> get energyKcal => $composableBuilder(column: $table.energyKcal, builder: (column) => column);

  GeneratedColumn<int> get steps => $composableBuilder(column: $table.steps, builder: (column) => column);

  GeneratedColumnWithTypeConverter<HeightMethod?, String> get heightMethod =>
      $composableBuilder(column: $table.heightMethod, builder: (column) => column);

  GeneratedColumn<String> get origin => $composableBuilder(column: $table.origin, builder: (column) => column);

  $$KnownRoutesTableAnnotationComposer get route {
    final $$KnownRoutesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.route,
      referencedTable: $db.knownRoutes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KnownRoutesTableAnnotationComposer(
            $db: $db,
            $table: $db.knownRoutes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> trackPointsRefs<T extends Object>(Expression<T> Function($$TrackPointsTableAnnotationComposer a) f) {
    final $$TrackPointsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackPoints,
      getReferencedColumn: (t) => t.activity,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TrackPointsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackPoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ActivitiesTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $ActivitiesTable,
          Activity,
          $$ActivitiesTableFilterComposer,
          $$ActivitiesTableOrderingComposer,
          $$ActivitiesTableAnnotationComposer,
          $$ActivitiesTableCreateCompanionBuilder,
          $$ActivitiesTableUpdateCompanionBuilder,
          (Activity, $$ActivitiesTableReferences),
          Activity,
          PrefetchHooks Function({bool route, bool trackPointsRefs})
        > {
  $$ActivitiesTableTableManager(_$BefittingDb db, $ActivitiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ActivitiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ActivitiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ActivitiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<int> utcOffsetMin = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<int> endAt = const Value.absent(),
                Value<ActivityKind> kind = const Value.absent(),
                Value<double?> distanceM = const Value.absent(),
                Value<double?> ascentM = const Value.absent(),
                Value<double?> descentM = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<int?> steps = const Value.absent(),
                Value<HeightMethod?> heightMethod = const Value.absent(),
                Value<String?> route = const Value.absent(),
                Value<String?> origin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActivitiesCompanion(
                id: id,
                deletedAt: deletedAt,
                at: at,
                utcOffsetMin: utcOffsetMin,
                day: day,
                endAt: endAt,
                kind: kind,
                distanceM: distanceM,
                ascentM: ascentM,
                descentM: descentM,
                energyKcal: energyKcal,
                steps: steps,
                heightMethod: heightMethod,
                route: route,
                origin: origin,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                required int at,
                required int utcOffsetMin,
                required String day,
                required int endAt,
                required ActivityKind kind,
                Value<double?> distanceM = const Value.absent(),
                Value<double?> ascentM = const Value.absent(),
                Value<double?> descentM = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<int?> steps = const Value.absent(),
                Value<HeightMethod?> heightMethod = const Value.absent(),
                Value<String?> route = const Value.absent(),
                Value<String?> origin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActivitiesCompanion.insert(
                id: id,
                deletedAt: deletedAt,
                at: at,
                utcOffsetMin: utcOffsetMin,
                day: day,
                endAt: endAt,
                kind: kind,
                distanceM: distanceM,
                ascentM: ascentM,
                descentM: descentM,
                energyKcal: energyKcal,
                steps: steps,
                heightMethod: heightMethod,
                route: route,
                origin: origin,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$ActivitiesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({route = false, trackPointsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (trackPointsRefs) db.trackPoints],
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
                    if (route) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.route,
                                referencedTable: $$ActivitiesTableReferences._routeTable(db),
                                referencedColumn: $$ActivitiesTableReferences._routeTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (trackPointsRefs)
                    await $_getPrefetchedData<Activity, $ActivitiesTable, TrackPoint>(
                      currentTable: table,
                      referencedTable: $$ActivitiesTableReferences._trackPointsRefsTable(db),
                      managerFromTypedResult: (p0) => $$ActivitiesTableReferences(db, table, p0).trackPointsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.activity == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ActivitiesTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $ActivitiesTable,
      Activity,
      $$ActivitiesTableFilterComposer,
      $$ActivitiesTableOrderingComposer,
      $$ActivitiesTableAnnotationComposer,
      $$ActivitiesTableCreateCompanionBuilder,
      $$ActivitiesTableUpdateCompanionBuilder,
      (Activity, $$ActivitiesTableReferences),
      Activity,
      PrefetchHooks Function({bool route, bool trackPointsRefs})
    >;
typedef $$TrackPointsTableCreateCompanionBuilder =
    TrackPointsCompanion Function({
      required String activity,
      required int at,
      required double lat,
      required double lon,
      required double accuracyM,
      Value<double?> pressureHpa,
      Value<double?> heightM,
    });
typedef $$TrackPointsTableUpdateCompanionBuilder =
    TrackPointsCompanion Function({
      Value<String> activity,
      Value<int> at,
      Value<double> lat,
      Value<double> lon,
      Value<double> accuracyM,
      Value<double?> pressureHpa,
      Value<double?> heightM,
    });

final class $$TrackPointsTableReferences extends BaseReferences<_$BefittingDb, $TrackPointsTable, TrackPoint> {
  $$TrackPointsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ActivitiesTable _activityTable(_$BefittingDb db) =>
      db.activities.createAlias('track_points__activity__activities__id');

  $$ActivitiesTableProcessedTableManager get activity {
    final $_column = $_itemColumn<String>('activity')!;

    final manager = $$ActivitiesTableTableManager($_db, $_db.activities).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_activityTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TrackPointsTableFilterComposer extends Composer<_$BefittingDb, $TrackPointsTable> {
  $$TrackPointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lat => $composableBuilder(column: $table.lat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lon => $composableBuilder(column: $table.lon, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get pressureHpa =>
      $composableBuilder(column: $table.pressureHpa, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get heightM =>
      $composableBuilder(column: $table.heightM, builder: (column) => ColumnFilters(column));

  $$ActivitiesTableFilterComposer get activity {
    final $$ActivitiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activity,
      referencedTable: $db.activities,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActivitiesTableFilterComposer(
            $db: $db,
            $table: $db.activities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackPointsTableOrderingComposer extends Composer<_$BefittingDb, $TrackPointsTable> {
  $$TrackPointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get pressureHpa =>
      $composableBuilder(column: $table.pressureHpa, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get heightM =>
      $composableBuilder(column: $table.heightM, builder: (column) => ColumnOrderings(column));

  $$ActivitiesTableOrderingComposer get activity {
    final $$ActivitiesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activity,
      referencedTable: $db.activities,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActivitiesTableOrderingComposer(
            $db: $db,
            $table: $db.activities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackPointsTableAnnotationComposer extends Composer<_$BefittingDb, $TrackPointsTable> {
  $$TrackPointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<double> get lat => $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon => $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<double> get accuracyM => $composableBuilder(column: $table.accuracyM, builder: (column) => column);

  GeneratedColumn<double> get pressureHpa =>
      $composableBuilder(column: $table.pressureHpa, builder: (column) => column);

  GeneratedColumn<double> get heightM => $composableBuilder(column: $table.heightM, builder: (column) => column);

  $$ActivitiesTableAnnotationComposer get activity {
    final $$ActivitiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activity,
      referencedTable: $db.activities,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActivitiesTableAnnotationComposer(
            $db: $db,
            $table: $db.activities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackPointsTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $TrackPointsTable,
          TrackPoint,
          $$TrackPointsTableFilterComposer,
          $$TrackPointsTableOrderingComposer,
          $$TrackPointsTableAnnotationComposer,
          $$TrackPointsTableCreateCompanionBuilder,
          $$TrackPointsTableUpdateCompanionBuilder,
          (TrackPoint, $$TrackPointsTableReferences),
          TrackPoint,
          PrefetchHooks Function({bool activity})
        > {
  $$TrackPointsTableTableManager(_$BefittingDb db, $TrackPointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TrackPointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TrackPointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TrackPointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> activity = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<double> accuracyM = const Value.absent(),
                Value<double?> pressureHpa = const Value.absent(),
                Value<double?> heightM = const Value.absent(),
              }) => TrackPointsCompanion(
                activity: activity,
                at: at,
                lat: lat,
                lon: lon,
                accuracyM: accuracyM,
                pressureHpa: pressureHpa,
                heightM: heightM,
              ),
          createCompanionCallback:
              ({
                required String activity,
                required int at,
                required double lat,
                required double lon,
                required double accuracyM,
                Value<double?> pressureHpa = const Value.absent(),
                Value<double?> heightM = const Value.absent(),
              }) => TrackPointsCompanion.insert(
                activity: activity,
                at: at,
                lat: lat,
                lon: lon,
                accuracyM: accuracyM,
                pressureHpa: pressureHpa,
                heightM: heightM,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$TrackPointsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({activity = false}) {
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
                    if (activity) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.activity,
                                referencedTable: $$TrackPointsTableReferences._activityTable(db),
                                referencedColumn: $$TrackPointsTableReferences._activityTable(db).id,
                              )
                              as T;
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

typedef $$TrackPointsTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $TrackPointsTable,
      TrackPoint,
      $$TrackPointsTableFilterComposer,
      $$TrackPointsTableOrderingComposer,
      $$TrackPointsTableAnnotationComposer,
      $$TrackPointsTableCreateCompanionBuilder,
      $$TrackPointsTableUpdateCompanionBuilder,
      (TrackPoint, $$TrackPointsTableReferences),
      TrackPoint,
      PrefetchHooks Function({bool activity})
    >;
typedef $$StepDaysTableCreateCompanionBuilder =
    StepDaysCompanion Function({
      required String day,
      required int steps,
      required RecordSource source,
      Value<int> rowid,
    });
typedef $$StepDaysTableUpdateCompanionBuilder =
    StepDaysCompanion Function({Value<String> day, Value<int> steps, Value<RecordSource> source, Value<int> rowid});

class $$StepDaysTableFilterComposer extends Composer<_$BefittingDb, $StepDaysTable> {
  $$StepDaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get steps => $composableBuilder(column: $table.steps, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RecordSource, RecordSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$StepDaysTableOrderingComposer extends Composer<_$BefittingDb, $StepDaysTable> {
  $$StepDaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));
}

class $$StepDaysTableAnnotationComposer extends Composer<_$BefittingDb, $StepDaysTable> {
  $$StepDaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day => $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get steps => $composableBuilder(column: $table.steps, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RecordSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$StepDaysTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $StepDaysTable,
          StepDay,
          $$StepDaysTableFilterComposer,
          $$StepDaysTableOrderingComposer,
          $$StepDaysTableAnnotationComposer,
          $$StepDaysTableCreateCompanionBuilder,
          $$StepDaysTableUpdateCompanionBuilder,
          (StepDay, BaseReferences<_$BefittingDb, $StepDaysTable, StepDay>),
          StepDay,
          PrefetchHooks Function()
        > {
  $$StepDaysTableTableManager(_$BefittingDb db, $StepDaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$StepDaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$StepDaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$StepDaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<int> steps = const Value.absent(),
                Value<RecordSource> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StepDaysCompanion(day: day, steps: steps, source: source, rowid: rowid),
          createCompanionCallback:
              ({
                required String day,
                required int steps,
                required RecordSource source,
                Value<int> rowid = const Value.absent(),
              }) => StepDaysCompanion.insert(day: day, steps: steps, source: source, rowid: rowid),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StepDaysTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $StepDaysTable,
      StepDay,
      $$StepDaysTableFilterComposer,
      $$StepDaysTableOrderingComposer,
      $$StepDaysTableAnnotationComposer,
      $$StepDaysTableCreateCompanionBuilder,
      $$StepDaysTableUpdateCompanionBuilder,
      (StepDay, BaseReferences<_$BefittingDb, $StepDaysTable, StepDay>),
      StepDay,
      PrefetchHooks Function()
    >;
typedef $$HealthDaysTableCreateCompanionBuilder =
    HealthDaysCompanion Function({
      required String day,
      Value<int?> steps,
      Value<int?> sleepMin,
      Value<int?> restingBpm,
      Value<int?> meanBpm,
      Value<int?> minBpm,
      Value<int?> maxBpm,
      Value<int> rowid,
    });
typedef $$HealthDaysTableUpdateCompanionBuilder =
    HealthDaysCompanion Function({
      Value<String> day,
      Value<int?> steps,
      Value<int?> sleepMin,
      Value<int?> restingBpm,
      Value<int?> meanBpm,
      Value<int?> minBpm,
      Value<int?> maxBpm,
      Value<int> rowid,
    });

class $$HealthDaysTableFilterComposer extends Composer<_$BefittingDb, $HealthDaysTable> {
  $$HealthDaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get steps => $composableBuilder(column: $table.steps, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sleepMin =>
      $composableBuilder(column: $table.sleepMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get restingBpm =>
      $composableBuilder(column: $table.restingBpm, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get meanBpm =>
      $composableBuilder(column: $table.meanBpm, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minBpm =>
      $composableBuilder(column: $table.minBpm, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get maxBpm =>
      $composableBuilder(column: $table.maxBpm, builder: (column) => ColumnFilters(column));
}

class $$HealthDaysTableOrderingComposer extends Composer<_$BefittingDb, $HealthDaysTable> {
  $$HealthDaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sleepMin =>
      $composableBuilder(column: $table.sleepMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get restingBpm =>
      $composableBuilder(column: $table.restingBpm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get meanBpm =>
      $composableBuilder(column: $table.meanBpm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minBpm =>
      $composableBuilder(column: $table.minBpm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get maxBpm =>
      $composableBuilder(column: $table.maxBpm, builder: (column) => ColumnOrderings(column));
}

class $$HealthDaysTableAnnotationComposer extends Composer<_$BefittingDb, $HealthDaysTable> {
  $$HealthDaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day => $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get steps => $composableBuilder(column: $table.steps, builder: (column) => column);

  GeneratedColumn<int> get sleepMin => $composableBuilder(column: $table.sleepMin, builder: (column) => column);

  GeneratedColumn<int> get restingBpm => $composableBuilder(column: $table.restingBpm, builder: (column) => column);

  GeneratedColumn<int> get meanBpm => $composableBuilder(column: $table.meanBpm, builder: (column) => column);

  GeneratedColumn<int> get minBpm => $composableBuilder(column: $table.minBpm, builder: (column) => column);

  GeneratedColumn<int> get maxBpm => $composableBuilder(column: $table.maxBpm, builder: (column) => column);
}

class $$HealthDaysTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $HealthDaysTable,
          HealthDay,
          $$HealthDaysTableFilterComposer,
          $$HealthDaysTableOrderingComposer,
          $$HealthDaysTableAnnotationComposer,
          $$HealthDaysTableCreateCompanionBuilder,
          $$HealthDaysTableUpdateCompanionBuilder,
          (HealthDay, BaseReferences<_$BefittingDb, $HealthDaysTable, HealthDay>),
          HealthDay,
          PrefetchHooks Function()
        > {
  $$HealthDaysTableTableManager(_$BefittingDb db, $HealthDaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$HealthDaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$HealthDaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$HealthDaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<int?> steps = const Value.absent(),
                Value<int?> sleepMin = const Value.absent(),
                Value<int?> restingBpm = const Value.absent(),
                Value<int?> meanBpm = const Value.absent(),
                Value<int?> minBpm = const Value.absent(),
                Value<int?> maxBpm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HealthDaysCompanion(
                day: day,
                steps: steps,
                sleepMin: sleepMin,
                restingBpm: restingBpm,
                meanBpm: meanBpm,
                minBpm: minBpm,
                maxBpm: maxBpm,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                Value<int?> steps = const Value.absent(),
                Value<int?> sleepMin = const Value.absent(),
                Value<int?> restingBpm = const Value.absent(),
                Value<int?> meanBpm = const Value.absent(),
                Value<int?> minBpm = const Value.absent(),
                Value<int?> maxBpm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HealthDaysCompanion.insert(
                day: day,
                steps: steps,
                sleepMin: sleepMin,
                restingBpm: restingBpm,
                meanBpm: meanBpm,
                minBpm: minBpm,
                maxBpm: maxBpm,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HealthDaysTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $HealthDaysTable,
      HealthDay,
      $$HealthDaysTableFilterComposer,
      $$HealthDaysTableOrderingComposer,
      $$HealthDaysTableAnnotationComposer,
      $$HealthDaysTableCreateCompanionBuilder,
      $$HealthDaysTableUpdateCompanionBuilder,
      (HealthDay, BaseReferences<_$BefittingDb, $HealthDaysTable, HealthDay>),
      HealthDay,
      PrefetchHooks Function()
    >;
typedef $$ChangeLogsTableCreateCompanionBuilder =
    ChangeLogsCompanion Function({
      Value<int> id,
      required String changedTable,
      required String record,
      required int at,
      required String oldValue,
    });
typedef $$ChangeLogsTableUpdateCompanionBuilder =
    ChangeLogsCompanion Function({
      Value<int> id,
      Value<String> changedTable,
      Value<String> record,
      Value<int> at,
      Value<String> oldValue,
    });

class $$ChangeLogsTableFilterComposer extends Composer<_$BefittingDb, $ChangeLogsTable> {
  $$ChangeLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get changedTable =>
      $composableBuilder(column: $table.changedTable, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get record =>
      $composableBuilder(column: $table.record, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get oldValue =>
      $composableBuilder(column: $table.oldValue, builder: (column) => ColumnFilters(column));
}

class $$ChangeLogsTableOrderingComposer extends Composer<_$BefittingDb, $ChangeLogsTable> {
  $$ChangeLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get changedTable =>
      $composableBuilder(column: $table.changedTable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get record =>
      $composableBuilder(column: $table.record, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get oldValue =>
      $composableBuilder(column: $table.oldValue, builder: (column) => ColumnOrderings(column));
}

class $$ChangeLogsTableAnnotationComposer extends Composer<_$BefittingDb, $ChangeLogsTable> {
  $$ChangeLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get changedTable =>
      $composableBuilder(column: $table.changedTable, builder: (column) => column);

  GeneratedColumn<String> get record => $composableBuilder(column: $table.record, builder: (column) => column);

  GeneratedColumn<int> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get oldValue => $composableBuilder(column: $table.oldValue, builder: (column) => column);
}

class $$ChangeLogsTableTableManager
    extends
        RootTableManager<
          _$BefittingDb,
          $ChangeLogsTable,
          ChangeLog,
          $$ChangeLogsTableFilterComposer,
          $$ChangeLogsTableOrderingComposer,
          $$ChangeLogsTableAnnotationComposer,
          $$ChangeLogsTableCreateCompanionBuilder,
          $$ChangeLogsTableUpdateCompanionBuilder,
          (ChangeLog, BaseReferences<_$BefittingDb, $ChangeLogsTable, ChangeLog>),
          ChangeLog,
          PrefetchHooks Function()
        > {
  $$ChangeLogsTableTableManager(_$BefittingDb db, $ChangeLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ChangeLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ChangeLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ChangeLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> changedTable = const Value.absent(),
                Value<String> record = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<String> oldValue = const Value.absent(),
              }) => ChangeLogsCompanion(id: id, changedTable: changedTable, record: record, at: at, oldValue: oldValue),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String changedTable,
                required String record,
                required int at,
                required String oldValue,
              }) => ChangeLogsCompanion.insert(
                id: id,
                changedTable: changedTable,
                record: record,
                at: at,
                oldValue: oldValue,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ChangeLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$BefittingDb,
      $ChangeLogsTable,
      ChangeLog,
      $$ChangeLogsTableFilterComposer,
      $$ChangeLogsTableOrderingComposer,
      $$ChangeLogsTableAnnotationComposer,
      $$ChangeLogsTableCreateCompanionBuilder,
      $$ChangeLogsTableUpdateCompanionBuilder,
      (ChangeLog, BaseReferences<_$BefittingDb, $ChangeLogsTable, ChangeLog>),
      ChangeLog,
      PrefetchHooks Function()
    >;

class $BefittingDbManager {
  final _$BefittingDb _db;
  $BefittingDbManager(this._db);
  $$ProfilesTableTableManager get profiles => $$ProfilesTableTableManager(_db, _db.profiles);
  $$FoodsTableTableManager get foods => $$FoodsTableTableManager(_db, _db.foods);
  $$RecipesTableTableManager get recipes => $$RecipesTableTableManager(_db, _db.recipes);
  $$RecipeItemsTableTableManager get recipeItems => $$RecipeItemsTableTableManager(_db, _db.recipeItems);
  $$MealsTableTableManager get meals => $$MealsTableTableManager(_db, _db.meals);
  $$MealItemsTableTableManager get mealItems => $$MealItemsTableTableManager(_db, _db.mealItems);
  $$FavoritesTableTableManager get favorites => $$FavoritesTableTableManager(_db, _db.favorites);
  $$FavoriteItemsTableTableManager get favoriteItems => $$FavoriteItemsTableTableManager(_db, _db.favoriteItems);
  $$PhotosTableTableManager get photos => $$PhotosTableTableManager(_db, _db.photos);
  $$BodyMeasuresTableTableManager get bodyMeasures => $$BodyMeasuresTableTableManager(_db, _db.bodyMeasures);
  $$DaysTableTableManager get days => $$DaysTableTableManager(_db, _db.days);
  $$KnownRoutesTableTableManager get knownRoutes => $$KnownRoutesTableTableManager(_db, _db.knownRoutes);
  $$ActivitiesTableTableManager get activities => $$ActivitiesTableTableManager(_db, _db.activities);
  $$TrackPointsTableTableManager get trackPoints => $$TrackPointsTableTableManager(_db, _db.trackPoints);
  $$StepDaysTableTableManager get stepDays => $$StepDaysTableTableManager(_db, _db.stepDays);
  $$HealthDaysTableTableManager get healthDays => $$HealthDaysTableTableManager(_db, _db.healthDays);
  $$ChangeLogsTableTableManager get changeLogs => $$ChangeLogsTableTableManager(_db, _db.changeLogs);
}
