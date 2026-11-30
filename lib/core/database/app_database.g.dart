// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DepartmentsTable extends Departments
    with TableInfo<$DepartmentsTable, Department> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DepartmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _departmentCodeMeta = const VerificationMeta(
    'departmentCode',
  );
  @override
  late final GeneratedColumn<String> departmentCode = GeneratedColumn<String>(
    'department_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _departmentNameMeta = const VerificationMeta(
    'departmentName',
  );
  @override
  late final GeneratedColumn<String> departmentName = GeneratedColumn<String>(
    'department_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    departmentCode,
    departmentName,
    description,
    isActive,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'departments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Department> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('department_code')) {
      context.handle(
        _departmentCodeMeta,
        departmentCode.isAcceptableOrUnknown(
          data['department_code']!,
          _departmentCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_departmentCodeMeta);
    }
    if (data.containsKey('department_name')) {
      context.handle(
        _departmentNameMeta,
        departmentName.isAcceptableOrUnknown(
          data['department_name']!,
          _departmentNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_departmentNameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Department map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Department(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      departmentCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}department_code'],
      )!,
      departmentName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}department_name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DepartmentsTable createAlias(String alias) {
    return $DepartmentsTable(attachedDatabase, alias);
  }
}

class Department extends DataClass implements Insertable<Department> {
  final String id;
  final String departmentCode;
  final String departmentName;
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  const Department({
    required this.id,
    required this.departmentCode,
    required this.departmentName,
    this.description,
    required this.isActive,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['department_code'] = Variable<String>(departmentCode);
    map['department_name'] = Variable<String>(departmentName);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DepartmentsCompanion toCompanion(bool nullToAbsent) {
    return DepartmentsCompanion(
      id: Value(id),
      departmentCode: Value(departmentCode),
      departmentName: Value(departmentName),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
    );
  }

  factory Department.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Department(
      id: serializer.fromJson<String>(json['id']),
      departmentCode: serializer.fromJson<String>(json['departmentCode']),
      departmentName: serializer.fromJson<String>(json['departmentName']),
      description: serializer.fromJson<String?>(json['description']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'departmentCode': serializer.toJson<String>(departmentCode),
      'departmentName': serializer.toJson<String>(departmentName),
      'description': serializer.toJson<String?>(description),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Department copyWith({
    String? id,
    String? departmentCode,
    String? departmentName,
    Value<String?> description = const Value.absent(),
    bool? isActive,
    DateTime? createdAt,
  }) => Department(
    id: id ?? this.id,
    departmentCode: departmentCode ?? this.departmentCode,
    departmentName: departmentName ?? this.departmentName,
    description: description.present ? description.value : this.description,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
  );
  Department copyWithCompanion(DepartmentsCompanion data) {
    return Department(
      id: data.id.present ? data.id.value : this.id,
      departmentCode: data.departmentCode.present
          ? data.departmentCode.value
          : this.departmentCode,
      departmentName: data.departmentName.present
          ? data.departmentName.value
          : this.departmentName,
      description: data.description.present
          ? data.description.value
          : this.description,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Department(')
          ..write('id: $id, ')
          ..write('departmentCode: $departmentCode, ')
          ..write('departmentName: $departmentName, ')
          ..write('description: $description, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    departmentCode,
    departmentName,
    description,
    isActive,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Department &&
          other.id == this.id &&
          other.departmentCode == this.departmentCode &&
          other.departmentName == this.departmentName &&
          other.description == this.description &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt);
}

class DepartmentsCompanion extends UpdateCompanion<Department> {
  final Value<String> id;
  final Value<String> departmentCode;
  final Value<String> departmentName;
  final Value<String?> description;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const DepartmentsCompanion({
    this.id = const Value.absent(),
    this.departmentCode = const Value.absent(),
    this.departmentName = const Value.absent(),
    this.description = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DepartmentsCompanion.insert({
    required String id,
    required String departmentCode,
    required String departmentName,
    this.description = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       departmentCode = Value(departmentCode),
       departmentName = Value(departmentName);
  static Insertable<Department> custom({
    Expression<String>? id,
    Expression<String>? departmentCode,
    Expression<String>? departmentName,
    Expression<String>? description,
    Expression<bool>? isActive,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (departmentCode != null) 'department_code': departmentCode,
      if (departmentName != null) 'department_name': departmentName,
      if (description != null) 'description': description,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DepartmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? departmentCode,
    Value<String>? departmentName,
    Value<String?>? description,
    Value<bool>? isActive,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return DepartmentsCompanion(
      id: id ?? this.id,
      departmentCode: departmentCode ?? this.departmentCode,
      departmentName: departmentName ?? this.departmentName,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (departmentCode.present) {
      map['department_code'] = Variable<String>(departmentCode.value);
    }
    if (departmentName.present) {
      map['department_name'] = Variable<String>(departmentName.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DepartmentsCompanion(')
          ..write('id: $id, ')
          ..write('departmentCode: $departmentCode, ')
          ..write('departmentName: $departmentName, ')
          ..write('description: $description, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserRolesTable extends UserRoles
    with TableInfo<$UserRolesTable, UserRole> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserRolesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleCodeMeta = const VerificationMeta(
    'roleCode',
  );
  @override
  late final GeneratedColumn<String> roleCode = GeneratedColumn<String>(
    'role_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _roleNameMeta = const VerificationMeta(
    'roleName',
  );
  @override
  late final GeneratedColumn<String> roleName = GeneratedColumn<String>(
    'role_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSystemRoleMeta = const VerificationMeta(
    'isSystemRole',
  );
  @override
  late final GeneratedColumn<bool> isSystemRole = GeneratedColumn<bool>(
    'is_system_role',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_system_role" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    roleCode,
    roleName,
    description,
    isSystemRole,
    isActive,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_roles';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserRole> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('role_code')) {
      context.handle(
        _roleCodeMeta,
        roleCode.isAcceptableOrUnknown(data['role_code']!, _roleCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_roleCodeMeta);
    }
    if (data.containsKey('role_name')) {
      context.handle(
        _roleNameMeta,
        roleName.isAcceptableOrUnknown(data['role_name']!, _roleNameMeta),
      );
    } else if (isInserting) {
      context.missing(_roleNameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('is_system_role')) {
      context.handle(
        _isSystemRoleMeta,
        isSystemRole.isAcceptableOrUnknown(
          data['is_system_role']!,
          _isSystemRoleMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserRole map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserRole(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      roleCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role_code'],
      )!,
      roleName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role_name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      isSystemRole: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_system_role'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $UserRolesTable createAlias(String alias) {
    return $UserRolesTable(attachedDatabase, alias);
  }
}

class UserRole extends DataClass implements Insertable<UserRole> {
  final String id;
  final String roleCode;
  final String roleName;
  final String? description;
  final bool isSystemRole;
  final bool isActive;
  final DateTime createdAt;
  const UserRole({
    required this.id,
    required this.roleCode,
    required this.roleName,
    this.description,
    required this.isSystemRole,
    required this.isActive,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['role_code'] = Variable<String>(roleCode);
    map['role_name'] = Variable<String>(roleName);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['is_system_role'] = Variable<bool>(isSystemRole);
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UserRolesCompanion toCompanion(bool nullToAbsent) {
    return UserRolesCompanion(
      id: Value(id),
      roleCode: Value(roleCode),
      roleName: Value(roleName),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      isSystemRole: Value(isSystemRole),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
    );
  }

  factory UserRole.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserRole(
      id: serializer.fromJson<String>(json['id']),
      roleCode: serializer.fromJson<String>(json['roleCode']),
      roleName: serializer.fromJson<String>(json['roleName']),
      description: serializer.fromJson<String?>(json['description']),
      isSystemRole: serializer.fromJson<bool>(json['isSystemRole']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'roleCode': serializer.toJson<String>(roleCode),
      'roleName': serializer.toJson<String>(roleName),
      'description': serializer.toJson<String?>(description),
      'isSystemRole': serializer.toJson<bool>(isSystemRole),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  UserRole copyWith({
    String? id,
    String? roleCode,
    String? roleName,
    Value<String?> description = const Value.absent(),
    bool? isSystemRole,
    bool? isActive,
    DateTime? createdAt,
  }) => UserRole(
    id: id ?? this.id,
    roleCode: roleCode ?? this.roleCode,
    roleName: roleName ?? this.roleName,
    description: description.present ? description.value : this.description,
    isSystemRole: isSystemRole ?? this.isSystemRole,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
  );
  UserRole copyWithCompanion(UserRolesCompanion data) {
    return UserRole(
      id: data.id.present ? data.id.value : this.id,
      roleCode: data.roleCode.present ? data.roleCode.value : this.roleCode,
      roleName: data.roleName.present ? data.roleName.value : this.roleName,
      description: data.description.present
          ? data.description.value
          : this.description,
      isSystemRole: data.isSystemRole.present
          ? data.isSystemRole.value
          : this.isSystemRole,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserRole(')
          ..write('id: $id, ')
          ..write('roleCode: $roleCode, ')
          ..write('roleName: $roleName, ')
          ..write('description: $description, ')
          ..write('isSystemRole: $isSystemRole, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    roleCode,
    roleName,
    description,
    isSystemRole,
    isActive,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserRole &&
          other.id == this.id &&
          other.roleCode == this.roleCode &&
          other.roleName == this.roleName &&
          other.description == this.description &&
          other.isSystemRole == this.isSystemRole &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt);
}

class UserRolesCompanion extends UpdateCompanion<UserRole> {
  final Value<String> id;
  final Value<String> roleCode;
  final Value<String> roleName;
  final Value<String?> description;
  final Value<bool> isSystemRole;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const UserRolesCompanion({
    this.id = const Value.absent(),
    this.roleCode = const Value.absent(),
    this.roleName = const Value.absent(),
    this.description = const Value.absent(),
    this.isSystemRole = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserRolesCompanion.insert({
    required String id,
    required String roleCode,
    required String roleName,
    this.description = const Value.absent(),
    this.isSystemRole = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       roleCode = Value(roleCode),
       roleName = Value(roleName);
  static Insertable<UserRole> custom({
    Expression<String>? id,
    Expression<String>? roleCode,
    Expression<String>? roleName,
    Expression<String>? description,
    Expression<bool>? isSystemRole,
    Expression<bool>? isActive,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (roleCode != null) 'role_code': roleCode,
      if (roleName != null) 'role_name': roleName,
      if (description != null) 'description': description,
      if (isSystemRole != null) 'is_system_role': isSystemRole,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserRolesCompanion copyWith({
    Value<String>? id,
    Value<String>? roleCode,
    Value<String>? roleName,
    Value<String?>? description,
    Value<bool>? isSystemRole,
    Value<bool>? isActive,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return UserRolesCompanion(
      id: id ?? this.id,
      roleCode: roleCode ?? this.roleCode,
      roleName: roleName ?? this.roleName,
      description: description ?? this.description,
      isSystemRole: isSystemRole ?? this.isSystemRole,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (roleCode.present) {
      map['role_code'] = Variable<String>(roleCode.value);
    }
    if (roleName.present) {
      map['role_name'] = Variable<String>(roleName.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (isSystemRole.present) {
      map['is_system_role'] = Variable<bool>(isSystemRole.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserRolesCompanion(')
          ..write('id: $id, ')
          ..write('roleCode: $roleCode, ')
          ..write('roleName: $roleName, ')
          ..write('description: $description, ')
          ..write('isSystemRole: $isSystemRole, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StaffUsersTable extends StaffUsers
    with TableInfo<$StaffUsersTable, StaffUser> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StaffUsersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _employeeCodeMeta = const VerificationMeta(
    'employeeCode',
  );
  @override
  late final GeneratedColumn<String> employeeCode = GeneratedColumn<String>(
    'employee_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _loginIdMeta = const VerificationMeta(
    'loginId',
  );
  @override
  late final GeneratedColumn<String> loginId = GeneratedColumn<String>(
    'login_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loginIdNormalizedMeta = const VerificationMeta(
    'loginIdNormalized',
  );
  @override
  late final GeneratedColumn<String> loginIdNormalized =
      GeneratedColumn<String>(
        'login_id_normalized',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _passwordHashMeta = const VerificationMeta(
    'passwordHash',
  );
  @override
  late final GeneratedColumn<String> passwordHash = GeneratedColumn<String>(
    'password_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleIdMeta = const VerificationMeta('roleId');
  @override
  late final GeneratedColumn<String> roleId = GeneratedColumn<String>(
    'role_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES user_roles (id)',
    ),
  );
  static const VerificationMeta _mobileNumberMeta = const VerificationMeta(
    'mobileNumber',
  );
  @override
  late final GeneratedColumn<String> mobileNumber = GeneratedColumn<String>(
    'mobile_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountStatusMeta = const VerificationMeta(
    'accountStatus',
  );
  @override
  late final GeneratedColumn<String> accountStatus = GeneratedColumn<String>(
    'account_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ACTIVE'),
  );
  static const VerificationMeta _mustChangePasswordMeta =
      const VerificationMeta('mustChangePassword');
  @override
  late final GeneratedColumn<bool> mustChangePassword = GeneratedColumn<bool>(
    'must_change_password',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("must_change_password" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _failedLoginAttemptsMeta =
      const VerificationMeta('failedLoginAttempts');
  @override
  late final GeneratedColumn<int> failedLoginAttempts = GeneratedColumn<int>(
    'failed_login_attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _preferredLanguageMeta = const VerificationMeta(
    'preferredLanguage',
  );
  @override
  late final GeneratedColumn<String> preferredLanguage =
      GeneratedColumn<String>(
        'preferred_language',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('en'),
      );
  static const VerificationMeta _lastLoginAtMeta = const VerificationMeta(
    'lastLoginAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastLoginAt = GeneratedColumn<DateTime>(
    'last_login_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _passwordChangedAtMeta = const VerificationMeta(
    'passwordChangedAt',
  );
  @override
  late final GeneratedColumn<DateTime> passwordChangedAt =
      GeneratedColumn<DateTime>(
        'password_changed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    employeeCode,
    loginId,
    loginIdNormalized,
    passwordHash,
    fullName,
    roleId,
    mobileNumber,
    email,
    accountStatus,
    mustChangePassword,
    createdBy,
    failedLoginAttempts,
    preferredLanguage,
    lastLoginAt,
    passwordChangedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'staff_users';
  @override
  VerificationContext validateIntegrity(
    Insertable<StaffUser> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('employee_code')) {
      context.handle(
        _employeeCodeMeta,
        employeeCode.isAcceptableOrUnknown(
          data['employee_code']!,
          _employeeCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_employeeCodeMeta);
    }
    if (data.containsKey('login_id')) {
      context.handle(
        _loginIdMeta,
        loginId.isAcceptableOrUnknown(data['login_id']!, _loginIdMeta),
      );
    }
    if (data.containsKey('login_id_normalized')) {
      context.handle(
        _loginIdNormalizedMeta,
        loginIdNormalized.isAcceptableOrUnknown(
          data['login_id_normalized']!,
          _loginIdNormalizedMeta,
        ),
      );
    }
    if (data.containsKey('password_hash')) {
      context.handle(
        _passwordHashMeta,
        passwordHash.isAcceptableOrUnknown(
          data['password_hash']!,
          _passwordHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_passwordHashMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('role_id')) {
      context.handle(
        _roleIdMeta,
        roleId.isAcceptableOrUnknown(data['role_id']!, _roleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_roleIdMeta);
    }
    if (data.containsKey('mobile_number')) {
      context.handle(
        _mobileNumberMeta,
        mobileNumber.isAcceptableOrUnknown(
          data['mobile_number']!,
          _mobileNumberMeta,
        ),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('account_status')) {
      context.handle(
        _accountStatusMeta,
        accountStatus.isAcceptableOrUnknown(
          data['account_status']!,
          _accountStatusMeta,
        ),
      );
    }
    if (data.containsKey('must_change_password')) {
      context.handle(
        _mustChangePasswordMeta,
        mustChangePassword.isAcceptableOrUnknown(
          data['must_change_password']!,
          _mustChangePasswordMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    }
    if (data.containsKey('failed_login_attempts')) {
      context.handle(
        _failedLoginAttemptsMeta,
        failedLoginAttempts.isAcceptableOrUnknown(
          data['failed_login_attempts']!,
          _failedLoginAttemptsMeta,
        ),
      );
    }
    if (data.containsKey('preferred_language')) {
      context.handle(
        _preferredLanguageMeta,
        preferredLanguage.isAcceptableOrUnknown(
          data['preferred_language']!,
          _preferredLanguageMeta,
        ),
      );
    }
    if (data.containsKey('last_login_at')) {
      context.handle(
        _lastLoginAtMeta,
        lastLoginAt.isAcceptableOrUnknown(
          data['last_login_at']!,
          _lastLoginAtMeta,
        ),
      );
    }
    if (data.containsKey('password_changed_at')) {
      context.handle(
        _passwordChangedAtMeta,
        passwordChangedAt.isAcceptableOrUnknown(
          data['password_changed_at']!,
          _passwordChangedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StaffUser map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StaffUser(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      employeeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employee_code'],
      )!,
      loginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}login_id'],
      ),
      loginIdNormalized: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}login_id_normalized'],
      ),
      passwordHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}password_hash'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      roleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role_id'],
      )!,
      mobileNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mobile_number'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      accountStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_status'],
      )!,
      mustChangePassword: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}must_change_password'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      ),
      failedLoginAttempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_login_attempts'],
      )!,
      preferredLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preferred_language'],
      )!,
      lastLoginAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_login_at'],
      ),
      passwordChangedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}password_changed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StaffUsersTable createAlias(String alias) {
    return $StaffUsersTable(attachedDatabase, alias);
  }
}

class StaffUser extends DataClass implements Insertable<StaffUser> {
  final String id;
  final String employeeCode;
  final String? loginId;
  final String? loginIdNormalized;
  final String passwordHash;
  final String fullName;
  final String roleId;
  final String? mobileNumber;
  final String? email;
  final String accountStatus;
  final bool mustChangePassword;
  final String? createdBy;
  final int failedLoginAttempts;
  final String preferredLanguage;
  final DateTime? lastLoginAt;
  final DateTime? passwordChangedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const StaffUser({
    required this.id,
    required this.employeeCode,
    this.loginId,
    this.loginIdNormalized,
    required this.passwordHash,
    required this.fullName,
    required this.roleId,
    this.mobileNumber,
    this.email,
    required this.accountStatus,
    required this.mustChangePassword,
    this.createdBy,
    required this.failedLoginAttempts,
    required this.preferredLanguage,
    this.lastLoginAt,
    this.passwordChangedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['employee_code'] = Variable<String>(employeeCode);
    if (!nullToAbsent || loginId != null) {
      map['login_id'] = Variable<String>(loginId);
    }
    if (!nullToAbsent || loginIdNormalized != null) {
      map['login_id_normalized'] = Variable<String>(loginIdNormalized);
    }
    map['password_hash'] = Variable<String>(passwordHash);
    map['full_name'] = Variable<String>(fullName);
    map['role_id'] = Variable<String>(roleId);
    if (!nullToAbsent || mobileNumber != null) {
      map['mobile_number'] = Variable<String>(mobileNumber);
    }
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    map['account_status'] = Variable<String>(accountStatus);
    map['must_change_password'] = Variable<bool>(mustChangePassword);
    if (!nullToAbsent || createdBy != null) {
      map['created_by'] = Variable<String>(createdBy);
    }
    map['failed_login_attempts'] = Variable<int>(failedLoginAttempts);
    map['preferred_language'] = Variable<String>(preferredLanguage);
    if (!nullToAbsent || lastLoginAt != null) {
      map['last_login_at'] = Variable<DateTime>(lastLoginAt);
    }
    if (!nullToAbsent || passwordChangedAt != null) {
      map['password_changed_at'] = Variable<DateTime>(passwordChangedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  StaffUsersCompanion toCompanion(bool nullToAbsent) {
    return StaffUsersCompanion(
      id: Value(id),
      employeeCode: Value(employeeCode),
      loginId: loginId == null && nullToAbsent
          ? const Value.absent()
          : Value(loginId),
      loginIdNormalized: loginIdNormalized == null && nullToAbsent
          ? const Value.absent()
          : Value(loginIdNormalized),
      passwordHash: Value(passwordHash),
      fullName: Value(fullName),
      roleId: Value(roleId),
      mobileNumber: mobileNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(mobileNumber),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      accountStatus: Value(accountStatus),
      mustChangePassword: Value(mustChangePassword),
      createdBy: createdBy == null && nullToAbsent
          ? const Value.absent()
          : Value(createdBy),
      failedLoginAttempts: Value(failedLoginAttempts),
      preferredLanguage: Value(preferredLanguage),
      lastLoginAt: lastLoginAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastLoginAt),
      passwordChangedAt: passwordChangedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(passwordChangedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StaffUser.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StaffUser(
      id: serializer.fromJson<String>(json['id']),
      employeeCode: serializer.fromJson<String>(json['employeeCode']),
      loginId: serializer.fromJson<String?>(json['loginId']),
      loginIdNormalized: serializer.fromJson<String?>(
        json['loginIdNormalized'],
      ),
      passwordHash: serializer.fromJson<String>(json['passwordHash']),
      fullName: serializer.fromJson<String>(json['fullName']),
      roleId: serializer.fromJson<String>(json['roleId']),
      mobileNumber: serializer.fromJson<String?>(json['mobileNumber']),
      email: serializer.fromJson<String?>(json['email']),
      accountStatus: serializer.fromJson<String>(json['accountStatus']),
      mustChangePassword: serializer.fromJson<bool>(json['mustChangePassword']),
      createdBy: serializer.fromJson<String?>(json['createdBy']),
      failedLoginAttempts: serializer.fromJson<int>(
        json['failedLoginAttempts'],
      ),
      preferredLanguage: serializer.fromJson<String>(json['preferredLanguage']),
      lastLoginAt: serializer.fromJson<DateTime?>(json['lastLoginAt']),
      passwordChangedAt: serializer.fromJson<DateTime?>(
        json['passwordChangedAt'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'employeeCode': serializer.toJson<String>(employeeCode),
      'loginId': serializer.toJson<String?>(loginId),
      'loginIdNormalized': serializer.toJson<String?>(loginIdNormalized),
      'passwordHash': serializer.toJson<String>(passwordHash),
      'fullName': serializer.toJson<String>(fullName),
      'roleId': serializer.toJson<String>(roleId),
      'mobileNumber': serializer.toJson<String?>(mobileNumber),
      'email': serializer.toJson<String?>(email),
      'accountStatus': serializer.toJson<String>(accountStatus),
      'mustChangePassword': serializer.toJson<bool>(mustChangePassword),
      'createdBy': serializer.toJson<String?>(createdBy),
      'failedLoginAttempts': serializer.toJson<int>(failedLoginAttempts),
      'preferredLanguage': serializer.toJson<String>(preferredLanguage),
      'lastLoginAt': serializer.toJson<DateTime?>(lastLoginAt),
      'passwordChangedAt': serializer.toJson<DateTime?>(passwordChangedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  StaffUser copyWith({
    String? id,
    String? employeeCode,
    Value<String?> loginId = const Value.absent(),
    Value<String?> loginIdNormalized = const Value.absent(),
    String? passwordHash,
    String? fullName,
    String? roleId,
    Value<String?> mobileNumber = const Value.absent(),
    Value<String?> email = const Value.absent(),
    String? accountStatus,
    bool? mustChangePassword,
    Value<String?> createdBy = const Value.absent(),
    int? failedLoginAttempts,
    String? preferredLanguage,
    Value<DateTime?> lastLoginAt = const Value.absent(),
    Value<DateTime?> passwordChangedAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => StaffUser(
    id: id ?? this.id,
    employeeCode: employeeCode ?? this.employeeCode,
    loginId: loginId.present ? loginId.value : this.loginId,
    loginIdNormalized: loginIdNormalized.present
        ? loginIdNormalized.value
        : this.loginIdNormalized,
    passwordHash: passwordHash ?? this.passwordHash,
    fullName: fullName ?? this.fullName,
    roleId: roleId ?? this.roleId,
    mobileNumber: mobileNumber.present ? mobileNumber.value : this.mobileNumber,
    email: email.present ? email.value : this.email,
    accountStatus: accountStatus ?? this.accountStatus,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    createdBy: createdBy.present ? createdBy.value : this.createdBy,
    failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
    preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    lastLoginAt: lastLoginAt.present ? lastLoginAt.value : this.lastLoginAt,
    passwordChangedAt: passwordChangedAt.present
        ? passwordChangedAt.value
        : this.passwordChangedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StaffUser copyWithCompanion(StaffUsersCompanion data) {
    return StaffUser(
      id: data.id.present ? data.id.value : this.id,
      employeeCode: data.employeeCode.present
          ? data.employeeCode.value
          : this.employeeCode,
      loginId: data.loginId.present ? data.loginId.value : this.loginId,
      loginIdNormalized: data.loginIdNormalized.present
          ? data.loginIdNormalized.value
          : this.loginIdNormalized,
      passwordHash: data.passwordHash.present
          ? data.passwordHash.value
          : this.passwordHash,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      roleId: data.roleId.present ? data.roleId.value : this.roleId,
      mobileNumber: data.mobileNumber.present
          ? data.mobileNumber.value
          : this.mobileNumber,
      email: data.email.present ? data.email.value : this.email,
      accountStatus: data.accountStatus.present
          ? data.accountStatus.value
          : this.accountStatus,
      mustChangePassword: data.mustChangePassword.present
          ? data.mustChangePassword.value
          : this.mustChangePassword,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      failedLoginAttempts: data.failedLoginAttempts.present
          ? data.failedLoginAttempts.value
          : this.failedLoginAttempts,
      preferredLanguage: data.preferredLanguage.present
          ? data.preferredLanguage.value
          : this.preferredLanguage,
      lastLoginAt: data.lastLoginAt.present
          ? data.lastLoginAt.value
          : this.lastLoginAt,
      passwordChangedAt: data.passwordChangedAt.present
          ? data.passwordChangedAt.value
          : this.passwordChangedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StaffUser(')
          ..write('id: $id, ')
          ..write('employeeCode: $employeeCode, ')
          ..write('loginId: $loginId, ')
          ..write('loginIdNormalized: $loginIdNormalized, ')
          ..write('passwordHash: $passwordHash, ')
          ..write('fullName: $fullName, ')
          ..write('roleId: $roleId, ')
          ..write('mobileNumber: $mobileNumber, ')
          ..write('email: $email, ')
          ..write('accountStatus: $accountStatus, ')
          ..write('mustChangePassword: $mustChangePassword, ')
          ..write('createdBy: $createdBy, ')
          ..write('failedLoginAttempts: $failedLoginAttempts, ')
          ..write('preferredLanguage: $preferredLanguage, ')
          ..write('lastLoginAt: $lastLoginAt, ')
          ..write('passwordChangedAt: $passwordChangedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    employeeCode,
    loginId,
    loginIdNormalized,
    passwordHash,
    fullName,
    roleId,
    mobileNumber,
    email,
    accountStatus,
    mustChangePassword,
    createdBy,
    failedLoginAttempts,
    preferredLanguage,
    lastLoginAt,
    passwordChangedAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StaffUser &&
          other.id == this.id &&
          other.employeeCode == this.employeeCode &&
          other.loginId == this.loginId &&
          other.loginIdNormalized == this.loginIdNormalized &&
          other.passwordHash == this.passwordHash &&
          other.fullName == this.fullName &&
          other.roleId == this.roleId &&
          other.mobileNumber == this.mobileNumber &&
          other.email == this.email &&
          other.accountStatus == this.accountStatus &&
          other.mustChangePassword == this.mustChangePassword &&
          other.createdBy == this.createdBy &&
          other.failedLoginAttempts == this.failedLoginAttempts &&
          other.preferredLanguage == this.preferredLanguage &&
          other.lastLoginAt == this.lastLoginAt &&
          other.passwordChangedAt == this.passwordChangedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class StaffUsersCompanion extends UpdateCompanion<StaffUser> {
  final Value<String> id;
  final Value<String> employeeCode;
  final Value<String?> loginId;
  final Value<String?> loginIdNormalized;
  final Value<String> passwordHash;
  final Value<String> fullName;
  final Value<String> roleId;
  final Value<String?> mobileNumber;
  final Value<String?> email;
  final Value<String> accountStatus;
  final Value<bool> mustChangePassword;
  final Value<String?> createdBy;
  final Value<int> failedLoginAttempts;
  final Value<String> preferredLanguage;
  final Value<DateTime?> lastLoginAt;
  final Value<DateTime?> passwordChangedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const StaffUsersCompanion({
    this.id = const Value.absent(),
    this.employeeCode = const Value.absent(),
    this.loginId = const Value.absent(),
    this.loginIdNormalized = const Value.absent(),
    this.passwordHash = const Value.absent(),
    this.fullName = const Value.absent(),
    this.roleId = const Value.absent(),
    this.mobileNumber = const Value.absent(),
    this.email = const Value.absent(),
    this.accountStatus = const Value.absent(),
    this.mustChangePassword = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.failedLoginAttempts = const Value.absent(),
    this.preferredLanguage = const Value.absent(),
    this.lastLoginAt = const Value.absent(),
    this.passwordChangedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StaffUsersCompanion.insert({
    required String id,
    required String employeeCode,
    this.loginId = const Value.absent(),
    this.loginIdNormalized = const Value.absent(),
    required String passwordHash,
    required String fullName,
    required String roleId,
    this.mobileNumber = const Value.absent(),
    this.email = const Value.absent(),
    this.accountStatus = const Value.absent(),
    this.mustChangePassword = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.failedLoginAttempts = const Value.absent(),
    this.preferredLanguage = const Value.absent(),
    this.lastLoginAt = const Value.absent(),
    this.passwordChangedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       employeeCode = Value(employeeCode),
       passwordHash = Value(passwordHash),
       fullName = Value(fullName),
       roleId = Value(roleId);
  static Insertable<StaffUser> custom({
    Expression<String>? id,
    Expression<String>? employeeCode,
    Expression<String>? loginId,
    Expression<String>? loginIdNormalized,
    Expression<String>? passwordHash,
    Expression<String>? fullName,
    Expression<String>? roleId,
    Expression<String>? mobileNumber,
    Expression<String>? email,
    Expression<String>? accountStatus,
    Expression<bool>? mustChangePassword,
    Expression<String>? createdBy,
    Expression<int>? failedLoginAttempts,
    Expression<String>? preferredLanguage,
    Expression<DateTime>? lastLoginAt,
    Expression<DateTime>? passwordChangedAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (employeeCode != null) 'employee_code': employeeCode,
      if (loginId != null) 'login_id': loginId,
      if (loginIdNormalized != null) 'login_id_normalized': loginIdNormalized,
      if (passwordHash != null) 'password_hash': passwordHash,
      if (fullName != null) 'full_name': fullName,
      if (roleId != null) 'role_id': roleId,
      if (mobileNumber != null) 'mobile_number': mobileNumber,
      if (email != null) 'email': email,
      if (accountStatus != null) 'account_status': accountStatus,
      if (mustChangePassword != null)
        'must_change_password': mustChangePassword,
      if (createdBy != null) 'created_by': createdBy,
      if (failedLoginAttempts != null)
        'failed_login_attempts': failedLoginAttempts,
      if (preferredLanguage != null) 'preferred_language': preferredLanguage,
      if (lastLoginAt != null) 'last_login_at': lastLoginAt,
      if (passwordChangedAt != null) 'password_changed_at': passwordChangedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StaffUsersCompanion copyWith({
    Value<String>? id,
    Value<String>? employeeCode,
    Value<String?>? loginId,
    Value<String?>? loginIdNormalized,
    Value<String>? passwordHash,
    Value<String>? fullName,
    Value<String>? roleId,
    Value<String?>? mobileNumber,
    Value<String?>? email,
    Value<String>? accountStatus,
    Value<bool>? mustChangePassword,
    Value<String?>? createdBy,
    Value<int>? failedLoginAttempts,
    Value<String>? preferredLanguage,
    Value<DateTime?>? lastLoginAt,
    Value<DateTime?>? passwordChangedAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return StaffUsersCompanion(
      id: id ?? this.id,
      employeeCode: employeeCode ?? this.employeeCode,
      loginId: loginId ?? this.loginId,
      loginIdNormalized: loginIdNormalized ?? this.loginIdNormalized,
      passwordHash: passwordHash ?? this.passwordHash,
      fullName: fullName ?? this.fullName,
      roleId: roleId ?? this.roleId,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      accountStatus: accountStatus ?? this.accountStatus,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      createdBy: createdBy ?? this.createdBy,
      failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      passwordChangedAt: passwordChangedAt ?? this.passwordChangedAt,
      createdAt: createdAt ?? this.createdAt,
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
    if (employeeCode.present) {
      map['employee_code'] = Variable<String>(employeeCode.value);
    }
    if (loginId.present) {
      map['login_id'] = Variable<String>(loginId.value);
    }
    if (loginIdNormalized.present) {
      map['login_id_normalized'] = Variable<String>(loginIdNormalized.value);
    }
    if (passwordHash.present) {
      map['password_hash'] = Variable<String>(passwordHash.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (roleId.present) {
      map['role_id'] = Variable<String>(roleId.value);
    }
    if (mobileNumber.present) {
      map['mobile_number'] = Variable<String>(mobileNumber.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (accountStatus.present) {
      map['account_status'] = Variable<String>(accountStatus.value);
    }
    if (mustChangePassword.present) {
      map['must_change_password'] = Variable<bool>(mustChangePassword.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (failedLoginAttempts.present) {
      map['failed_login_attempts'] = Variable<int>(failedLoginAttempts.value);
    }
    if (preferredLanguage.present) {
      map['preferred_language'] = Variable<String>(preferredLanguage.value);
    }
    if (lastLoginAt.present) {
      map['last_login_at'] = Variable<DateTime>(lastLoginAt.value);
    }
    if (passwordChangedAt.present) {
      map['password_changed_at'] = Variable<DateTime>(passwordChangedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('StaffUsersCompanion(')
          ..write('id: $id, ')
          ..write('employeeCode: $employeeCode, ')
          ..write('loginId: $loginId, ')
          ..write('loginIdNormalized: $loginIdNormalized, ')
          ..write('passwordHash: $passwordHash, ')
          ..write('fullName: $fullName, ')
          ..write('roleId: $roleId, ')
          ..write('mobileNumber: $mobileNumber, ')
          ..write('email: $email, ')
          ..write('accountStatus: $accountStatus, ')
          ..write('mustChangePassword: $mustChangePassword, ')
          ..write('createdBy: $createdBy, ')
          ..write('failedLoginAttempts: $failedLoginAttempts, ')
          ..write('preferredLanguage: $preferredLanguage, ')
          ..write('lastLoginAt: $lastLoginAt, ')
          ..write('passwordChangedAt: $passwordChangedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserSessionsTable extends UserSessions
    with TableInfo<$UserSessionsTable, UserSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES staff_users (id)',
    ),
  );
  static const VerificationMeta _sessionTokenHashMeta = const VerificationMeta(
    'sessionTokenHash',
  );
  @override
  late final GeneratedColumn<String> sessionTokenHash = GeneratedColumn<String>(
    'session_token_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _deviceIdentifierMeta = const VerificationMeta(
    'deviceIdentifier',
  );
  @override
  late final GeneratedColumn<String> deviceIdentifier = GeneratedColumn<String>(
    'device_identifier',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceNameMeta = const VerificationMeta(
    'deviceName',
  );
  @override
  late final GeneratedColumn<String> deviceName = GeneratedColumn<String>(
    'device_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastActivityAtMeta = const VerificationMeta(
    'lastActivityAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastActivityAt =
      GeneratedColumn<DateTime>(
        'last_activity_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _revokedAtMeta = const VerificationMeta(
    'revokedAt',
  );
  @override
  late final GeneratedColumn<DateTime> revokedAt = GeneratedColumn<DateTime>(
    'revoked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revokedReasonMeta = const VerificationMeta(
    'revokedReason',
  );
  @override
  late final GeneratedColumn<String> revokedReason = GeneratedColumn<String>(
    'revoked_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    sessionTokenHash,
    deviceIdentifier,
    deviceName,
    createdAt,
    lastActivityAt,
    expiresAt,
    isActive,
    revokedAt,
    revokedReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('session_token_hash')) {
      context.handle(
        _sessionTokenHashMeta,
        sessionTokenHash.isAcceptableOrUnknown(
          data['session_token_hash']!,
          _sessionTokenHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionTokenHashMeta);
    }
    if (data.containsKey('device_identifier')) {
      context.handle(
        _deviceIdentifierMeta,
        deviceIdentifier.isAcceptableOrUnknown(
          data['device_identifier']!,
          _deviceIdentifierMeta,
        ),
      );
    }
    if (data.containsKey('device_name')) {
      context.handle(
        _deviceNameMeta,
        deviceName.isAcceptableOrUnknown(data['device_name']!, _deviceNameMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('last_activity_at')) {
      context.handle(
        _lastActivityAtMeta,
        lastActivityAt.isAcceptableOrUnknown(
          data['last_activity_at']!,
          _lastActivityAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastActivityAtMeta);
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    } else if (isInserting) {
      context.missing(_expiresAtMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('revoked_at')) {
      context.handle(
        _revokedAtMeta,
        revokedAt.isAcceptableOrUnknown(data['revoked_at']!, _revokedAtMeta),
      );
    }
    if (data.containsKey('revoked_reason')) {
      context.handle(
        _revokedReasonMeta,
        revokedReason.isAcceptableOrUnknown(
          data['revoked_reason']!,
          _revokedReasonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      sessionTokenHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_token_hash'],
      )!,
      deviceIdentifier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_identifier'],
      ),
      deviceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      lastActivityAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_activity_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      revokedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}revoked_at'],
      ),
      revokedReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revoked_reason'],
      ),
    );
  }

  @override
  $UserSessionsTable createAlias(String alias) {
    return $UserSessionsTable(attachedDatabase, alias);
  }
}

class UserSession extends DataClass implements Insertable<UserSession> {
  final String id;
  final String userId;
  final String sessionTokenHash;
  final String? deviceIdentifier;
  final String? deviceName;
  final DateTime createdAt;
  final DateTime lastActivityAt;
  final DateTime expiresAt;
  final bool isActive;
  final DateTime? revokedAt;
  final String? revokedReason;
  const UserSession({
    required this.id,
    required this.userId,
    required this.sessionTokenHash,
    this.deviceIdentifier,
    this.deviceName,
    required this.createdAt,
    required this.lastActivityAt,
    required this.expiresAt,
    required this.isActive,
    this.revokedAt,
    this.revokedReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['session_token_hash'] = Variable<String>(sessionTokenHash);
    if (!nullToAbsent || deviceIdentifier != null) {
      map['device_identifier'] = Variable<String>(deviceIdentifier);
    }
    if (!nullToAbsent || deviceName != null) {
      map['device_name'] = Variable<String>(deviceName);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['last_activity_at'] = Variable<DateTime>(lastActivityAt);
    map['expires_at'] = Variable<DateTime>(expiresAt);
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || revokedAt != null) {
      map['revoked_at'] = Variable<DateTime>(revokedAt);
    }
    if (!nullToAbsent || revokedReason != null) {
      map['revoked_reason'] = Variable<String>(revokedReason);
    }
    return map;
  }

  UserSessionsCompanion toCompanion(bool nullToAbsent) {
    return UserSessionsCompanion(
      id: Value(id),
      userId: Value(userId),
      sessionTokenHash: Value(sessionTokenHash),
      deviceIdentifier: deviceIdentifier == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceIdentifier),
      deviceName: deviceName == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceName),
      createdAt: Value(createdAt),
      lastActivityAt: Value(lastActivityAt),
      expiresAt: Value(expiresAt),
      isActive: Value(isActive),
      revokedAt: revokedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(revokedAt),
      revokedReason: revokedReason == null && nullToAbsent
          ? const Value.absent()
          : Value(revokedReason),
    );
  }

  factory UserSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserSession(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      sessionTokenHash: serializer.fromJson<String>(json['sessionTokenHash']),
      deviceIdentifier: serializer.fromJson<String?>(json['deviceIdentifier']),
      deviceName: serializer.fromJson<String?>(json['deviceName']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      lastActivityAt: serializer.fromJson<DateTime>(json['lastActivityAt']),
      expiresAt: serializer.fromJson<DateTime>(json['expiresAt']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      revokedAt: serializer.fromJson<DateTime?>(json['revokedAt']),
      revokedReason: serializer.fromJson<String?>(json['revokedReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'sessionTokenHash': serializer.toJson<String>(sessionTokenHash),
      'deviceIdentifier': serializer.toJson<String?>(deviceIdentifier),
      'deviceName': serializer.toJson<String?>(deviceName),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'lastActivityAt': serializer.toJson<DateTime>(lastActivityAt),
      'expiresAt': serializer.toJson<DateTime>(expiresAt),
      'isActive': serializer.toJson<bool>(isActive),
      'revokedAt': serializer.toJson<DateTime?>(revokedAt),
      'revokedReason': serializer.toJson<String?>(revokedReason),
    };
  }

  UserSession copyWith({
    String? id,
    String? userId,
    String? sessionTokenHash,
    Value<String?> deviceIdentifier = const Value.absent(),
    Value<String?> deviceName = const Value.absent(),
    DateTime? createdAt,
    DateTime? lastActivityAt,
    DateTime? expiresAt,
    bool? isActive,
    Value<DateTime?> revokedAt = const Value.absent(),
    Value<String?> revokedReason = const Value.absent(),
  }) => UserSession(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    sessionTokenHash: sessionTokenHash ?? this.sessionTokenHash,
    deviceIdentifier: deviceIdentifier.present
        ? deviceIdentifier.value
        : this.deviceIdentifier,
    deviceName: deviceName.present ? deviceName.value : this.deviceName,
    createdAt: createdAt ?? this.createdAt,
    lastActivityAt: lastActivityAt ?? this.lastActivityAt,
    expiresAt: expiresAt ?? this.expiresAt,
    isActive: isActive ?? this.isActive,
    revokedAt: revokedAt.present ? revokedAt.value : this.revokedAt,
    revokedReason: revokedReason.present
        ? revokedReason.value
        : this.revokedReason,
  );
  UserSession copyWithCompanion(UserSessionsCompanion data) {
    return UserSession(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      sessionTokenHash: data.sessionTokenHash.present
          ? data.sessionTokenHash.value
          : this.sessionTokenHash,
      deviceIdentifier: data.deviceIdentifier.present
          ? data.deviceIdentifier.value
          : this.deviceIdentifier,
      deviceName: data.deviceName.present
          ? data.deviceName.value
          : this.deviceName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastActivityAt: data.lastActivityAt.present
          ? data.lastActivityAt.value
          : this.lastActivityAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      revokedAt: data.revokedAt.present ? data.revokedAt.value : this.revokedAt,
      revokedReason: data.revokedReason.present
          ? data.revokedReason.value
          : this.revokedReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserSession(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('sessionTokenHash: $sessionTokenHash, ')
          ..write('deviceIdentifier: $deviceIdentifier, ')
          ..write('deviceName: $deviceName, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastActivityAt: $lastActivityAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('isActive: $isActive, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('revokedReason: $revokedReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    sessionTokenHash,
    deviceIdentifier,
    deviceName,
    createdAt,
    lastActivityAt,
    expiresAt,
    isActive,
    revokedAt,
    revokedReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserSession &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.sessionTokenHash == this.sessionTokenHash &&
          other.deviceIdentifier == this.deviceIdentifier &&
          other.deviceName == this.deviceName &&
          other.createdAt == this.createdAt &&
          other.lastActivityAt == this.lastActivityAt &&
          other.expiresAt == this.expiresAt &&
          other.isActive == this.isActive &&
          other.revokedAt == this.revokedAt &&
          other.revokedReason == this.revokedReason);
}

class UserSessionsCompanion extends UpdateCompanion<UserSession> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> sessionTokenHash;
  final Value<String?> deviceIdentifier;
  final Value<String?> deviceName;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastActivityAt;
  final Value<DateTime> expiresAt;
  final Value<bool> isActive;
  final Value<DateTime?> revokedAt;
  final Value<String?> revokedReason;
  final Value<int> rowid;
  const UserSessionsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.sessionTokenHash = const Value.absent(),
    this.deviceIdentifier = const Value.absent(),
    this.deviceName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastActivityAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.isActive = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.revokedReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserSessionsCompanion.insert({
    required String id,
    required String userId,
    required String sessionTokenHash,
    this.deviceIdentifier = const Value.absent(),
    this.deviceName = const Value.absent(),
    required DateTime createdAt,
    required DateTime lastActivityAt,
    required DateTime expiresAt,
    this.isActive = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.revokedReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       sessionTokenHash = Value(sessionTokenHash),
       createdAt = Value(createdAt),
       lastActivityAt = Value(lastActivityAt),
       expiresAt = Value(expiresAt);
  static Insertable<UserSession> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? sessionTokenHash,
    Expression<String>? deviceIdentifier,
    Expression<String>? deviceName,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastActivityAt,
    Expression<DateTime>? expiresAt,
    Expression<bool>? isActive,
    Expression<DateTime>? revokedAt,
    Expression<String>? revokedReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (sessionTokenHash != null) 'session_token_hash': sessionTokenHash,
      if (deviceIdentifier != null) 'device_identifier': deviceIdentifier,
      if (deviceName != null) 'device_name': deviceName,
      if (createdAt != null) 'created_at': createdAt,
      if (lastActivityAt != null) 'last_activity_at': lastActivityAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (isActive != null) 'is_active': isActive,
      if (revokedAt != null) 'revoked_at': revokedAt,
      if (revokedReason != null) 'revoked_reason': revokedReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? sessionTokenHash,
    Value<String?>? deviceIdentifier,
    Value<String?>? deviceName,
    Value<DateTime>? createdAt,
    Value<DateTime>? lastActivityAt,
    Value<DateTime>? expiresAt,
    Value<bool>? isActive,
    Value<DateTime?>? revokedAt,
    Value<String?>? revokedReason,
    Value<int>? rowid,
  }) {
    return UserSessionsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      sessionTokenHash: sessionTokenHash ?? this.sessionTokenHash,
      deviceIdentifier: deviceIdentifier ?? this.deviceIdentifier,
      deviceName: deviceName ?? this.deviceName,
      createdAt: createdAt ?? this.createdAt,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isActive: isActive ?? this.isActive,
      revokedAt: revokedAt ?? this.revokedAt,
      revokedReason: revokedReason ?? this.revokedReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (sessionTokenHash.present) {
      map['session_token_hash'] = Variable<String>(sessionTokenHash.value);
    }
    if (deviceIdentifier.present) {
      map['device_identifier'] = Variable<String>(deviceIdentifier.value);
    }
    if (deviceName.present) {
      map['device_name'] = Variable<String>(deviceName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastActivityAt.present) {
      map['last_activity_at'] = Variable<DateTime>(lastActivityAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (revokedAt.present) {
      map['revoked_at'] = Variable<DateTime>(revokedAt.value);
    }
    if (revokedReason.present) {
      map['revoked_reason'] = Variable<String>(revokedReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserSessionsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('sessionTokenHash: $sessionTokenHash, ')
          ..write('deviceIdentifier: $deviceIdentifier, ')
          ..write('deviceName: $deviceName, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastActivityAt: $lastActivityAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('isActive: $isActive, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('revokedReason: $revokedReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LoginAttemptsTable extends LoginAttempts
    with TableInfo<$LoginAttemptsTable, LoginAttempt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LoginAttemptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enteredLoginIdMeta = const VerificationMeta(
    'enteredLoginId',
  );
  @override
  late final GeneratedColumn<String> enteredLoginId = GeneratedColumn<String>(
    'entered_login_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normalizedLoginIdMeta = const VerificationMeta(
    'normalizedLoginId',
  );
  @override
  late final GeneratedColumn<String> normalizedLoginId =
      GeneratedColumn<String>(
        'normalized_login_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES staff_users (id)',
    ),
  );
  static const VerificationMeta _attemptStatusMeta = const VerificationMeta(
    'attemptStatus',
  );
  @override
  late final GeneratedColumn<String> attemptStatus = GeneratedColumn<String>(
    'attempt_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _failureReasonMeta = const VerificationMeta(
    'failureReason',
  );
  @override
  late final GeneratedColumn<String> failureReason = GeneratedColumn<String>(
    'failure_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceIdentifierMeta = const VerificationMeta(
    'deviceIdentifier',
  );
  @override
  late final GeneratedColumn<String> deviceIdentifier = GeneratedColumn<String>(
    'device_identifier',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attemptedAtMeta = const VerificationMeta(
    'attemptedAt',
  );
  @override
  late final GeneratedColumn<DateTime> attemptedAt = GeneratedColumn<DateTime>(
    'attempted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    enteredLoginId,
    normalizedLoginId,
    userId,
    attemptStatus,
    failureReason,
    deviceIdentifier,
    attemptedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'login_attempts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LoginAttempt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entered_login_id')) {
      context.handle(
        _enteredLoginIdMeta,
        enteredLoginId.isAcceptableOrUnknown(
          data['entered_login_id']!,
          _enteredLoginIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_enteredLoginIdMeta);
    }
    if (data.containsKey('normalized_login_id')) {
      context.handle(
        _normalizedLoginIdMeta,
        normalizedLoginId.isAcceptableOrUnknown(
          data['normalized_login_id']!,
          _normalizedLoginIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_normalizedLoginIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('attempt_status')) {
      context.handle(
        _attemptStatusMeta,
        attemptStatus.isAcceptableOrUnknown(
          data['attempt_status']!,
          _attemptStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attemptStatusMeta);
    }
    if (data.containsKey('failure_reason')) {
      context.handle(
        _failureReasonMeta,
        failureReason.isAcceptableOrUnknown(
          data['failure_reason']!,
          _failureReasonMeta,
        ),
      );
    }
    if (data.containsKey('device_identifier')) {
      context.handle(
        _deviceIdentifierMeta,
        deviceIdentifier.isAcceptableOrUnknown(
          data['device_identifier']!,
          _deviceIdentifierMeta,
        ),
      );
    }
    if (data.containsKey('attempted_at')) {
      context.handle(
        _attemptedAtMeta,
        attemptedAt.isAcceptableOrUnknown(
          data['attempted_at']!,
          _attemptedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attemptedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LoginAttempt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LoginAttempt(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      enteredLoginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entered_login_id'],
      )!,
      normalizedLoginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_login_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      attemptStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt_status'],
      )!,
      failureReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure_reason'],
      ),
      deviceIdentifier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_identifier'],
      ),
      attemptedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}attempted_at'],
      )!,
    );
  }

  @override
  $LoginAttemptsTable createAlias(String alias) {
    return $LoginAttemptsTable(attachedDatabase, alias);
  }
}

class LoginAttempt extends DataClass implements Insertable<LoginAttempt> {
  final String id;
  final String enteredLoginId;
  final String normalizedLoginId;
  final String? userId;
  final String attemptStatus;
  final String? failureReason;
  final String? deviceIdentifier;
  final DateTime attemptedAt;
  const LoginAttempt({
    required this.id,
    required this.enteredLoginId,
    required this.normalizedLoginId,
    this.userId,
    required this.attemptStatus,
    this.failureReason,
    this.deviceIdentifier,
    required this.attemptedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entered_login_id'] = Variable<String>(enteredLoginId);
    map['normalized_login_id'] = Variable<String>(normalizedLoginId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['attempt_status'] = Variable<String>(attemptStatus);
    if (!nullToAbsent || failureReason != null) {
      map['failure_reason'] = Variable<String>(failureReason);
    }
    if (!nullToAbsent || deviceIdentifier != null) {
      map['device_identifier'] = Variable<String>(deviceIdentifier);
    }
    map['attempted_at'] = Variable<DateTime>(attemptedAt);
    return map;
  }

  LoginAttemptsCompanion toCompanion(bool nullToAbsent) {
    return LoginAttemptsCompanion(
      id: Value(id),
      enteredLoginId: Value(enteredLoginId),
      normalizedLoginId: Value(normalizedLoginId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      attemptStatus: Value(attemptStatus),
      failureReason: failureReason == null && nullToAbsent
          ? const Value.absent()
          : Value(failureReason),
      deviceIdentifier: deviceIdentifier == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceIdentifier),
      attemptedAt: Value(attemptedAt),
    );
  }

  factory LoginAttempt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LoginAttempt(
      id: serializer.fromJson<String>(json['id']),
      enteredLoginId: serializer.fromJson<String>(json['enteredLoginId']),
      normalizedLoginId: serializer.fromJson<String>(json['normalizedLoginId']),
      userId: serializer.fromJson<String?>(json['userId']),
      attemptStatus: serializer.fromJson<String>(json['attemptStatus']),
      failureReason: serializer.fromJson<String?>(json['failureReason']),
      deviceIdentifier: serializer.fromJson<String?>(json['deviceIdentifier']),
      attemptedAt: serializer.fromJson<DateTime>(json['attemptedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'enteredLoginId': serializer.toJson<String>(enteredLoginId),
      'normalizedLoginId': serializer.toJson<String>(normalizedLoginId),
      'userId': serializer.toJson<String?>(userId),
      'attemptStatus': serializer.toJson<String>(attemptStatus),
      'failureReason': serializer.toJson<String?>(failureReason),
      'deviceIdentifier': serializer.toJson<String?>(deviceIdentifier),
      'attemptedAt': serializer.toJson<DateTime>(attemptedAt),
    };
  }

  LoginAttempt copyWith({
    String? id,
    String? enteredLoginId,
    String? normalizedLoginId,
    Value<String?> userId = const Value.absent(),
    String? attemptStatus,
    Value<String?> failureReason = const Value.absent(),
    Value<String?> deviceIdentifier = const Value.absent(),
    DateTime? attemptedAt,
  }) => LoginAttempt(
    id: id ?? this.id,
    enteredLoginId: enteredLoginId ?? this.enteredLoginId,
    normalizedLoginId: normalizedLoginId ?? this.normalizedLoginId,
    userId: userId.present ? userId.value : this.userId,
    attemptStatus: attemptStatus ?? this.attemptStatus,
    failureReason: failureReason.present
        ? failureReason.value
        : this.failureReason,
    deviceIdentifier: deviceIdentifier.present
        ? deviceIdentifier.value
        : this.deviceIdentifier,
    attemptedAt: attemptedAt ?? this.attemptedAt,
  );
  LoginAttempt copyWithCompanion(LoginAttemptsCompanion data) {
    return LoginAttempt(
      id: data.id.present ? data.id.value : this.id,
      enteredLoginId: data.enteredLoginId.present
          ? data.enteredLoginId.value
          : this.enteredLoginId,
      normalizedLoginId: data.normalizedLoginId.present
          ? data.normalizedLoginId.value
          : this.normalizedLoginId,
      userId: data.userId.present ? data.userId.value : this.userId,
      attemptStatus: data.attemptStatus.present
          ? data.attemptStatus.value
          : this.attemptStatus,
      failureReason: data.failureReason.present
          ? data.failureReason.value
          : this.failureReason,
      deviceIdentifier: data.deviceIdentifier.present
          ? data.deviceIdentifier.value
          : this.deviceIdentifier,
      attemptedAt: data.attemptedAt.present
          ? data.attemptedAt.value
          : this.attemptedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LoginAttempt(')
          ..write('id: $id, ')
          ..write('enteredLoginId: $enteredLoginId, ')
          ..write('normalizedLoginId: $normalizedLoginId, ')
          ..write('userId: $userId, ')
          ..write('attemptStatus: $attemptStatus, ')
          ..write('failureReason: $failureReason, ')
          ..write('deviceIdentifier: $deviceIdentifier, ')
          ..write('attemptedAt: $attemptedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    enteredLoginId,
    normalizedLoginId,
    userId,
    attemptStatus,
    failureReason,
    deviceIdentifier,
    attemptedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LoginAttempt &&
          other.id == this.id &&
          other.enteredLoginId == this.enteredLoginId &&
          other.normalizedLoginId == this.normalizedLoginId &&
          other.userId == this.userId &&
          other.attemptStatus == this.attemptStatus &&
          other.failureReason == this.failureReason &&
          other.deviceIdentifier == this.deviceIdentifier &&
          other.attemptedAt == this.attemptedAt);
}

class LoginAttemptsCompanion extends UpdateCompanion<LoginAttempt> {
  final Value<String> id;
  final Value<String> enteredLoginId;
  final Value<String> normalizedLoginId;
  final Value<String?> userId;
  final Value<String> attemptStatus;
  final Value<String?> failureReason;
  final Value<String?> deviceIdentifier;
  final Value<DateTime> attemptedAt;
  final Value<int> rowid;
  const LoginAttemptsCompanion({
    this.id = const Value.absent(),
    this.enteredLoginId = const Value.absent(),
    this.normalizedLoginId = const Value.absent(),
    this.userId = const Value.absent(),
    this.attemptStatus = const Value.absent(),
    this.failureReason = const Value.absent(),
    this.deviceIdentifier = const Value.absent(),
    this.attemptedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LoginAttemptsCompanion.insert({
    required String id,
    required String enteredLoginId,
    required String normalizedLoginId,
    this.userId = const Value.absent(),
    required String attemptStatus,
    this.failureReason = const Value.absent(),
    this.deviceIdentifier = const Value.absent(),
    required DateTime attemptedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       enteredLoginId = Value(enteredLoginId),
       normalizedLoginId = Value(normalizedLoginId),
       attemptStatus = Value(attemptStatus),
       attemptedAt = Value(attemptedAt);
  static Insertable<LoginAttempt> custom({
    Expression<String>? id,
    Expression<String>? enteredLoginId,
    Expression<String>? normalizedLoginId,
    Expression<String>? userId,
    Expression<String>? attemptStatus,
    Expression<String>? failureReason,
    Expression<String>? deviceIdentifier,
    Expression<DateTime>? attemptedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (enteredLoginId != null) 'entered_login_id': enteredLoginId,
      if (normalizedLoginId != null) 'normalized_login_id': normalizedLoginId,
      if (userId != null) 'user_id': userId,
      if (attemptStatus != null) 'attempt_status': attemptStatus,
      if (failureReason != null) 'failure_reason': failureReason,
      if (deviceIdentifier != null) 'device_identifier': deviceIdentifier,
      if (attemptedAt != null) 'attempted_at': attemptedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LoginAttemptsCompanion copyWith({
    Value<String>? id,
    Value<String>? enteredLoginId,
    Value<String>? normalizedLoginId,
    Value<String?>? userId,
    Value<String>? attemptStatus,
    Value<String?>? failureReason,
    Value<String?>? deviceIdentifier,
    Value<DateTime>? attemptedAt,
    Value<int>? rowid,
  }) {
    return LoginAttemptsCompanion(
      id: id ?? this.id,
      enteredLoginId: enteredLoginId ?? this.enteredLoginId,
      normalizedLoginId: normalizedLoginId ?? this.normalizedLoginId,
      userId: userId ?? this.userId,
      attemptStatus: attemptStatus ?? this.attemptStatus,
      failureReason: failureReason ?? this.failureReason,
      deviceIdentifier: deviceIdentifier ?? this.deviceIdentifier,
      attemptedAt: attemptedAt ?? this.attemptedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (enteredLoginId.present) {
      map['entered_login_id'] = Variable<String>(enteredLoginId.value);
    }
    if (normalizedLoginId.present) {
      map['normalized_login_id'] = Variable<String>(normalizedLoginId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (attemptStatus.present) {
      map['attempt_status'] = Variable<String>(attemptStatus.value);
    }
    if (failureReason.present) {
      map['failure_reason'] = Variable<String>(failureReason.value);
    }
    if (deviceIdentifier.present) {
      map['device_identifier'] = Variable<String>(deviceIdentifier.value);
    }
    if (attemptedAt.present) {
      map['attempted_at'] = Variable<DateTime>(attemptedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LoginAttemptsCompanion(')
          ..write('id: $id, ')
          ..write('enteredLoginId: $enteredLoginId, ')
          ..write('normalizedLoginId: $normalizedLoginId, ')
          ..write('userId: $userId, ')
          ..write('attemptStatus: $attemptStatus, ')
          ..write('failureReason: $failureReason, ')
          ..write('deviceIdentifier: $deviceIdentifier, ')
          ..write('attemptedAt: $attemptedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserSecuritySettingsTable extends UserSecuritySettings
    with TableInfo<$UserSecuritySettingsTable, UserSecuritySetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserSecuritySettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES staff_users (id)',
    ),
  );
  static const VerificationMeta _failedAttemptCountMeta =
      const VerificationMeta('failedAttemptCount');
  @override
  late final GeneratedColumn<int> failedAttemptCount = GeneratedColumn<int>(
    'failed_attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lockedUntilMeta = const VerificationMeta(
    'lockedUntil',
  );
  @override
  late final GeneratedColumn<DateTime> lockedUntil = GeneratedColumn<DateTime>(
    'locked_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastLoginAtMeta = const VerificationMeta(
    'lastLoginAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastLoginAt = GeneratedColumn<DateTime>(
    'last_login_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _passwordChangedAtMeta = const VerificationMeta(
    'passwordChangedAt',
  );
  @override
  late final GeneratedColumn<DateTime> passwordChangedAt =
      GeneratedColumn<DateTime>(
        'password_changed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _passwordResetAtMeta = const VerificationMeta(
    'passwordResetAt',
  );
  @override
  late final GeneratedColumn<DateTime> passwordResetAt =
      GeneratedColumn<DateTime>(
        'password_reset_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    failedAttemptCount,
    lockedUntil,
    lastLoginAt,
    passwordChangedAt,
    passwordResetAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_security_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserSecuritySetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('failed_attempt_count')) {
      context.handle(
        _failedAttemptCountMeta,
        failedAttemptCount.isAcceptableOrUnknown(
          data['failed_attempt_count']!,
          _failedAttemptCountMeta,
        ),
      );
    }
    if (data.containsKey('locked_until')) {
      context.handle(
        _lockedUntilMeta,
        lockedUntil.isAcceptableOrUnknown(
          data['locked_until']!,
          _lockedUntilMeta,
        ),
      );
    }
    if (data.containsKey('last_login_at')) {
      context.handle(
        _lastLoginAtMeta,
        lastLoginAt.isAcceptableOrUnknown(
          data['last_login_at']!,
          _lastLoginAtMeta,
        ),
      );
    }
    if (data.containsKey('password_changed_at')) {
      context.handle(
        _passwordChangedAtMeta,
        passwordChangedAt.isAcceptableOrUnknown(
          data['password_changed_at']!,
          _passwordChangedAtMeta,
        ),
      );
    }
    if (data.containsKey('password_reset_at')) {
      context.handle(
        _passwordResetAtMeta,
        passwordResetAt.isAcceptableOrUnknown(
          data['password_reset_at']!,
          _passwordResetAtMeta,
        ),
      );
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserSecuritySetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserSecuritySetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      failedAttemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_attempt_count'],
      )!,
      lockedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}locked_until'],
      ),
      lastLoginAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_login_at'],
      ),
      passwordChangedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}password_changed_at'],
      ),
      passwordResetAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}password_reset_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $UserSecuritySettingsTable createAlias(String alias) {
    return $UserSecuritySettingsTable(attachedDatabase, alias);
  }
}

class UserSecuritySetting extends DataClass
    implements Insertable<UserSecuritySetting> {
  final String id;
  final String userId;
  final int failedAttemptCount;
  final DateTime? lockedUntil;
  final DateTime? lastLoginAt;
  final DateTime? passwordChangedAt;
  final DateTime? passwordResetAt;
  final DateTime updatedAt;
  const UserSecuritySetting({
    required this.id,
    required this.userId,
    required this.failedAttemptCount,
    this.lockedUntil,
    this.lastLoginAt,
    this.passwordChangedAt,
    this.passwordResetAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['failed_attempt_count'] = Variable<int>(failedAttemptCount);
    if (!nullToAbsent || lockedUntil != null) {
      map['locked_until'] = Variable<DateTime>(lockedUntil);
    }
    if (!nullToAbsent || lastLoginAt != null) {
      map['last_login_at'] = Variable<DateTime>(lastLoginAt);
    }
    if (!nullToAbsent || passwordChangedAt != null) {
      map['password_changed_at'] = Variable<DateTime>(passwordChangedAt);
    }
    if (!nullToAbsent || passwordResetAt != null) {
      map['password_reset_at'] = Variable<DateTime>(passwordResetAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserSecuritySettingsCompanion toCompanion(bool nullToAbsent) {
    return UserSecuritySettingsCompanion(
      id: Value(id),
      userId: Value(userId),
      failedAttemptCount: Value(failedAttemptCount),
      lockedUntil: lockedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(lockedUntil),
      lastLoginAt: lastLoginAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastLoginAt),
      passwordChangedAt: passwordChangedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(passwordChangedAt),
      passwordResetAt: passwordResetAt == null && nullToAbsent
          ? const Value.absent()
          : Value(passwordResetAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserSecuritySetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserSecuritySetting(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      failedAttemptCount: serializer.fromJson<int>(json['failedAttemptCount']),
      lockedUntil: serializer.fromJson<DateTime?>(json['lockedUntil']),
      lastLoginAt: serializer.fromJson<DateTime?>(json['lastLoginAt']),
      passwordChangedAt: serializer.fromJson<DateTime?>(
        json['passwordChangedAt'],
      ),
      passwordResetAt: serializer.fromJson<DateTime?>(json['passwordResetAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'failedAttemptCount': serializer.toJson<int>(failedAttemptCount),
      'lockedUntil': serializer.toJson<DateTime?>(lockedUntil),
      'lastLoginAt': serializer.toJson<DateTime?>(lastLoginAt),
      'passwordChangedAt': serializer.toJson<DateTime?>(passwordChangedAt),
      'passwordResetAt': serializer.toJson<DateTime?>(passwordResetAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserSecuritySetting copyWith({
    String? id,
    String? userId,
    int? failedAttemptCount,
    Value<DateTime?> lockedUntil = const Value.absent(),
    Value<DateTime?> lastLoginAt = const Value.absent(),
    Value<DateTime?> passwordChangedAt = const Value.absent(),
    Value<DateTime?> passwordResetAt = const Value.absent(),
    DateTime? updatedAt,
  }) => UserSecuritySetting(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    failedAttemptCount: failedAttemptCount ?? this.failedAttemptCount,
    lockedUntil: lockedUntil.present ? lockedUntil.value : this.lockedUntil,
    lastLoginAt: lastLoginAt.present ? lastLoginAt.value : this.lastLoginAt,
    passwordChangedAt: passwordChangedAt.present
        ? passwordChangedAt.value
        : this.passwordChangedAt,
    passwordResetAt: passwordResetAt.present
        ? passwordResetAt.value
        : this.passwordResetAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserSecuritySetting copyWithCompanion(UserSecuritySettingsCompanion data) {
    return UserSecuritySetting(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      failedAttemptCount: data.failedAttemptCount.present
          ? data.failedAttemptCount.value
          : this.failedAttemptCount,
      lockedUntil: data.lockedUntil.present
          ? data.lockedUntil.value
          : this.lockedUntil,
      lastLoginAt: data.lastLoginAt.present
          ? data.lastLoginAt.value
          : this.lastLoginAt,
      passwordChangedAt: data.passwordChangedAt.present
          ? data.passwordChangedAt.value
          : this.passwordChangedAt,
      passwordResetAt: data.passwordResetAt.present
          ? data.passwordResetAt.value
          : this.passwordResetAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserSecuritySetting(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('failedAttemptCount: $failedAttemptCount, ')
          ..write('lockedUntil: $lockedUntil, ')
          ..write('lastLoginAt: $lastLoginAt, ')
          ..write('passwordChangedAt: $passwordChangedAt, ')
          ..write('passwordResetAt: $passwordResetAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    failedAttemptCount,
    lockedUntil,
    lastLoginAt,
    passwordChangedAt,
    passwordResetAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserSecuritySetting &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.failedAttemptCount == this.failedAttemptCount &&
          other.lockedUntil == this.lockedUntil &&
          other.lastLoginAt == this.lastLoginAt &&
          other.passwordChangedAt == this.passwordChangedAt &&
          other.passwordResetAt == this.passwordResetAt &&
          other.updatedAt == this.updatedAt);
}

class UserSecuritySettingsCompanion
    extends UpdateCompanion<UserSecuritySetting> {
  final Value<String> id;
  final Value<String> userId;
  final Value<int> failedAttemptCount;
  final Value<DateTime?> lockedUntil;
  final Value<DateTime?> lastLoginAt;
  final Value<DateTime?> passwordChangedAt;
  final Value<DateTime?> passwordResetAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const UserSecuritySettingsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.failedAttemptCount = const Value.absent(),
    this.lockedUntil = const Value.absent(),
    this.lastLoginAt = const Value.absent(),
    this.passwordChangedAt = const Value.absent(),
    this.passwordResetAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserSecuritySettingsCompanion.insert({
    required String id,
    required String userId,
    this.failedAttemptCount = const Value.absent(),
    this.lockedUntil = const Value.absent(),
    this.lastLoginAt = const Value.absent(),
    this.passwordChangedAt = const Value.absent(),
    this.passwordResetAt = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       updatedAt = Value(updatedAt);
  static Insertable<UserSecuritySetting> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<int>? failedAttemptCount,
    Expression<DateTime>? lockedUntil,
    Expression<DateTime>? lastLoginAt,
    Expression<DateTime>? passwordChangedAt,
    Expression<DateTime>? passwordResetAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (failedAttemptCount != null)
        'failed_attempt_count': failedAttemptCount,
      if (lockedUntil != null) 'locked_until': lockedUntil,
      if (lastLoginAt != null) 'last_login_at': lastLoginAt,
      if (passwordChangedAt != null) 'password_changed_at': passwordChangedAt,
      if (passwordResetAt != null) 'password_reset_at': passwordResetAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserSecuritySettingsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<int>? failedAttemptCount,
    Value<DateTime?>? lockedUntil,
    Value<DateTime?>? lastLoginAt,
    Value<DateTime?>? passwordChangedAt,
    Value<DateTime?>? passwordResetAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return UserSecuritySettingsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      failedAttemptCount: failedAttemptCount ?? this.failedAttemptCount,
      lockedUntil: lockedUntil ?? this.lockedUntil,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      passwordChangedAt: passwordChangedAt ?? this.passwordChangedAt,
      passwordResetAt: passwordResetAt ?? this.passwordResetAt,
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
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (failedAttemptCount.present) {
      map['failed_attempt_count'] = Variable<int>(failedAttemptCount.value);
    }
    if (lockedUntil.present) {
      map['locked_until'] = Variable<DateTime>(lockedUntil.value);
    }
    if (lastLoginAt.present) {
      map['last_login_at'] = Variable<DateTime>(lastLoginAt.value);
    }
    if (passwordChangedAt.present) {
      map['password_changed_at'] = Variable<DateTime>(passwordChangedAt.value);
    }
    if (passwordResetAt.present) {
      map['password_reset_at'] = Variable<DateTime>(passwordResetAt.value);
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
    return (StringBuffer('UserSecuritySettingsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('failedAttemptCount: $failedAttemptCount, ')
          ..write('lockedUntil: $lockedUntil, ')
          ..write('lastLoginAt: $lastLoginAt, ')
          ..write('passwordChangedAt: $passwordChangedAt, ')
          ..write('passwordResetAt: $passwordResetAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DepartmentsTable departments = $DepartmentsTable(this);
  late final $UserRolesTable userRoles = $UserRolesTable(this);
  late final $StaffUsersTable staffUsers = $StaffUsersTable(this);
  late final $UserSessionsTable userSessions = $UserSessionsTable(this);
  late final $LoginAttemptsTable loginAttempts = $LoginAttemptsTable(this);
  late final $UserSecuritySettingsTable userSecuritySettings =
      $UserSecuritySettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    departments,
    userRoles,
    staffUsers,
    userSessions,
    loginAttempts,
    userSecuritySettings,
  ];
}

typedef $$DepartmentsTableCreateCompanionBuilder =
    DepartmentsCompanion Function({
      required String id,
      required String departmentCode,
      required String departmentName,
      Value<String?> description,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$DepartmentsTableUpdateCompanionBuilder =
    DepartmentsCompanion Function({
      Value<String> id,
      Value<String> departmentCode,
      Value<String> departmentName,
      Value<String?> description,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$DepartmentsTableFilterComposer
    extends Composer<_$AppDatabase, $DepartmentsTable> {
  $$DepartmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get departmentCode => $composableBuilder(
    column: $table.departmentCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get departmentName => $composableBuilder(
    column: $table.departmentName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DepartmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $DepartmentsTable> {
  $$DepartmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get departmentCode => $composableBuilder(
    column: $table.departmentCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get departmentName => $composableBuilder(
    column: $table.departmentName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DepartmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DepartmentsTable> {
  $$DepartmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get departmentCode => $composableBuilder(
    column: $table.departmentCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get departmentName => $composableBuilder(
    column: $table.departmentName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DepartmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DepartmentsTable,
          Department,
          $$DepartmentsTableFilterComposer,
          $$DepartmentsTableOrderingComposer,
          $$DepartmentsTableAnnotationComposer,
          $$DepartmentsTableCreateCompanionBuilder,
          $$DepartmentsTableUpdateCompanionBuilder,
          (
            Department,
            BaseReferences<_$AppDatabase, $DepartmentsTable, Department>,
          ),
          Department,
          PrefetchHooks Function()
        > {
  $$DepartmentsTableTableManager(_$AppDatabase db, $DepartmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DepartmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DepartmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DepartmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> departmentCode = const Value.absent(),
                Value<String> departmentName = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DepartmentsCompanion(
                id: id,
                departmentCode: departmentCode,
                departmentName: departmentName,
                description: description,
                isActive: isActive,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String departmentCode,
                required String departmentName,
                Value<String?> description = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DepartmentsCompanion.insert(
                id: id,
                departmentCode: departmentCode,
                departmentName: departmentName,
                description: description,
                isActive: isActive,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DepartmentsTable, Department>(table),
                  BaseReferences<_$AppDatabase, $DepartmentsTable, Department>(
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

typedef $$DepartmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DepartmentsTable,
      Department,
      $$DepartmentsTableFilterComposer,
      $$DepartmentsTableOrderingComposer,
      $$DepartmentsTableAnnotationComposer,
      $$DepartmentsTableCreateCompanionBuilder,
      $$DepartmentsTableUpdateCompanionBuilder,
      (
        Department,
        BaseReferences<_$AppDatabase, $DepartmentsTable, Department>,
      ),
      Department,
      PrefetchHooks Function()
    >;
typedef $$UserRolesTableCreateCompanionBuilder = UserRolesCompanion Function({
  required String id,
  required String roleCode,
  required String roleName,
  Value<String?> description,
  Value<bool> isSystemRole,
  Value<bool> isActive,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$UserRolesTableUpdateCompanionBuilder = UserRolesCompanion Function({
  Value<String> id,
  Value<String> roleCode,
  Value<String> roleName,
  Value<String?> description,
  Value<bool> isSystemRole,
  Value<bool> isActive,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$UserRolesTableReferences
    extends BaseReferences<_$AppDatabase, $UserRolesTable, UserRole> {
  $$UserRolesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$StaffUsersTable, List<StaffUser>>
  _staffUsersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.staffUsers,
    aliasName: 'user_roles__id__staff_users__role_id',
  );

  $$StaffUsersTableProcessedTableManager get staffUsersRefs {
    final manager = $$StaffUsersTableTableManager(
      $_db,
      $_db.staffUsers,
    ).filter((f) => f.roleId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_staffUsersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$UserRolesTableFilterComposer
    extends Composer<_$AppDatabase, $UserRolesTable> {
  $$UserRolesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get roleCode => $composableBuilder(
    column: $table.roleCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get roleName => $composableBuilder(
    column: $table.roleName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSystemRole => $composableBuilder(
    column: $table.isSystemRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> staffUsersRefs(
    Expression<bool> Function($$StaffUsersTableFilterComposer f) f,
  ) {
    final $$StaffUsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.roleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableFilterComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UserRolesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserRolesTable> {
  $$UserRolesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get roleCode => $composableBuilder(
    column: $table.roleCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get roleName => $composableBuilder(
    column: $table.roleName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSystemRole => $composableBuilder(
    column: $table.isSystemRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserRolesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserRolesTable> {
  $$UserRolesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get roleCode =>
      $composableBuilder(column: $table.roleCode, builder: (column) => column);

  GeneratedColumn<String> get roleName =>
      $composableBuilder(column: $table.roleName, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSystemRole => $composableBuilder(
    column: $table.isSystemRole,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> staffUsersRefs<T extends Object>(
    Expression<T> Function($$StaffUsersTableAnnotationComposer a) f,
  ) {
    final $$StaffUsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.roleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableAnnotationComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UserRolesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserRolesTable,
          UserRole,
          $$UserRolesTableFilterComposer,
          $$UserRolesTableOrderingComposer,
          $$UserRolesTableAnnotationComposer,
          $$UserRolesTableCreateCompanionBuilder,
          $$UserRolesTableUpdateCompanionBuilder,
          (UserRole, $$UserRolesTableReferences),
          UserRole,
          PrefetchHooks Function({bool staffUsersRefs})
        > {
  $$UserRolesTableTableManager(_$AppDatabase db, $UserRolesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserRolesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserRolesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserRolesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> roleCode = const Value.absent(),
                Value<String> roleName = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<bool> isSystemRole = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserRolesCompanion(
                id: id,
                roleCode: roleCode,
                roleName: roleName,
                description: description,
                isSystemRole: isSystemRole,
                isActive: isActive,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String roleCode,
                required String roleName,
                Value<String?> description = const Value.absent(),
                Value<bool> isSystemRole = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserRolesCompanion.insert(
                id: id,
                roleCode: roleCode,
                roleName: roleName,
                description: description,
                isSystemRole: isSystemRole,
                isActive: isActive,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserRolesTable, UserRole>(table),
                  $$UserRolesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({staffUsersRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (staffUsersRefs) db.staffUsers],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (staffUsersRefs)
                    await $_getPrefetchedDataByColumns<
                      UserRole,
                      $UserRolesTable,
                      StaffUser,
                      $StaffUsersTable
                    >(
                      currentTable: table,
                      referencedTable: $$UserRolesTableReferences
                          ._staffUsersRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$UserRolesTableReferences(
                            db,
                            table,
                            p0,
                          ).staffUsersRefs,
                      currentColumn: 'id',
                      referencedColumn: 'role_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$UserRolesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserRolesTable,
      UserRole,
      $$UserRolesTableFilterComposer,
      $$UserRolesTableOrderingComposer,
      $$UserRolesTableAnnotationComposer,
      $$UserRolesTableCreateCompanionBuilder,
      $$UserRolesTableUpdateCompanionBuilder,
      (UserRole, $$UserRolesTableReferences),
      UserRole,
      PrefetchHooks Function({bool staffUsersRefs})
    >;
typedef $$StaffUsersTableCreateCompanionBuilder = StaffUsersCompanion Function({
  required String id,
  required String employeeCode,
  Value<String?> loginId,
  Value<String?> loginIdNormalized,
  required String passwordHash,
  required String fullName,
  required String roleId,
  Value<String?> mobileNumber,
  Value<String?> email,
  Value<String> accountStatus,
  Value<bool> mustChangePassword,
  Value<String?> createdBy,
  Value<int> failedLoginAttempts,
  Value<String> preferredLanguage,
  Value<DateTime?> lastLoginAt,
  Value<DateTime?> passwordChangedAt,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$StaffUsersTableUpdateCompanionBuilder = StaffUsersCompanion Function({
  Value<String> id,
  Value<String> employeeCode,
  Value<String?> loginId,
  Value<String?> loginIdNormalized,
  Value<String> passwordHash,
  Value<String> fullName,
  Value<String> roleId,
  Value<String?> mobileNumber,
  Value<String?> email,
  Value<String> accountStatus,
  Value<bool> mustChangePassword,
  Value<String?> createdBy,
  Value<int> failedLoginAttempts,
  Value<String> preferredLanguage,
  Value<DateTime?> lastLoginAt,
  Value<DateTime?> passwordChangedAt,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$StaffUsersTableReferences
    extends BaseReferences<_$AppDatabase, $StaffUsersTable, StaffUser> {
  $$StaffUsersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $UserRolesTable _roleIdTable(_$AppDatabase db) =>
      db.userRoles.createAlias('staff_users__role_id__user_roles__id');

  $$UserRolesTableProcessedTableManager get roleId {
    final $_column = $_itemColumn<String>('role_id')!;

    final manager = $$UserRolesTableTableManager(
      $_db,
      $_db.userRoles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_roleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$UserSessionsTable, List<UserSession>>
  _userSessionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.userSessions,
    aliasName: 'staff_users__id__user_sessions__user_id',
  );

  $$UserSessionsTableProcessedTableManager get userSessionsRefs {
    final manager = $$UserSessionsTableTableManager(
      $_db,
      $_db.userSessions,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_userSessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LoginAttemptsTable, List<LoginAttempt>>
  _loginAttemptsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.loginAttempts,
    aliasName: 'staff_users__id__login_attempts__user_id',
  );

  $$LoginAttemptsTableProcessedTableManager get loginAttemptsRefs {
    final manager = $$LoginAttemptsTableTableManager(
      $_db,
      $_db.loginAttempts,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_loginAttemptsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $UserSecuritySettingsTable,
    List<UserSecuritySetting>
  >
  _userSecuritySettingsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.userSecuritySettings,
        aliasName: 'staff_users__id__user_security_settings__user_id',
      );

  $$UserSecuritySettingsTableProcessedTableManager
  get userSecuritySettingsRefs {
    final manager = $$UserSecuritySettingsTableTableManager(
      $_db,
      $_db.userSecuritySettings,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _userSecuritySettingsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$StaffUsersTableFilterComposer
    extends Composer<_$AppDatabase, $StaffUsersTable> {
  $$StaffUsersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get employeeCode => $composableBuilder(
    column: $table.employeeCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loginId => $composableBuilder(
    column: $table.loginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loginIdNormalized => $composableBuilder(
    column: $table.loginIdNormalized,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mobileNumber => $composableBuilder(
    column: $table.mobileNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountStatus => $composableBuilder(
    column: $table.accountStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get mustChangePassword => $composableBuilder(
    column: $table.mustChangePassword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedLoginAttempts => $composableBuilder(
    column: $table.failedLoginAttempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preferredLanguage => $composableBuilder(
    column: $table.preferredLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastLoginAt => $composableBuilder(
    column: $table.lastLoginAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get passwordChangedAt => $composableBuilder(
    column: $table.passwordChangedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$UserRolesTableFilterComposer get roleId {
    final $$UserRolesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roleId,
      referencedTable: $db.userRoles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserRolesTableFilterComposer(
            $db: $db,
            $table: $db.userRoles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> userSessionsRefs(
    Expression<bool> Function($$UserSessionsTableFilterComposer f) f,
  ) {
    final $$UserSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userSessions,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserSessionsTableFilterComposer(
            $db: $db,
            $table: $db.userSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> loginAttemptsRefs(
    Expression<bool> Function($$LoginAttemptsTableFilterComposer f) f,
  ) {
    final $$LoginAttemptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loginAttempts,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoginAttemptsTableFilterComposer(
            $db: $db,
            $table: $db.loginAttempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> userSecuritySettingsRefs(
    Expression<bool> Function($$UserSecuritySettingsTableFilterComposer f) f,
  ) {
    final $$UserSecuritySettingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userSecuritySettings,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserSecuritySettingsTableFilterComposer(
            $db: $db,
            $table: $db.userSecuritySettings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StaffUsersTableOrderingComposer
    extends Composer<_$AppDatabase, $StaffUsersTable> {
  $$StaffUsersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get employeeCode => $composableBuilder(
    column: $table.employeeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loginId => $composableBuilder(
    column: $table.loginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loginIdNormalized => $composableBuilder(
    column: $table.loginIdNormalized,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mobileNumber => $composableBuilder(
    column: $table.mobileNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountStatus => $composableBuilder(
    column: $table.accountStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mustChangePassword => $composableBuilder(
    column: $table.mustChangePassword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedLoginAttempts => $composableBuilder(
    column: $table.failedLoginAttempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preferredLanguage => $composableBuilder(
    column: $table.preferredLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastLoginAt => $composableBuilder(
    column: $table.lastLoginAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get passwordChangedAt => $composableBuilder(
    column: $table.passwordChangedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$UserRolesTableOrderingComposer get roleId {
    final $$UserRolesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roleId,
      referencedTable: $db.userRoles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserRolesTableOrderingComposer(
            $db: $db,
            $table: $db.userRoles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StaffUsersTableAnnotationComposer
    extends Composer<_$AppDatabase, $StaffUsersTable> {
  $$StaffUsersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get employeeCode => $composableBuilder(
    column: $table.employeeCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get loginId =>
      $composableBuilder(column: $table.loginId, builder: (column) => column);

  GeneratedColumn<String> get loginIdNormalized => $composableBuilder(
    column: $table.loginIdNormalized,
    builder: (column) => column,
  );

  GeneratedColumn<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get mobileNumber => $composableBuilder(
    column: $table.mobileNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get accountStatus => $composableBuilder(
    column: $table.accountStatus,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get mustChangePassword => $composableBuilder(
    column: $table.mustChangePassword,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<int> get failedLoginAttempts => $composableBuilder(
    column: $table.failedLoginAttempts,
    builder: (column) => column,
  );

  GeneratedColumn<String> get preferredLanguage => $composableBuilder(
    column: $table.preferredLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastLoginAt => $composableBuilder(
    column: $table.lastLoginAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get passwordChangedAt => $composableBuilder(
    column: $table.passwordChangedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$UserRolesTableAnnotationComposer get roleId {
    final $$UserRolesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.roleId,
      referencedTable: $db.userRoles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserRolesTableAnnotationComposer(
            $db: $db,
            $table: $db.userRoles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> userSessionsRefs<T extends Object>(
    Expression<T> Function($$UserSessionsTableAnnotationComposer a) f,
  ) {
    final $$UserSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userSessions,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.userSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> loginAttemptsRefs<T extends Object>(
    Expression<T> Function($$LoginAttemptsTableAnnotationComposer a) f,
  ) {
    final $$LoginAttemptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loginAttempts,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoginAttemptsTableAnnotationComposer(
            $db: $db,
            $table: $db.loginAttempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> userSecuritySettingsRefs<T extends Object>(
    Expression<T> Function($$UserSecuritySettingsTableAnnotationComposer a) f,
  ) {
    final $$UserSecuritySettingsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.userSecuritySettings,
          getReferencedColumn: (t) => t.userId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$UserSecuritySettingsTableAnnotationComposer(
                $db: $db,
                $table: $db.userSecuritySettings,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$StaffUsersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StaffUsersTable,
          StaffUser,
          $$StaffUsersTableFilterComposer,
          $$StaffUsersTableOrderingComposer,
          $$StaffUsersTableAnnotationComposer,
          $$StaffUsersTableCreateCompanionBuilder,
          $$StaffUsersTableUpdateCompanionBuilder,
          (StaffUser, $$StaffUsersTableReferences),
          StaffUser,
          PrefetchHooks Function({
            bool roleId,
            bool userSessionsRefs,
            bool loginAttemptsRefs,
            bool userSecuritySettingsRefs,
          })
        > {
  $$StaffUsersTableTableManager(_$AppDatabase db, $StaffUsersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StaffUsersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StaffUsersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StaffUsersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> employeeCode = const Value.absent(),
                Value<String?> loginId = const Value.absent(),
                Value<String?> loginIdNormalized = const Value.absent(),
                Value<String> passwordHash = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String> roleId = const Value.absent(),
                Value<String?> mobileNumber = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String> accountStatus = const Value.absent(),
                Value<bool> mustChangePassword = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<int> failedLoginAttempts = const Value.absent(),
                Value<String> preferredLanguage = const Value.absent(),
                Value<DateTime?> lastLoginAt = const Value.absent(),
                Value<DateTime?> passwordChangedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StaffUsersCompanion(
                id: id,
                employeeCode: employeeCode,
                loginId: loginId,
                loginIdNormalized: loginIdNormalized,
                passwordHash: passwordHash,
                fullName: fullName,
                roleId: roleId,
                mobileNumber: mobileNumber,
                email: email,
                accountStatus: accountStatus,
                mustChangePassword: mustChangePassword,
                createdBy: createdBy,
                failedLoginAttempts: failedLoginAttempts,
                preferredLanguage: preferredLanguage,
                lastLoginAt: lastLoginAt,
                passwordChangedAt: passwordChangedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String employeeCode,
                Value<String?> loginId = const Value.absent(),
                Value<String?> loginIdNormalized = const Value.absent(),
                required String passwordHash,
                required String fullName,
                required String roleId,
                Value<String?> mobileNumber = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String> accountStatus = const Value.absent(),
                Value<bool> mustChangePassword = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<int> failedLoginAttempts = const Value.absent(),
                Value<String> preferredLanguage = const Value.absent(),
                Value<DateTime?> lastLoginAt = const Value.absent(),
                Value<DateTime?> passwordChangedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StaffUsersCompanion.insert(
                id: id,
                employeeCode: employeeCode,
                loginId: loginId,
                loginIdNormalized: loginIdNormalized,
                passwordHash: passwordHash,
                fullName: fullName,
                roleId: roleId,
                mobileNumber: mobileNumber,
                email: email,
                accountStatus: accountStatus,
                mustChangePassword: mustChangePassword,
                createdBy: createdBy,
                failedLoginAttempts: failedLoginAttempts,
                preferredLanguage: preferredLanguage,
                lastLoginAt: lastLoginAt,
                passwordChangedAt: passwordChangedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StaffUsersTable, StaffUser>(table),
                  $$StaffUsersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                roleId = false,
                userSessionsRefs = false,
                loginAttemptsRefs = false,
                userSecuritySettingsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (userSessionsRefs) db.userSessions,
                    if (loginAttemptsRefs) db.loginAttempts,
                    if (userSecuritySettingsRefs) db.userSecuritySettings,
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
                        if (roleId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.roleId,
                            referencedTable: $$StaffUsersTableReferences
                                ._roleIdTable(db),
                            referencedColumn: $$StaffUsersTableReferences
                                ._roleIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (userSessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          StaffUser,
                          $StaffUsersTable,
                          UserSession,
                          $UserSessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StaffUsersTableReferences
                              ._userSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StaffUsersTableReferences(
                                db,
                                table,
                                p0,
                              ).userSessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (loginAttemptsRefs)
                        await $_getPrefetchedDataByColumns<
                          StaffUser,
                          $StaffUsersTable,
                          LoginAttempt,
                          $LoginAttemptsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StaffUsersTableReferences
                              ._loginAttemptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StaffUsersTableReferences(
                                db,
                                table,
                                p0,
                              ).loginAttemptsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (userSecuritySettingsRefs)
                        await $_getPrefetchedDataByColumns<
                          StaffUser,
                          $StaffUsersTable,
                          UserSecuritySetting,
                          $UserSecuritySettingsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StaffUsersTableReferences
                              ._userSecuritySettingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StaffUsersTableReferences(
                                db,
                                table,
                                p0,
                              ).userSecuritySettingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$StaffUsersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StaffUsersTable,
      StaffUser,
      $$StaffUsersTableFilterComposer,
      $$StaffUsersTableOrderingComposer,
      $$StaffUsersTableAnnotationComposer,
      $$StaffUsersTableCreateCompanionBuilder,
      $$StaffUsersTableUpdateCompanionBuilder,
      (StaffUser, $$StaffUsersTableReferences),
      StaffUser,
      PrefetchHooks Function({
        bool roleId,
        bool userSessionsRefs,
        bool loginAttemptsRefs,
        bool userSecuritySettingsRefs,
      })
    >;
typedef $$UserSessionsTableCreateCompanionBuilder =
    UserSessionsCompanion Function({
      required String id,
      required String userId,
      required String sessionTokenHash,
      Value<String?> deviceIdentifier,
      Value<String?> deviceName,
      required DateTime createdAt,
      required DateTime lastActivityAt,
      required DateTime expiresAt,
      Value<bool> isActive,
      Value<DateTime?> revokedAt,
      Value<String?> revokedReason,
      Value<int> rowid,
    });
typedef $$UserSessionsTableUpdateCompanionBuilder =
    UserSessionsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> sessionTokenHash,
      Value<String?> deviceIdentifier,
      Value<String?> deviceName,
      Value<DateTime> createdAt,
      Value<DateTime> lastActivityAt,
      Value<DateTime> expiresAt,
      Value<bool> isActive,
      Value<DateTime?> revokedAt,
      Value<String?> revokedReason,
      Value<int> rowid,
    });

final class $$UserSessionsTableReferences
    extends BaseReferences<_$AppDatabase, $UserSessionsTable, UserSession> {
  $$UserSessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $StaffUsersTable _userIdTable(_$AppDatabase db) =>
      db.staffUsers.createAlias('user_sessions__user_id__staff_users__id');

  $$StaffUsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$StaffUsersTableTableManager(
      $_db,
      $_db.staffUsers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UserSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $UserSessionsTable> {
  $$UserSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionTokenHash => $composableBuilder(
    column: $table.sessionTokenHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceIdentifier => $composableBuilder(
    column: $table.deviceIdentifier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceName => $composableBuilder(
    column: $table.deviceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastActivityAt => $composableBuilder(
    column: $table.lastActivityAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revokedReason => $composableBuilder(
    column: $table.revokedReason,
    builder: (column) => ColumnFilters(column),
  );

  $$StaffUsersTableFilterComposer get userId {
    final $$StaffUsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableFilterComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserSessionsTable> {
  $$UserSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionTokenHash => $composableBuilder(
    column: $table.sessionTokenHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceIdentifier => $composableBuilder(
    column: $table.deviceIdentifier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceName => $composableBuilder(
    column: $table.deviceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastActivityAt => $composableBuilder(
    column: $table.lastActivityAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revokedReason => $composableBuilder(
    column: $table.revokedReason,
    builder: (column) => ColumnOrderings(column),
  );

  $$StaffUsersTableOrderingComposer get userId {
    final $$StaffUsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableOrderingComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserSessionsTable> {
  $$UserSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionTokenHash => $composableBuilder(
    column: $table.sessionTokenHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceIdentifier => $composableBuilder(
    column: $table.deviceIdentifier,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceName => $composableBuilder(
    column: $table.deviceName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastActivityAt => $composableBuilder(
    column: $table.lastActivityAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get revokedAt =>
      $composableBuilder(column: $table.revokedAt, builder: (column) => column);

  GeneratedColumn<String> get revokedReason => $composableBuilder(
    column: $table.revokedReason,
    builder: (column) => column,
  );

  $$StaffUsersTableAnnotationComposer get userId {
    final $$StaffUsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableAnnotationComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserSessionsTable,
          UserSession,
          $$UserSessionsTableFilterComposer,
          $$UserSessionsTableOrderingComposer,
          $$UserSessionsTableAnnotationComposer,
          $$UserSessionsTableCreateCompanionBuilder,
          $$UserSessionsTableUpdateCompanionBuilder,
          (UserSession, $$UserSessionsTableReferences),
          UserSession,
          PrefetchHooks Function({bool userId})
        > {
  $$UserSessionsTableTableManager(_$AppDatabase db, $UserSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> sessionTokenHash = const Value.absent(),
                Value<String?> deviceIdentifier = const Value.absent(),
                Value<String?> deviceName = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> lastActivityAt = const Value.absent(),
                Value<DateTime> expiresAt = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<String?> revokedReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserSessionsCompanion(
                id: id,
                userId: userId,
                sessionTokenHash: sessionTokenHash,
                deviceIdentifier: deviceIdentifier,
                deviceName: deviceName,
                createdAt: createdAt,
                lastActivityAt: lastActivityAt,
                expiresAt: expiresAt,
                isActive: isActive,
                revokedAt: revokedAt,
                revokedReason: revokedReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                required String sessionTokenHash,
                Value<String?> deviceIdentifier = const Value.absent(),
                Value<String?> deviceName = const Value.absent(),
                required DateTime createdAt,
                required DateTime lastActivityAt,
                required DateTime expiresAt,
                Value<bool> isActive = const Value.absent(),
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<String?> revokedReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserSessionsCompanion.insert(
                id: id,
                userId: userId,
                sessionTokenHash: sessionTokenHash,
                deviceIdentifier: deviceIdentifier,
                deviceName: deviceName,
                createdAt: createdAt,
                lastActivityAt: lastActivityAt,
                expiresAt: expiresAt,
                isActive: isActive,
                revokedAt: revokedAt,
                revokedReason: revokedReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserSessionsTable, UserSession>(table),
                  $$UserSessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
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
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$UserSessionsTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$UserSessionsTableReferences
                            ._userIdTable(db)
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

typedef $$UserSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserSessionsTable,
      UserSession,
      $$UserSessionsTableFilterComposer,
      $$UserSessionsTableOrderingComposer,
      $$UserSessionsTableAnnotationComposer,
      $$UserSessionsTableCreateCompanionBuilder,
      $$UserSessionsTableUpdateCompanionBuilder,
      (UserSession, $$UserSessionsTableReferences),
      UserSession,
      PrefetchHooks Function({bool userId})
    >;
typedef $$LoginAttemptsTableCreateCompanionBuilder =
    LoginAttemptsCompanion Function({
      required String id,
      required String enteredLoginId,
      required String normalizedLoginId,
      Value<String?> userId,
      required String attemptStatus,
      Value<String?> failureReason,
      Value<String?> deviceIdentifier,
      required DateTime attemptedAt,
      Value<int> rowid,
    });
typedef $$LoginAttemptsTableUpdateCompanionBuilder =
    LoginAttemptsCompanion Function({
      Value<String> id,
      Value<String> enteredLoginId,
      Value<String> normalizedLoginId,
      Value<String?> userId,
      Value<String> attemptStatus,
      Value<String?> failureReason,
      Value<String?> deviceIdentifier,
      Value<DateTime> attemptedAt,
      Value<int> rowid,
    });

final class $$LoginAttemptsTableReferences
    extends BaseReferences<_$AppDatabase, $LoginAttemptsTable, LoginAttempt> {
  $$LoginAttemptsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $StaffUsersTable _userIdTable(_$AppDatabase db) =>
      db.staffUsers.createAlias('login_attempts__user_id__staff_users__id');

  $$StaffUsersTableProcessedTableManager? get userId {
    final $_column = $_itemColumn<String>('user_id');
    if ($_column == null) return null;
    final manager = $$StaffUsersTableTableManager(
      $_db,
      $_db.staffUsers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LoginAttemptsTableFilterComposer
    extends Composer<_$AppDatabase, $LoginAttemptsTable> {
  $$LoginAttemptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enteredLoginId => $composableBuilder(
    column: $table.enteredLoginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedLoginId => $composableBuilder(
    column: $table.normalizedLoginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attemptStatus => $composableBuilder(
    column: $table.attemptStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get failureReason => $composableBuilder(
    column: $table.failureReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceIdentifier => $composableBuilder(
    column: $table.deviceIdentifier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$StaffUsersTableFilterComposer get userId {
    final $$StaffUsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableFilterComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoginAttemptsTableOrderingComposer
    extends Composer<_$AppDatabase, $LoginAttemptsTable> {
  $$LoginAttemptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enteredLoginId => $composableBuilder(
    column: $table.enteredLoginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedLoginId => $composableBuilder(
    column: $table.normalizedLoginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attemptStatus => $composableBuilder(
    column: $table.attemptStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failureReason => $composableBuilder(
    column: $table.failureReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceIdentifier => $composableBuilder(
    column: $table.deviceIdentifier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$StaffUsersTableOrderingComposer get userId {
    final $$StaffUsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableOrderingComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoginAttemptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LoginAttemptsTable> {
  $$LoginAttemptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get enteredLoginId => $composableBuilder(
    column: $table.enteredLoginId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get normalizedLoginId => $composableBuilder(
    column: $table.normalizedLoginId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get attemptStatus => $composableBuilder(
    column: $table.attemptStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get failureReason => $composableBuilder(
    column: $table.failureReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceIdentifier => $composableBuilder(
    column: $table.deviceIdentifier,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => column,
  );

  $$StaffUsersTableAnnotationComposer get userId {
    final $$StaffUsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableAnnotationComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoginAttemptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LoginAttemptsTable,
          LoginAttempt,
          $$LoginAttemptsTableFilterComposer,
          $$LoginAttemptsTableOrderingComposer,
          $$LoginAttemptsTableAnnotationComposer,
          $$LoginAttemptsTableCreateCompanionBuilder,
          $$LoginAttemptsTableUpdateCompanionBuilder,
          (LoginAttempt, $$LoginAttemptsTableReferences),
          LoginAttempt,
          PrefetchHooks Function({bool userId})
        > {
  $$LoginAttemptsTableTableManager(_$AppDatabase db, $LoginAttemptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LoginAttemptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LoginAttemptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LoginAttemptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> enteredLoginId = const Value.absent(),
                Value<String> normalizedLoginId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> attemptStatus = const Value.absent(),
                Value<String?> failureReason = const Value.absent(),
                Value<String?> deviceIdentifier = const Value.absent(),
                Value<DateTime> attemptedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LoginAttemptsCompanion(
                id: id,
                enteredLoginId: enteredLoginId,
                normalizedLoginId: normalizedLoginId,
                userId: userId,
                attemptStatus: attemptStatus,
                failureReason: failureReason,
                deviceIdentifier: deviceIdentifier,
                attemptedAt: attemptedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String enteredLoginId,
                required String normalizedLoginId,
                Value<String?> userId = const Value.absent(),
                required String attemptStatus,
                Value<String?> failureReason = const Value.absent(),
                Value<String?> deviceIdentifier = const Value.absent(),
                required DateTime attemptedAt,
                Value<int> rowid = const Value.absent(),
              }) => LoginAttemptsCompanion.insert(
                id: id,
                enteredLoginId: enteredLoginId,
                normalizedLoginId: normalizedLoginId,
                userId: userId,
                attemptStatus: attemptStatus,
                failureReason: failureReason,
                deviceIdentifier: deviceIdentifier,
                attemptedAt: attemptedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LoginAttemptsTable, LoginAttempt>(table),
                  $$LoginAttemptsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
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
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$LoginAttemptsTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$LoginAttemptsTableReferences
                            ._userIdTable(db)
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

typedef $$LoginAttemptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LoginAttemptsTable,
      LoginAttempt,
      $$LoginAttemptsTableFilterComposer,
      $$LoginAttemptsTableOrderingComposer,
      $$LoginAttemptsTableAnnotationComposer,
      $$LoginAttemptsTableCreateCompanionBuilder,
      $$LoginAttemptsTableUpdateCompanionBuilder,
      (LoginAttempt, $$LoginAttemptsTableReferences),
      LoginAttempt,
      PrefetchHooks Function({bool userId})
    >;
typedef $$UserSecuritySettingsTableCreateCompanionBuilder =
    UserSecuritySettingsCompanion Function({
      required String id,
      required String userId,
      Value<int> failedAttemptCount,
      Value<DateTime?> lockedUntil,
      Value<DateTime?> lastLoginAt,
      Value<DateTime?> passwordChangedAt,
      Value<DateTime?> passwordResetAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$UserSecuritySettingsTableUpdateCompanionBuilder =
    UserSecuritySettingsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<int> failedAttemptCount,
      Value<DateTime?> lockedUntil,
      Value<DateTime?> lastLoginAt,
      Value<DateTime?> passwordChangedAt,
      Value<DateTime?> passwordResetAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$UserSecuritySettingsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $UserSecuritySettingsTable,
          UserSecuritySetting
        > {
  $$UserSecuritySettingsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $StaffUsersTable _userIdTable(_$AppDatabase db) => db.staffUsers
      .createAlias('user_security_settings__user_id__staff_users__id');

  $$StaffUsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$StaffUsersTableTableManager(
      $_db,
      $_db.staffUsers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UserSecuritySettingsTableFilterComposer
    extends Composer<_$AppDatabase, $UserSecuritySettingsTable> {
  $$UserSecuritySettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedAttemptCount => $composableBuilder(
    column: $table.failedAttemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lockedUntil => $composableBuilder(
    column: $table.lockedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastLoginAt => $composableBuilder(
    column: $table.lastLoginAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get passwordChangedAt => $composableBuilder(
    column: $table.passwordChangedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get passwordResetAt => $composableBuilder(
    column: $table.passwordResetAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$StaffUsersTableFilterComposer get userId {
    final $$StaffUsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableFilterComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserSecuritySettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserSecuritySettingsTable> {
  $$UserSecuritySettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedAttemptCount => $composableBuilder(
    column: $table.failedAttemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lockedUntil => $composableBuilder(
    column: $table.lockedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastLoginAt => $composableBuilder(
    column: $table.lastLoginAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get passwordChangedAt => $composableBuilder(
    column: $table.passwordChangedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get passwordResetAt => $composableBuilder(
    column: $table.passwordResetAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$StaffUsersTableOrderingComposer get userId {
    final $$StaffUsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableOrderingComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserSecuritySettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserSecuritySettingsTable> {
  $$UserSecuritySettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get failedAttemptCount => $composableBuilder(
    column: $table.failedAttemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lockedUntil => $composableBuilder(
    column: $table.lockedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastLoginAt => $composableBuilder(
    column: $table.lastLoginAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get passwordChangedAt => $composableBuilder(
    column: $table.passwordChangedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get passwordResetAt => $composableBuilder(
    column: $table.passwordResetAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$StaffUsersTableAnnotationComposer get userId {
    final $$StaffUsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.staffUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StaffUsersTableAnnotationComposer(
            $db: $db,
            $table: $db.staffUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserSecuritySettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserSecuritySettingsTable,
          UserSecuritySetting,
          $$UserSecuritySettingsTableFilterComposer,
          $$UserSecuritySettingsTableOrderingComposer,
          $$UserSecuritySettingsTableAnnotationComposer,
          $$UserSecuritySettingsTableCreateCompanionBuilder,
          $$UserSecuritySettingsTableUpdateCompanionBuilder,
          (UserSecuritySetting, $$UserSecuritySettingsTableReferences),
          UserSecuritySetting,
          PrefetchHooks Function({bool userId})
        > {
  $$UserSecuritySettingsTableTableManager(
    _$AppDatabase db,
    $UserSecuritySettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserSecuritySettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserSecuritySettingsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$UserSecuritySettingsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> failedAttemptCount = const Value.absent(),
                Value<DateTime?> lockedUntil = const Value.absent(),
                Value<DateTime?> lastLoginAt = const Value.absent(),
                Value<DateTime?> passwordChangedAt = const Value.absent(),
                Value<DateTime?> passwordResetAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserSecuritySettingsCompanion(
                id: id,
                userId: userId,
                failedAttemptCount: failedAttemptCount,
                lockedUntil: lockedUntil,
                lastLoginAt: lastLoginAt,
                passwordChangedAt: passwordChangedAt,
                passwordResetAt: passwordResetAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                Value<int> failedAttemptCount = const Value.absent(),
                Value<DateTime?> lockedUntil = const Value.absent(),
                Value<DateTime?> lastLoginAt = const Value.absent(),
                Value<DateTime?> passwordChangedAt = const Value.absent(),
                Value<DateTime?> passwordResetAt = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => UserSecuritySettingsCompanion.insert(
                id: id,
                userId: userId,
                failedAttemptCount: failedAttemptCount,
                lockedUntil: lockedUntil,
                lastLoginAt: lastLoginAt,
                passwordChangedAt: passwordChangedAt,
                passwordResetAt: passwordResetAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserSecuritySettingsTable, UserSecuritySetting>(
                    table,
                  ),
                  $$UserSecuritySettingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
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
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$UserSecuritySettingsTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$UserSecuritySettingsTableReferences
                            ._userIdTable(db)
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

typedef $$UserSecuritySettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserSecuritySettingsTable,
      UserSecuritySetting,
      $$UserSecuritySettingsTableFilterComposer,
      $$UserSecuritySettingsTableOrderingComposer,
      $$UserSecuritySettingsTableAnnotationComposer,
      $$UserSecuritySettingsTableCreateCompanionBuilder,
      $$UserSecuritySettingsTableUpdateCompanionBuilder,
      (UserSecuritySetting, $$UserSecuritySettingsTableReferences),
      UserSecuritySetting,
      PrefetchHooks Function({bool userId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DepartmentsTableTableManager get departments =>
      $$DepartmentsTableTableManager(_db, _db.departments);
  $$UserRolesTableTableManager get userRoles =>
      $$UserRolesTableTableManager(_db, _db.userRoles);
  $$StaffUsersTableTableManager get staffUsers =>
      $$StaffUsersTableTableManager(_db, _db.staffUsers);
  $$UserSessionsTableTableManager get userSessions =>
      $$UserSessionsTableTableManager(_db, _db.userSessions);
  $$LoginAttemptsTableTableManager get loginAttempts =>
      $$LoginAttemptsTableTableManager(_db, _db.loginAttempts);
  $$UserSecuritySettingsTableTableManager get userSecuritySettings =>
      $$UserSecuritySettingsTableTableManager(_db, _db.userSecuritySettings);
}
